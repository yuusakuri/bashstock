#!/usr/bin/env bash
# @file antigravity
# @brief antigravity installation.
# @description Install antigravity with Homebrew on macOS.

# shellcheck disable=SC2119,SC2120

# @description Install Antigravity with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 Antigravity is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   antigravity.install
antigravity.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask antigravity "${1:-}"
}

# @description Install Antigravity IDE with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 Antigravity IDE is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   antigravity.ide.install
antigravity.ide.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask antigravity-ide "${1:-}"
}
