#!/usr/bin/env bash
# @file os-darwin
# @brief macOS implementations of the platform operations.
# @description The module defines only internal functions called by the os module.

# shellcheck disable=SC2119,SC2120,SC2234

# @description Create a non-login macOS role account.
# @internal
_platform.create-system-user() {
  if [[ "$#" -ne 1 ]]; then
    return 64
  fi
  command -v sysadminctl >/dev/null 2>&1 || return 69
  command -v dscl >/dev/null 2>&1 || return 69

  local used=''
  local uid=''
  used="$(dscl . -list /Users UniqueID 2>/dev/null)" || return 74
  for ((uid = 450; uid <= 499; uid++)); do
    if ! ( [[ "${used}" =~ [[:space:]]${uid}([[:space:]]|$) ]] ); then
      sysadminctl -addUser "$1" -UID "${uid}" -home /var/empty \
        -shell /usr/bin/false -roleAccount >/dev/null || return 73
      return 0
    fi
  done
  return 73
}

# @description Write the sysadminctl options for a login account like the first one made in Setup Assistant.
#
# The account is an administrator and takes the login shell of the user who
# ran sudo (SUDO_USER), or /bin/zsh. When that user is an administrator with a
# Secure Token, that user's credentials are requested so the account gets a
# Secure Token as well.
# @internal
# @stdout One option per line.
_platform.login-user-options() {
  [[ "$#" -eq 0 ]] || return 64
  local reference="${SUDO_USER:-}" shell='' token_status=''
  shell="$(_platform.invoking-user-shell /bin/zsh)" || return 74
  printf '%s\n' -shell "${shell}" -admin
  [[ -n "${reference}" && "${reference}" != 'root' ]] || return 0
  dseditgroup -o checkmember -m "${reference}" admin >/dev/null 2>&1 || return 0
  token_status="$(sysadminctl -secureTokenStatus "${reference}" 2>&1)" || return 0
  [[ "${token_status}" == *'ENABLED'* ]] || return 0
  printf '%s\n' -adminUser "${reference}" -adminPassword -
}

# @description Create a macOS login account and roll it back after password failure.
#
# The account is an administrator, as the first account made in Setup
# Assistant is, with the options from _platform.login-user-options.
# Account existence and administrator membership are checked after creation.
# sysadminctl asks for the new password and, for a Secure Token, the invoking
# user's password. An account left without a Secure Token is reported.
# @internal
_platform.create-login-user() {
  if [[ "$#" -ne 2 ]]; then
    return 64
  fi
  command -v sysadminctl >/dev/null 2>&1 || return 69
  command -v dscl >/dev/null 2>&1 || return 69
  command -v dseditgroup >/dev/null 2>&1 || return 69

  local option='' output='' token_status=''
  local options=()
  output="$(_platform.login-user-options)" || return 74
  while IFS= read -r option; do
    options+=("${option}")
  done <<<"${output}"

  if sysadminctl -addUser "$1" -fullName "$2" -home "/Users/$1" \
    "${options[@]}" -password - </dev/tty >/dev/tty 2>/dev/tty &&
    user.exists "$1" && dseditgroup -o checkmember -m "$1" admin >/dev/null 2>&1; then
    # sysadminctl can exit 0 without granting the token, so the status is read back.
    token_status="$(sysadminctl -secureTokenStatus "$1" 2>&1)" || token_status=''
    [[ "${token_status}" == *'ENABLED'* ]] ||
      _console.write-error "The account was created without a Secure Token, so it cannot unlock FileVault: $1"
    return 0
  fi

  if id -u "$1" >/dev/null 2>&1; then
    if ! sysadminctl -deleteUser "$1" -secure </dev/tty >/dev/tty 2>/dev/tty; then
      _console.write-error \
        "Failed to restore the account after password setup: $1, /Users/$1"
      return 74
    fi
  fi
  return 73
}

# @description Change ownership recursively without crossing macOS mount points.
# @internal
_platform.change-owner-recursively() {
  if [[ "$#" -lt 2 || "$#" -gt 3 ]]; then
    return 64
  fi
  command -v find >/dev/null 2>&1 || return 69
  command -v chown >/dev/null 2>&1 || return 69

  local group="${3-}"
  if [[ -z "${group}" ]]; then
    group="$(id -gn "$2" 2>/dev/null)" || return 66
  fi
  find -x "$1" -exec chown -h "${2}:${group}" {} + || return 74
}

# @description Write a path's permission mode with BSD stat.
# @internal
_platform.path-mode() {
  if [[ "$#" -ne 1 || -z "$1" ]]; then
    return 64
  fi
  command -v stat >/dev/null 2>&1 || return 69
  stat -f '%Lp' -- "$1" 2>/dev/null || return 74
}

# @description Set and verify all three macOS device names and restore them after a failure.
# @internal
_platform.set-host-name() {
  shell.command.require scutil || return "$?"
  local name="$1" network_name='' expected_name='' key='' value='' index=0 status=0
  local host_name_keys=(ComputerName LocalHostName HostName) saved_host_names=()
  network_name="$(string.lower "${name}")" || return "$?"
  for key in "${host_name_keys[@]}"; do
    if ! value="$(scutil --get "${key}" 2>/dev/null)"; then
      if [[ "${key}" != HostName ]]; then
        _console.write-error "Could not read ${key} before setting the device name."
        return 74
      fi
      value=''
    fi
    saved_host_names+=("${value}")
  done
  for key in "${host_name_keys[@]}"; do
    expected_name="${network_name}"
    [[ "${key}" != ComputerName ]] || expected_name="${name}"
    scutil --set "${key}" "${expected_name}" || { status=74; break; }
  done
  for key in "${host_name_keys[@]}"; do
    [[ "${status}" -eq 0 ]] || break
    expected_name="${network_name}"
    [[ "${key}" != ComputerName ]] || expected_name="${name}"
    value="$(scutil --get "${key}")" || status=74
    [[ "${value}" == "${expected_name}" ]] || status=74
  done
  [[ "${status}" -ne 0 ]] || return 0
  _console.write-error "Could not set and verify the device name: ${name}"
  for key in "${host_name_keys[@]}"; do
    scutil --set "${key}" "${saved_host_names[index]}" ||
      _console.write-error "Could not restore ${key}."
    index=$((index + 1))
  done
  return 74
}
