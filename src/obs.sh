#!/usr/bin/env bash
# @file obs
# @brief obs installation.
# @description Install obs with Homebrew on macOS.

# shellcheck disable=SC2119,SC2120

# @description Install OBS Studio with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 OBS Studio is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   obs.install
obs.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask obs "${1:-}"
}
