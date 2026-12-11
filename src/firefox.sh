#!/usr/bin/env bash
# @file firefox
# @brief firefox installation.
# @description Install firefox with Homebrew on macOS.

# shellcheck disable=SC2119,SC2120

# @description Install Firefox with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 Firefox is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   firefox.install
firefox.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask firefox "${1:-}"
}
