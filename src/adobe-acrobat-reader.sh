#!/usr/bin/env bash
# @file adobe-acrobat-reader
# @brief adobe-acrobat-reader installation.
# @description Install adobe-acrobat-reader with Homebrew on macOS.

# shellcheck disable=SC2119,SC2120

# @description Install Adobe Acrobat Reader with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 Adobe Acrobat Reader is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   adobe-acrobat-reader.install
adobe-acrobat-reader.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask adobe-acrobat-reader "${1:-}"
}
