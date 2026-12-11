#!/usr/bin/env bash
# @file zoom
# @brief zoom installation.
# @description Install zoom with Homebrew on macOS.

# shellcheck disable=SC2119,SC2120

# @description Install Zoom with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 Zoom is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   zoom.install
zoom.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask zoom "${1:-}"
}
