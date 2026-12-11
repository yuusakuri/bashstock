#!/usr/bin/env bash
# @file shell
# @brief Inspection, startup settings, interactive prompts, command lookup, and administrator execution of the current shell.
# @description Tests return 0 or 1 without output; prompts read from the controlling terminal and write the answer to standard output; administrator execution uses sudo only when the current user is not root.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Test whether a shell function is defined.
#
# @arg $1 string Function name.
# @exitcode 0 The function is defined.
# @exitcode 1 No function has that name.
# @exitcode 64 The name is empty, starts with a dash, or contains a newline.
# @example
#   shell.is-function-defined node.install && node.install
shell.is-function-defined() {
  if [[ "$#" -ne 1 || -z "$1" || "$1" == -* ]] ||
    ! _string.require-one-line "$1"; then
    _arg.invalid
    return 64
  fi

  declare -F "$1" >/dev/null 2>&1
}

# @description Set the default editor of new Bash and Zsh sessions and the current process.
#
# @arg $1 string Optional editor command. Defaults to code --wait.
# @arg $2 string Optional comma-separated shells, bash and zsh. Defaults to bash.
# @set EDITOR is exported in the current process.
# @exitcode 0 The editor was set.
# @exitcode 64 More than two arguments were given or the shell list is invalid.
# @exitcode other The status of env.set-variable.
# @example
#   shell.editor.set-default vim bash,zsh
shell.editor.set-default() {
  [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }
  env.set-variable EDITOR "${1:-code --wait}" "${2:-bash}"
}

# @description Make Bash and Zsh completion ignore letter case.
#
# Bash reads the setting from $HOME/.inputrc. A new .inputrc first includes
# /etc/inputrc, because Readline stops reading the system file once a
# personal one exists. Zsh receives a matcher-list zstyle in $HOME/.zshrc.
#
# @arg $1 string Optional comma-separated shells, bash and zsh. Defaults to bash,zsh.
# @exitcode 0 The setting was written.
# @exitcode 64 More than one argument was given or the shell list is invalid.
# @exitcode other The status of the file operation that failed.
# @example
#   shell.completion.enable-ignore-case bash
shell.completion.enable-ignore-case() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local shells="${1:-bash,zsh}" shell='' line=''
  ( [[ "${shells}" =~ ^(bash|zsh)(,(bash|zsh))*$ ]] ) || { _arg.invalid; return 64; }
  local _util_shells=()
  IFS=',' read -r -a _util_shells <<<"${shells}"
  for shell in "${_util_shells[@]}"; do
    case "${shell}" in
      bash)
        if [[ ! -e "${HOME}/.inputrc" ]]; then
          if [[ -r /etc/inputrc ]]; then line=$'$include /etc/inputrc\n'; else line=''; fi
          file.write-text "${HOME}/.inputrc" "${line}" || return "$?"
        fi
        file.replace-text-or-append "${HOME}/.inputrc" '^set[[:space:]]+completion-ignore-case[[:space:]].*$' \
          'set completion-ignore-case on' || return "$?"
        ;;
      zsh)
        line="zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'"
        if [[ ! -f "${HOME}/.zshrc" ]] || ! grep -Fqx -- "${line}" "${HOME}/.zshrc"; then
          file.append-text "${HOME}/.zshrc" "${line}"$'\n' || return "$?"
        fi
        ;;
    esac
  done
}

# @description Allow comments that start with # in interactive Zsh sessions.
#
# setopt interactivecomments is written to ~/.zshrc once.
#
# @noargs
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode 74 ~/.zshrc could not be written.
# @example
#   shell.zsh.enable-interactive-comments
shell.zsh.enable-interactive-comments() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  file.ensure-exists "${HOME}/.zshrc" || return "$?"
  file.replace-text-or-append "${HOME}/.zshrc" '^setopt interactivecomments.*$' 'setopt interactivecomments'
}

# @description Read one line from standard input and preserve a final partial line.
# @internal
_shell.read-answer() {
  if [[ "$#" -ne 0 ]]; then
    return 64
  fi

  local value=''
  if IFS= read -r value; then
    printf '%s\n' "${value}"
    return 0
  fi
  if [[ -n "${value}" ]]; then
    printf '%s\n' "${value}"
    return 0
  fi
  return 66
}

