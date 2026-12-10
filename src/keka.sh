#!/usr/bin/env bash
# @file keka
# @brief Keka installation and default application settings.
# @description Keka is installed with Homebrew on macOS and can become the default application for archives that macOS and other applications do not use.

# shellcheck disable=SC2119,SC2120

# @description Install the Keka file archiver with Homebrew on macOS.
#
# The keka cask installs the application into /Applications, and Keka updates
# itself afterward.
#
# @arg $1 string Optional Keka version; only the current Homebrew version is accepted.
# @exitcode 0 Keka is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The system is not macOS, or the version is not the current one.
# @exitcode other The status of brew.
# @example
#   keka.install
keka.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask keka "${1:-}"
}

# @description Set Keka as the default application for RAR, 7-Zip, LHA, and ZIPX archives on macOS.
#
# Only rar, 7z, lzh, lha, and zipx are set: archive formats that no other
# application opens. ZIP, tar, gzip, bzip2, and xz stay with Archive Utility,
# because application documents and developer files use them too, and disk
# images, Windows executables, and comic books keep their applications. The
# types are set with mac.app.default.set. For a type that already has a
# default application, such as 7z with Archive Utility, macOS asks in a dialog
# whether to use Keka instead, and the change applies once it is accepted.
#
# @noargs
# @stderr Each skipped extension, and what to choose in macOS's dialog.
# @exitcode 0 Keka opens the listed archives.
# @exitcode 1 Launch Services refused a type.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, or osascript is unavailable.
# @exitcode other The status of osascript.
# @example
#   keka.set-default-app
#   mac.app.default.get rar
keka.set-default-app() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  mac.app.default.set com.aone.keka rar 7z lzh lha zipx || return "$?"
  _console.write-error 'If macOS asks whether to keep another application for these archives, choose Keka.'
}
