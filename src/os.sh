#!/usr/bin/env bash
# @file os
# @brief Dispatch of platform operations to the supported operating systems.
# @description Each platform operation is implemented by os-darwin, os-ubuntu, or os-fedora.

# @description Write the identifier of the supported operating-system provider.
# @internal
_platform.identifier() {
  if [[ "$#" -ne 0 ]]; then
    return 64
  fi

  local operating_system=''
  local key=''
  local value=''
  operating_system="$(system.operating-system)" || return "$?"
  if [[ "${operating_system}" == 'darwin' ]]; then
    printf 'darwin\n'
    return 0
  fi
  if [[ "${operating_system}" != 'linux' || ! -r /etc/os-release ]]; then
    printf 'unknown\n'
    return 0
  fi

  while IFS='=' read -r key value; do
    if [[ "${key}" == 'ID' ]]; then
      value="${value#\"}"
      value="${value%\"}"
      case "${value}" in
        ubuntu | fedora)
          printf '%s\n' "${value}"
          ;;
        *)
          printf 'unknown\n'
          ;;
      esac
      return 0
    fi
  done </etc/os-release

  printf 'unknown\n'
}

# @description Write one value from /etc/os-release without evaluating the file.
# @internal
_platform.os-release-value() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[A-Z_]+$ ]] ) || return 64
  [[ -r /etc/os-release ]] || return 66
  local key='' value=''
  while IFS='=' read -r key value; do
    [[ "${key}" == "$1" ]] || continue
    value="${value#\"}"
    value="${value%\"}"
    printf '%s\n' "${value}"
    return 0
  done </etc/os-release
  return 1
}

# @description Write the login shell of the user who ran sudo, or a default shell.
#
# The invoking user is SUDO_USER. Root, a missing user, and a shell that is not
# an executable absolute path give the default.
# @internal
# @arg $1 string Default shell.
_platform.invoking-user-shell() {
  [[ "$#" -eq 1 ]] || return 64
  local user="${SUDO_USER:-}" shell=''
  if [[ -n "${user}" && "${user}" != 'root' ]]; then
    case "$(system.operating-system)" in
      darwin)
        shell="$(dscl . -read "/Users/${user}" UserShell 2>/dev/null)" || shell=''
        shell="${shell#UserShell: }"
        ;;
      linux)
        shell="$(getent passwd "${user}" 2>/dev/null)" || shell=''
        shell="${shell##*:}"
        ;;
    esac
  fi
  [[ "${shell}" == /* && -x "${shell}" ]] || shell="$1"
  printf '%s\n' "${shell}"
}

# @description Return unavailable until an operating-system provider defines user creation.
# @internal
_platform.create-system-user() {
  return 69
}

# @description Return unavailable until an operating-system provider defines login creation.
# @internal
_platform.create-login-user() {
  return 69
}

# @description Return unavailable until an operating-system provider defines device naming.
# @internal
_platform.set-host-name() { return 69; }

# @description Return unavailable until an operating-system provider defines ownership changes.
# @internal
_platform.change-owner-recursively() {
  return 69
}
