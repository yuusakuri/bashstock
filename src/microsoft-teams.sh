#!/usr/bin/env bash
# @file microsoft-teams
# @brief Microsoft Teams installation on macOS.
# @description Install the current standalone Microsoft Teams package directly from Microsoft.

# @description Install or update Microsoft Teams on macOS.
#
# Close Teams before installing the current signed standalone package.
#
# @noargs
# @exitcode 0 Microsoft Teams was installed.
# @exitcode 64 An argument was given.
# @exitcode 65 The package did not have a trusted Microsoft installer signature.
# @exitcode 69 The system is not macOS or a required command is unavailable.
# @exitcode 74 The package could not be downloaded or saved.
# @exitcode other The status of the macOS installer or administrator authentication.
# @example
#   microsoft-teams.install
microsoft-teams.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.install-macos-pkg 'https://go.microsoft.com/fwlink/?linkid=2249065' \
    'Developer ID Installer: Microsoft Corporation (UBF8T346G9)'
}
