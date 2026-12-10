#!/usr/bin/env bash
# @file system
# @brief Operating-system identity, sleep, and screen-lock settings.
# @description Values are normalized so that callers can branch on them without parsing uname output.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Write the normalized operating-system family.
#
# @noargs
# @stdout darwin, linux, or unknown.
# @exitcode 0 The family was written.
# @exitcode 64 An argument was given.
# @example
#   [[ "$(system.operating-system)" == darwin ]] && brew --version
system.operating-system() {
  if [[ "$#" -ne 0 ]]; then
    _arg.invalid
    return 64
  fi

  case "${OSTYPE:-}" in
    darwin*)
      printf 'darwin\n'
      ;;
    linux*)
      printf 'linux\n'
      ;;
    *)
      printf 'unknown\n'
      ;;
  esac
}

# @description Write the current host name.
#
# The hostname command is asked first so that a renamed machine does not
# return the shell's stale HOSTNAME value. Linux can also use hostnamectl;
# HOSTNAME is a fallback when neither command is available.
#
# @noargs
# @stdout The host name.
# @exitcode 0 The host name was written.
# @exitcode 1 The host name cannot be determined.
# @exitcode 64 An argument was given.
# @example
#   printf 'Running on %s\n' "$(system.host-name)"
system.host-name() {
  if [[ "$#" -ne 0 ]]; then
    _arg.invalid
    return 64
  fi

  local value=''
  if command -v hostname >/dev/null 2>&1 && value="$(hostname 2>/dev/null)" && [[ -n "${value}" ]]; then
    printf '%s\n' "${value}"
    return 0
  fi
  if command -v hostnamectl >/dev/null 2>&1 && value="$(hostnamectl --transient 2>/dev/null)" && [[ -n "${value}" ]]; then
    printf '%s\n' "${value}"
    return 0
  fi
  [[ -n "${HOSTNAME:-}" ]] || return 1
  printf '%s\n' "${HOSTNAME}"
}

# @description Validate one portable device and host name.
# @internal
_system.validate-host-name() {
  local LC_ALL=C
  if [[ "$#" -ne 1 || "${#1}" -gt 63 ]] ||
    ! ( [[ "$1" =~ ^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?$ ]] ); then
    _console.write-error 'Use a host name of 1 to 63 ASCII letters, digits, or hyphens, beginning and ending with a letter or digit.'
    return 64
  fi
}

# @description Set the persistent device name and host name on macOS, Ubuntu, or Fedora.
#
# macOS preserves the input case in ComputerName and uses lowercase for
# LocalHostName and HostName. Ubuntu and Fedora preserve the input case in
# the pretty name and use lowercase for static and transient names.
# Existing Ubuntu 127.0.1.1 host entries follow the lowercase network name.
# The names are read back, and a failed operation restores the saved names.
#
# @arg $1 string One DNS label of 1 to 63 ASCII letters, digits, or hyphens; the first and last characters must be letters or digits.
# @stderr An invalid name, an unsupported platform, or a setting or restoration failure.
# @exitcode 0 Display names preserve the input case and network names match its lowercase form.
# @exitcode 64 The name or argument count is invalid.
# @exitcode 69 The platform or its naming command is unavailable.
# @exitcode 74 A name could not be read, written, verified, or restored.
# @exitcode 77 sudo authentication failed.
# @exitcode other The status of the root helper.
# @example
#   system.set-host-name Workstation-01
#   system.host-name
#   # workstation-01
system.set-host-name() {
  _system.validate-host-name "$@" || return "$?"
  case "$(_platform.identifier)" in
    darwin | ubuntu | fedora) ;;
    *) _console.write-error 'Device names are supported on macOS, Ubuntu, and Fedora.'; return 69 ;;
  esac
  _bashstock.run-as-root set-host-name "$@"
}

