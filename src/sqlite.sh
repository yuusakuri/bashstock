#!/usr/bin/env bash
# @file sqlite
# @brief sqlite installation.
# @description Install sqlite with Homebrew on macOS.

# shellcheck disable=SC2119,SC2120

# @description Install SQLite with Homebrew on macOS.
#
# @arg $1 string Optional package version. Defaults to the package manager's current version.
# @exitcode 0 SQLite is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   sqlite.install
sqlite.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _package.install-version sqlite "${1:-}"
}
