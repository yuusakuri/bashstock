#!/usr/bin/env bash
# @file homebrew
# @brief Homebrew installation and casks.
# @description Homebrew is installed with its official installer on macOS.

# shellcheck disable=SC2119,SC2120

# @description Install Homebrew with the official installer when it is missing.
#
# The installer runs with NONINTERACTIVE=1, so it does not wait for Return.
# sudo is validated first and asks for a password only when one is needed.
# The new Zsh sessions read brew shellenv from .zshrc, and the current
# process finds brew on PATH afterwards. Homebrew lives in /opt/homebrew.
#
# @noargs
# @exitcode 0 Homebrew is installed.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode 74 The installer could not be downloaded.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of the official installer.
# @example
#   homebrew.install
#   brew --version
homebrew.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  command -v brew >/dev/null 2>&1 && return 0
  local directory='' status=0
  directory="$(_package.temporary-directory)" || return "$?"
  _package.download https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh \
    "${directory}/install.sh" || status="$?"
  # The installer checks sudo with -n when noninteractive, so the credentials are cached first.
  [[ "${status}" -ne 0 ]] || command.run-as-root true || status="$?"
  [[ "${status}" -ne 0 ]] || env -u INTERACTIVE NONINTERACTIVE=1 /bin/bash "${directory}/install.sh" ||
    status="$?"
  rm -rf -- "${directory}"
  [[ "${status}" -eq 0 ]] || return "${status}"
  local prefix=/opt/homebrew
  file.ensure-exists "${HOME}/.zshrc" || return "$?"
  file.replace-text-or-append "${HOME}/.zshrc" '^.*brew shellenv.*$' \
    "eval \"\$(${prefix}/bin/brew shellenv)\"" || return "$?"
  PATH="${prefix}/bin:${prefix}/sbin:${PATH}"
  export PATH
}

# @description Install Homebrew casks without the quarantine attribute from now on.
#
# HOMEBREW_CASK_OPTS=--no-quarantine is written to the Bash and Zsh startup files
# and exported to the current process.
#
# @noargs
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode 74 A startup file could not be written.
# @example
#   homebrew.cask.disable-quarantine
homebrew.cask.disable-quarantine() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  env.set-variable HOMEBREW_CASK_OPTS --no-quarantine
}

# @description Let Homebrew install and upgrade without asking for confirmation from now on.
#
# Homebrew asks before brew install, reinstall, and upgrade by default.
# HOMEBREW_NO_ASK=1 is written to the Bash and Zsh startup files and exported
# to the current process.
#
# @noargs
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode 74 A startup file could not be written.
# @example
#   homebrew.disable-ask
homebrew.disable-ask() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  env.set-variable HOMEBREW_NO_ASK 1
}
