#!/usr/bin/env bash
# @file command
# @brief Command lookup and administrator execution.
# @description Administrator execution uses sudo only when the current user is not root.

# @description Test whether a command name resolves in the current environment.
#
# Functions, aliases, builtins, and executables on PATH all count.
#
# @arg $1 string Command name; it must not start with a dash.
# @exitcode 0 The command resolves.
# @exitcode 1 The command does not resolve.
# @exitcode 64 The name is empty, starts with a dash, or contains a newline.
# @example
#   command.exists docker && docker version
command.exists() {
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
#   command.require curl || return "$?"
command.require() {
  if [[ "$#" -ne 1 ]]; then
    _arg.invalid
    return 64
  fi

  # command.exists writes only its own usage, which this function writes instead.
  # The status is read right after the check, since $? after fi is always 0.
  local status=0
  command.exists "$1" 2>/dev/null || status="$?"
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
#   command.run-as-root install -m 0644 ./rule /etc/udev/rules.d/90-device.rules
command.run-as-root() {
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
_command.run-step() {
  [[ "$#" -ge 1 ]] || return 64
  "$@"
  local status="$?"
  [[ "${status}" -eq 0 ]] || _console.write-error "Setup step failed with status ${status}: $*"
  return "${status}"
}