# @description Read and normalize a yes-or-no answer.
#
# The question goes to standard error and the answer is read from standard input.
# y and n are accepted as abbreviations, without regard to case.
#
# @arg $1 string Question without newlines.
# @arg $2 string Optional default for an empty answer: yes or no. Without it an empty answer is invalid.
# @stdout yes or no.
# @stderr The question followed by [yes/no], and a message when the answer is invalid.
# @exitcode 0 An answer was written.
# @exitcode 64 The answer or the default is invalid.
# @exitcode 66 Standard input ended before an answer.
# @example
#   if [[ "$(shell.confirm 'Remove the cache?' no)" == yes ]]; then
#     rm -rf -- "${cache}"
#   fi
shell.confirm() {
  if [[ "$#" -lt 1 || "$#" -gt 2 ]] ||
    ! _string.require-one-line "$1"; then
    _arg.invalid
    return 64
  fi

  local message="$1"
  local default="${2-}"
  local value=''

  if [[ -n "${default}" && "${default}" != 'yes' && "${default}" != 'no' ]]; then
    _arg.invalid
    return 64
  fi

  printf '%s [yes/no]: ' "${message}" >&2
  value="$(_shell.read-answer)" || return "$?"
  value="$(string.lower "${value}")" || return "$?"
  case "${value}" in
    y | yes)
      printf 'yes\n'
      ;;
    n | no)
      printf 'no\n'
      ;;
    '')
      if [[ -z "${default}" ]]; then
        _console.write-error 'Answer yes or no.'
        return 64
      fi
      printf '%s\n' "${default}"
      ;;
    *)
      _console.write-error 'Answer yes or no.'
      return 64
      ;;
  esac
}

# @description Read one line and substitute a default only for empty input.
#
# @arg $1 string Prompt without newlines.
# @arg $2 string Value to use when the line is empty.
# @stdout The line that was read, or the default.
# @stderr The prompt followed by a colon.
# @exitcode 0 A value was written.
# @exitcode 64 The prompt contains a newline, or the argument count is not two.
# @exitcode 66 Standard input ended before a line.
# @example
#   name="$(shell.read-line 'Branch' main)"
shell.read-line() {
  if [[ "$#" -ne 2 ]] || ! _string.require-one-line "$1"; then
    _arg.invalid
    return 64
  fi

  local value=''
  printf '%s: ' "$1" >&2
  value="$(_shell.read-answer)" || return "$?"
  if [[ -z "${value}" ]]; then
    value="$2"
  fi
  printf '%s\n' "${value}"
}

# @description Read and normalize a yes, no, or cancel answer.
#
# y, n, and c are accepted as abbreviations, without regard to case.
#
# @arg $1 string Question without newlines.
# @arg $2 string Optional default for an empty answer: yes, no, or cancel.
# @stdout yes, no, or cancel.
# @stderr The question followed by [yes/no/cancel], and a message when the answer is invalid.
# @exitcode 0 An answer was written.
# @exitcode 64 The answer or the default is invalid.
# @exitcode 66 Standard input ended before an answer.
# @example
#   case "$(shell.confirm-or-cancel 'Overwrite settings.json?' cancel)" in
#     yes) cp new.json settings.json ;;
#     cancel) return 1 ;;
#   esac
shell.confirm-or-cancel() {
  if [[ "$#" -lt 1 || "$#" -gt 2 ]] ||
    ! _string.require-one-line "$1"; then
    _arg.invalid
    return 64
  fi

  local message="$1"
  local default="${2-}"
  local value=''

  case "${default}" in
    '' | yes | no | cancel)
      ;;
    *)
      _arg.invalid
      return 64
      ;;
  esac

  printf '%s [yes/no/cancel]: ' "${message}" >&2
  value="$(_shell.read-answer)" || return "$?"
  value="$(string.lower "${value}")" || return "$?"
  case "${value}" in
    y | yes)
      printf 'yes\n'
      ;;
    n | no)
      printf 'no\n'
      ;;
    c | cancel)
      printf 'cancel\n'
      ;;
    '')
      if [[ -z "${default}" ]]; then
        _console.write-error 'Answer yes, no, or cancel.'
        return 64
      fi
      printf '%s\n' "${default}"
      ;;
    *)
      _console.write-error 'Answer yes, no, or cancel.'
      return 64
      ;;
  esac
}