# @description Set and verify the Linux host names, restoring saved values after a failure.
# @internal
_system.set-linux-host-name() {
  shell.command.require hostnamectl || return "$?"
  local name="$1" network_name='' expected_name='' kind='' value='' status=0 index=0 hosts='' update_hosts=false
  local host_name_types=(static transient pretty) saved_host_names=()
  network_name="$(string.lower "${name}")" || return "$?"
  for kind in "${host_name_types[@]}"; do
    value="$(hostnamectl "--${kind}")" || return 74
    saved_host_names+=("${value}")
  done
  if [[ "$(_platform.identifier)" == ubuntu ]] && [[ -f /etc/hosts ]] &&
    grep -Eq '^127\.0\.1\.1[[:space:]]+[^[:space:]#]+' /etc/hosts; then
    hosts="$(cat /etc/hosts && printf '.')" || return 74
    hosts="${hosts%.}"
    update_hosts=true
  fi
  # Setting all names at once can leave PrettyHostname empty when the input
  # already looks like a DNS label. Set each name explicitly instead.
  for kind in "${host_name_types[@]}"; do
    expected_name="${network_name}"
    [[ "${kind}" != pretty ]] || expected_name="${name}"
    hostnamectl "--${kind}" set-hostname "${expected_name}" || { status=74; break; }
  done
  if [[ "${status}" -eq 0 && "${update_hosts}" == true ]]; then
    file.replace-text /etc/hosts '^127\.0\.1\.1[[:space:]]+[^[:space:]#]+' "127.0.1.1 ${network_name}" || status=74
  fi
  for kind in "${host_name_types[@]}"; do
    [[ "${status}" -eq 0 ]] || break
    expected_name="${network_name}"
    [[ "${kind}" != pretty ]] || expected_name="${name}"
    value="$(hostnamectl "--${kind}")" || status=74
    if [[ "${value}" != "${expected_name}" ]]; then
      _console.write-error "The ${kind} host name is '${value}', expected '${expected_name}'."
      status=74
    fi
  done
  [[ "${status}" -ne 0 ]] || return 0
  _console.write-error "Could not set and verify the device name: ${name}"
  for kind in "${host_name_types[@]}"; do
    hostnamectl "--${kind}" set-hostname "${saved_host_names[index]}" ||
      _console.write-error "Could not restore the ${kind} host name."
    index=$((index + 1))
  done
  if [[ "${update_hosts}" == true ]]; then
    file.write-text /etc/hosts "${hosts}" || _console.write-error 'Could not restore /etc/hosts.'
  fi
  return 74
}

# @description Write the kernel name.
#
# @noargs
# @stdout The output of uname -s, such as Linux or Darwin.
# @exitcode 0 The name was written.
# @exitcode 64 An argument was given.
# @exitcode 69 uname is unavailable.
# @example
#   system.kernel-name
system.kernel-name() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; command -v uname >/dev/null 2>&1 || return 69; uname -s; }

# @description Write the distribution name.
#
# @noargs
# @stdout darwin, ubuntu, fedora, or the ID from /etc/os-release.
# @exitcode 0 The name was written.
# @exitcode 64 An argument was given.
# @exitcode 69 The distribution cannot be identified.
# @example
#   [[ "$(system.distribution-name)" == ubuntu ]] && sudo apt-get update
system.distribution-name() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _platform.identifier; }

# @description Enable system sleep.
#
# @noargs
# @exitcode 0 Sleep is enabled again.
# @exitcode 64 An argument was given.
# @exitcode 69 A required command is missing, or the operating system is unsupported.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of pmset or systemctl.
# @example
#   system.enable-sleep
system.enable-sleep() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  case "$(system.operating-system)" in
    darwin)
      shell.command.require pmset || return "$?"
      shell.command.run-as-root pmset -a sleep 1
      ;;
    linux)
      shell.command.require systemctl || return "$?"
      shell.command.run-as-root systemctl unmask \
        sleep.target suspend.target hibernate.target hybrid-sleep.target
      ;;
    *) return 69 ;;
  esac
}

# @description Disable system sleep.
#
# On Linux the sleep, suspend, hibernate, and hybrid-sleep targets are masked; on macOS pmset sets sleep to 0.
#
# @noargs
# @exitcode 0 Sleep is disabled until system.enable-sleep.
# @exitcode 64 An argument was given.
# @exitcode 69 A required command is missing, or the operating system is unsupported.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of pmset or systemctl.
# @example
#   system.disable-sleep
system.disable-sleep() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  case "$(system.operating-system)" in
    darwin)
      shell.command.require pmset || return "$?"
      shell.command.run-as-root pmset -a sleep 0
      ;;
    linux)
      shell.command.require systemctl || return "$?"
      shell.command.run-as-root systemctl mask \
        sleep.target suspend.target hibernate.target hybrid-sleep.target
      ;;
    *) return 69 ;;
  esac
}

