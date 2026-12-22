#!/usr/bin/env bash
# @file thunderbird
# @brief Thunderbird installation.
# @description Thunderbird is installed with Homebrew on macOS and from the system package on Ubuntu and Fedora.

# shellcheck disable=SC2119,SC2120

# @description Install the Thunderbird email client.
#
# macOS installs the Homebrew cask thunderbird, which updates itself. Ubuntu
# and Fedora install the thunderbird package of the system; on Ubuntu 24.04
# and later that package installs the Snap.
#
# @arg $1 string Optional version; on macOS only the current version. Defaults to the newest one.
# @exitcode 0 Thunderbird is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode other The status of the package manager.
# @example
#   thunderbird.install
thunderbird.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local platform=''
  platform="$(_package.platform)" || return "$?"
  if [[ "${platform}" == 'darwin' ]]; then
    _package.install-cask thunderbird "${1:-}"
    return
  fi
  _package.install-version thunderbird "${1:-}"
}
