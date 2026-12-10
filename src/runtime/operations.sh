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
  shell.command.run-as-root "${BASH}" -- "${_BASHSTOCK_FILE}" --internal-root "$@"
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

# @description Run a command for the Zsh wrapper and record the shell changes it made.
#
# Zsh runs each public function in a separate Bash process, so this function
# writes shell code to a file that applies the same changes to Zsh: the
# exported variables that the command set, changed, or removed, and the
# working directory. A file is used instead of a pipe so that a background
# process the command starts cannot keep the Zsh wrapper waiting.
#
# @arg $1 string File that receives the shell code.
# @arg $@ string Command and arguments after the file.
# @exitcode 74 The file could not be written.
# @exitcode other The status of the command.
# @internal
_bashstock.run-for-zsh() {
  [[ "$#" -ge 2 ]] || return 64
  # The state taken before the command is readonly, so a variable the command
  # sets, such as one from a dotenv file, cannot redirect or alter the report.
  local -r __bashstock_file="$1" __bashstock_directory="${PWD}"
  local -r __bashstock_before="$(export -p)" __bashstock_names="$(compgen -e)"
  local __bashstock_after='' __bashstock_status=0 __bashstock_name=''
  shift
  "$@"
  __bashstock_status="$?"
  __bashstock_after="$(compgen -e)"
  {
    # Names are read one per line, whatever IFS the command left. Only names
    # that Bash itself maintains, this function's own, and those of the Zsh
    # wrapper are left out.
    while IFS= read -r __bashstock_name; do
      case "${__bashstock_name}" in
        '' | _ | SHLVL | PWD | OLDPWD | SHELLOPTS | BASHOPTS | BASH_* | BASHSTOCK_CALLER_PID | _bashstock_* | __bashstock_*) continue ;;
      esac
      [[ $'\n'"${__bashstock_before}"$'\n' != *$'\n'"$(declare -p "${__bashstock_name}")"$'\n'* ]] ||
        continue
      printf 'export %s=%q\n' "${__bashstock_name}" "${!__bashstock_name}"
    done <<<"${__bashstock_after}"
    while IFS= read -r __bashstock_name; do
      [[ -z "${__bashstock_name}" || $'\n'"${__bashstock_after}"$'\n' == *$'\n'"${__bashstock_name}"$'\n'* ]] ||
        printf 'unset %s\n' "${__bashstock_name}"
    done <<<"${__bashstock_names}"
    [[ "${PWD}" == "${__bashstock_directory}" ]] || printf 'builtin cd -- %q\n' "${PWD}"
  } >"${__bashstock_file}" || return 74
  return "${__bashstock_status}"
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