# @description Disable automatic screen locking for the current user.
#
# Linux changes GNOME's lock-enabled setting. macOS turns off the password
# prompt after the screen saver or display turns off with sysadminctl, which
# asks for the current user's login password; macOS no longer reads
# com.apple.screensaver askForPassword. Neither changes system sleep or
# whether the screen saver starts.
#
# @noargs
# @exitcode 0 Automatic screen locking is disabled.
# @exitcode 64 An argument was given.
# @exitcode 69 The operating system is unsupported, or a required command is missing.
# @exitcode 74 The screen-lock setting could not be changed, such as after a wrong password.
# @example
#   system.disable-auto-lock
system.disable-auto-lock() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local lock_status=''
  case "$(system.operating-system)" in
    linux)
      shell.command.require gsettings || return "$?"
      gsettings set org.gnome.desktop.screensaver lock-enabled false || return 74
      ;;
    darwin)
      shell.command.require sysadminctl || return "$?"
      # sysadminctl changes the setting of the user who runs it, so it must not run through sudo.
      sysadminctl -screenLock off -password - || return 74
      # sysadminctl can exit 0 after a refused password, so the setting is read back.
      lock_status="$(sysadminctl -screenLock status 2>&1)" || return 74
      [[ "${lock_status}" == *'screenLock is off'* ]] || return 74
      ;;
    *) return 69 ;;
  esac
}

# @description Enable automatic screen locking for the current user.
#
# Linux enables GNOME's lock-enabled setting and sets lock-delay. macOS asks
# for the password after the screen saver or display turns off, set with
# sysadminctl, which asks for the current user's login password. Neither
# changes system sleep or when the screen saver starts.
#
# @arg $1 integer Optional seconds between the screen saver or display turning off and the lock. Defaults to 0, which locks immediately.
# @exitcode 0 Automatic screen locking is enabled.
# @exitcode 64 The argument count is wrong, or the delay is not a non-negative integer.
# @exitcode 69 The operating system is unsupported, or a required command is missing.
# @exitcode 74 The screen-lock setting could not be changed, such as after a wrong password.
# @example
#   system.enable-auto-lock
#   system.enable-auto-lock 300
system.enable-auto-lock() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local delay="${1:-0}" lock_status='' expected=''
  ( [[ "${delay}" =~ ^[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  delay="$((10#${delay}))"
  case "$(system.operating-system)" in
    linux)
      shell.command.require gsettings || return "$?"
      gsettings set org.gnome.desktop.screensaver lock-delay "${delay}" || return 74
      gsettings set org.gnome.desktop.screensaver lock-enabled true || return 74
      ;;
    darwin)
      shell.command.require sysadminctl || return "$?"
      if [[ "${delay}" -eq 0 ]]; then
        expected='screenLock delay is immediate'
        sysadminctl -screenLock immediate -password - || return 74
      else
        expected="screenLock delay is ${delay} seconds"
        sysadminctl -screenLock "${delay}" -password - || return 74
      fi
      # sysadminctl can exit 0 after a refused password, so the setting is read back.
      lock_status="$(sysadminctl -screenLock status 2>&1)" || return 74
      [[ "${lock_status}" == *"${expected}"* ]] || return 74
      ;;
    *) return 69 ;;
  esac
}

# @description Read a host name from the controlling terminal, showing the current one.
# @internal
# @arg $1 string The current host name.
# @stdout The line that was read, which is empty to keep the current name.
_system.read-host-name() {
  [[ "$#" -eq 1 ]] || return 64
  local value=''
  printf 'Host name (Enter keeps %s): ' "$1" >/dev/tty
  IFS= read -r value </dev/tty || return 74
  printf '%s\n' "${value}"
}

# @description Set the device and host name during a setup, from an argument, HOST_NAME, or the terminal.
#
# The name comes from the argument, then from HOST_NAME, then from the
# controlling terminal, where Enter keeps the current name. Without any of
# them, as in an unattended run, the current name stays. A given name goes
# to system.set-host-name, so running the setup again with the same name
# changes nothing.
#
# @arg $1 string Optional name. Defaults to HOST_NAME, then to input from the controlling terminal.
# @stderr An invalid name, or what system.set-host-name reports.
# @exitcode 0 The name was set or kept.
# @exitcode 64 More than one argument was given, or the name is invalid.
# @exitcode 74 The terminal could not be read.
# @exitcode other The status of system.set-host-name.
# @example
#   HOST_NAME=Workstation-01 system.setup-host-name
#   system.setup-host-name
system.setup-host-name() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local name="${1:-${HOST_NAME:-}}" current=''
  if [[ -z "${name}" ]] && terminal.is-available; then
    current="$(system.host-name)" || current=''
    name="$(_system.read-host-name "${current}")" || return "$?"
  fi
  [[ -n "${name}" ]] || return 0
  system.set-host-name "${name}"
}
