#!/usr/bin/env bash
# @file megasync
# @brief megasync installation.
# @description Install megasync with Homebrew on macOS.

# shellcheck disable=SC2119,SC2120

# @description Install MEGA Desktop App with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 MEGA Desktop App is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   megasync.install
megasync.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask megasync "${1:-}"
}
