#!/usr/bin/env bash
# @file webex
# @brief webex installation.
# @description Install webex with Homebrew on macOS.

# shellcheck disable=SC2119,SC2120

# @description Install Webex with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 Webex is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   webex.install
webex.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask webex "${1:-}"
}
