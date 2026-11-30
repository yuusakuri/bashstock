#!/usr/bin/env bash

# @description Execute this library in a separate Bash process with root privileges.
#
# Arguments are an operation name followed by its literal argument values.
# @internal
_bashstock.run-as-root() {
  if [[ "$#" -lt 1 ]]; then
    return 64
  fi
  if [[ ! -f "${_BASHSTOCK_FILE}" || ! -r "${_BASHSTOCK_FILE}" ]]; then
    return 66
  fi
  command.run-as-root "${BASH}" -- "${_BASHSTOCK_FILE}" --internal-root "$@"
}

# @description Dispatch a fixed operation name and validate inputs in the executing process.
# @internal
_bashstock.dispatch-root() {
  if [[ "$#" -lt 1 ]]; then
    return 64
  fi

  local operation="$1"
  shift
  case "${operation}" in
    append-text)
      file.append-text "$@"
      ;;
    write-text)
      file.write-text "$@"
      ;;
    replace-text)
      file.replace-text "$@"
      ;;
    replace-text-in-files)
      file.replace-text-in-files "$@"
      ;;
    replace-all-text)
      file.replace-all-text "$@"
      ;;
    replace-all-text-in-files)
      file.replace-all-text-in-files "$@"
      ;;
    replace-or-append-text)
      file.replace-or-append-text "$@"
      ;;
    replace-matches)
      file.replace-matches "$@"
      ;;
    create-system-user)
      _user.validate-system-creation "$@" || return "$?"
      _platform.create-system-user "$@"
      ;;
    create-login-user)
      _user.validate-login-creation "$@" || return "$?"
      _platform.create-login-user "$@"
      ;;
    set-host-name)
      _system.validate-host-name "$@" || return "$?"
      _platform.set-host-name "$@"
      ;;
    change-owner-recursively)
      _path.validate-ownership "$@" || return "$?"
      _platform.change-owner-recursively "$@"
      ;;
    *)
      return 64
      ;;
  esac
}

# @description Accept only the internal execution mode and require root privileges.
# @internal
_bashstock.main() {
  if [[ "$#" -ge 1 && "$1" == '--internal-git-sequence-editor' ]]; then
    shift
    _git.sequence-editor "$@"
    return "$?"
  fi
  if [[ "$#" -lt 2 || "$1" != '--internal-root' ]]; then
    return 64
  fi
  case "$2" in
    append-text | write-text | replace-text | replace-all-text | \
      replace-text-in-files | replace-all-text-in-files | replace-or-append-text | replace-matches | \
      create-system-user | create-login-user | set-host-name | change-owner-recursively) ;;
    *) return 64 ;;
  esac
  if [[ "${EUID}" -ne 0 ]]; then
    return 77
  fi
  shift
  _bashstock.dispatch-root "$@"
}
