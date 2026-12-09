#!/usr/bin/env bash
# @file sourcetree
# @brief Sourcetree installation on macOS.
# @description Sourcetree, a graphical Git client, is installed with Homebrew (the sourcetree cask). Atlassian provides it only for macOS and Windows.

# shellcheck disable=SC2119,SC2120

# @description Install Sourcetree with Homebrew on macOS.
#
# The sourcetree cask installs the application into /Applications, and
# Sourcetree updates itself afterward.
#
# @arg $1 string Optional Sourcetree version; only the current Homebrew version is accepted.
# @exitcode 0 Sourcetree is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The system is not macOS, or the version is not the current one.
# @exitcode other The status of brew.
# @example
#   sourcetree.install
sourcetree.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask sourcetree "${1:-}"
}
