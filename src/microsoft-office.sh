#!/usr/bin/env bash
# @file microsoft-office
# @brief Microsoft Office installation on macOS.
# @description Install current Microsoft Office and Teams packages directly from Microsoft.

# @description Install or update Microsoft Office and Teams on macOS.
#
# With no argument, install Word, Excel, PowerPoint, Outlook, OneNote, and
# Microsoft AutoUpdate from the Office suite package, followed by the current
# standalone Teams package. The word argument installs only the Word package.
# Close any apps you are updating before installing. Administrator access is
# needed only to install the signed packages.
#
# @arg $1 string Optional product selection. Use word for Word only.
# @exitcode 0 The selected packages were installed.
# @exitcode 64 The argument is invalid.
# @exitcode 65 A package did not have a trusted Microsoft installer signature.
# @exitcode 69 The system is not macOS or a required command is unavailable.
# @exitcode 74 The package could not be downloaded or saved.
# @exitcode other The status of the macOS installer or administrator authentication.
# @example
#   microsoft-office.install
#   microsoft-office.install word
microsoft-office.install() {
  local signer='Developer ID Installer: Microsoft Corporation (UBF8T346G9)'
  case "$#:${1-}" in
    0:)
      _package.install-macos-pkg 'https://go.microsoft.com/fwlink/?linkid=525133' "${signer}" || return "$?"
      microsoft-teams.install
      ;;
    1:word)
      _package.install-macos-pkg 'https://go.microsoft.com/fwlink/?linkid=525134' "${signer}"
      ;;
    *) _arg.invalid; return 64 ;;
  esac
}