# @description Display indexed choices and write the selected value.
#
# @arg $1 string Message shown above the choices.
# @arg $@ string Choices without newlines; at least one.
# @stdout The chosen value.
# @stderr The message, the numbered choices, a Selection: prompt, and a message when the selection is invalid.
# @exitcode 0 A choice was written.
# @exitcode 64 The selection is not a listed number, or an argument is invalid.
# @exitcode 66 Standard input ended before a selection.
# @example
#   version="$(shell.choose-one 'Node.js version' 20.18.0 22.11.0)"
shell.choose-one() {
  if [[ "$#" -lt 2 ]] || ! _string.require-one-line "$1"; then
    _arg.invalid
    return 64
  fi

  local message="$1"
  local items=()
  local item=''
  local index=''
  local selected=''
  shift
  items=("$@")

  for item in "${items[@]}"; do
    if ! _string.require-one-line "${item}"; then
      _arg.invalid
      return 64
    fi
  done

  printf '%s\n' "${message}" >&2
  for ((index = 0; index < ${#items[@]}; index++)); do
    printf '%s) %s\n' "$((index + 1))" "${items[index]}" >&2
  done
  printf 'Selection: ' >&2

  selected="$(_shell.read-answer)" || return "$?"
  if ! _number.is-positive-integer-at-most "${selected}" 2147483647; then
    _console.write-error "Choose a number from 1 to ${#items[@]}."
    return 64
  fi
  if ((10#${selected} > ${#items[@]})); then
    _console.write-error "Choose a number from 1 to ${#items[@]}."
    return 64
  fi
  printf '%s\n' "${items[10#${selected}-1]}"
}

# @description Wait for one line from the controlling terminal.
#
# @arg $1 string Optional message. Defaults to "Press Enter to continue.".
# @exitcode 0 A line was read.
# @exitcode 64 More than one argument was given.
# @exitcode 69 No controlling terminal is available.
# @exitcode 74 The terminal could not be read.
# @example
#   shell.pause 'Connect the device, then press Enter.'
shell.pause() {
  if [[ "$#" -gt 1 ]]; then _arg.invalid; return 64; fi
  local message="${1:-Press Enter to continue.}"
  terminal.is-available || return 69
  local line=''
  IFS= read -r -p "${message}" line </dev/tty || return 74
}

# @description Test whether a command name resolves in the current environment.
#
# Functions, aliases, builtins, and executables on PATH all count.
#
# @arg $1 string Command name; it must not start with a dash.
# @exitcode 0 The command resolves.
# @exitcode 1 The command does not resolve.
# @exitcode 64 The name is empty, starts with a dash, or contains a newline.
# @example
#   shell.command.exists docker && docker version
shell.command.exists() {
  if [[ "$#" -ne 1 || -z "$1" || "$1" == -* ]] ||
    ! _string.require-one-line "$1"; then
    _arg.invalid
    return 64
  fi

  command -v "$1" >/dev/null 2>&1
}

# @description Require a command name to resolve in the current environment.
#
# @arg $1 string Command name.
# @stderr A message naming the command when it is unavailable.
# @exitcode 0 The command resolves.
# @exitcode 64 The name is invalid.
# @exitcode 69 The command is unavailable.
# @example
#   shell.command.require curl || return "$?"
shell.command.require() {
  if [[ "$#" -ne 1 ]]; then
    _arg.invalid
    return 64
  fi

  # shell.command.exists writes only its own usage, which this function writes instead.
  # The status is read right after the check, since $? after fi is always 0.
  local status=0
  shell.command.exists "$1" 2>/dev/null || status="$?"
  [[ "${status}" -ne 0 ]] || return 0
  if [[ "${status}" -eq 64 ]]; then
    _arg.invalid
    return 64
  fi

  _console.write-error "Required command is unavailable: $1"
  return 69
}

# @description Run a command directly as root or through validated sudo access.
#
# The command runs as is when the process is already root. Otherwise sudo
# validates the credentials first, and asks for none when a NOPASSWD rule
# already lets the user through. With a controlling terminal, sudo can ask
# for a password, including in a noninteractive Bash started from Zsh or with
# piped input. Without a terminal, sudo never waits for a password.
#
# @arg $1 string Command to run.
# @arg $@ string Arguments of the command.
# @stderr A message when sudo is missing or authentication fails.
# @exitcode 0 The command succeeded.
# @exitcode 64 No command was given.
# @exitcode 69 sudo is unavailable.
# @exitcode 77 sudo refused the credentials or would need a password without a controlling terminal.
# @exitcode other The status of the command.
# @example
#   shell.command.run-as-root install -m 0644 ./rule /etc/udev/rules.d/90-device.rules
shell.command.run-as-root() {
  if [[ "$#" -lt 1 || -z "$1" ]]; then
    _arg.invalid
    return 64
  fi

  if [[ "${EUID}" -eq 0 ]]; then
    command "$@"
    return "$?"
  fi

  if ! command -v sudo >/dev/null 2>&1; then
    _console.write-error 'sudo is required for this operation.'
    return 69
  fi

  if terminal.is-available; then
    # sudo -v asks for a password unless every sudoers rule of the user has
    # NOPASSWD, as on macOS with the %admin rule, so a passwordless rule is tried first.
    if ! sudo -n -- true 2>/dev/null && ! sudo -v; then
      _console.write-error 'sudo authentication failed; check your password and administrator access.'
      return 77
    fi
    sudo -- "$@"
  else
    if ! sudo -n -- true; then
      _console.write-error 'sudo authentication is required. Run this command in a terminal, or run sudo -v in that terminal before retrying.'
      return 77
    fi
    sudo -n -- "$@"
  fi
}

# @description Run one step of a setup function, report a failure, and return its status.
# @internal
_shell.command.run-step() {
  [[ "$#" -ge 1 ]] || return 64
  "$@"
  local status="$?"
  [[ "${status}" -eq 0 ]] || _console.write-error "Setup step failed with status ${status}: $*"
  return "${status}"
}

# @description Install ShellCheck with Homebrew on macOS.
#
# @arg $1 string Optional package version. Defaults to the package manager's current version.
# @exitcode 0 ShellCheck is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   shell.shellcheck.install
shell.shellcheck.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _package.install-version shellcheck "${1:-}"
}

# @description Install shfmt with Homebrew on macOS.
#
# @arg $1 string Optional package version. Defaults to the package manager's current version.
# @exitcode 0 shfmt is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   shell.shfmt.install
shell.shfmt.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _package.install-version shfmt "${1:-}"
}
