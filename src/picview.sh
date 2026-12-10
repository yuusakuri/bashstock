#!/usr/bin/env bash
# @file picview
# @brief PicView installation and default application settings.
# @description PicView is installed with Homebrew on macOS and can become the default application for PNG and JPEG images.

# shellcheck disable=SC2119,SC2120

# @description Install PicView with Homebrew on macOS.
#
# The picview cask installs the application into /Applications.
#
# @arg $1 string Optional PicView version; only the current Homebrew version is accepted.
# @exitcode 0 PicView is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The system is not macOS, or the version is not the current one.
# @exitcode other The status of brew.
# @example
#   picview.install
picview.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask picview "${1:-}"
}

# @description Set PicView as the default application for PNG and JPEG images on macOS.
#
# Only png, jpg, and jpeg are set, because image viewers are all that open
# them. GIF, HEIC, TIFF, SVG, WebP, and the other image types keep their
# current applications. The types are set with mac.app.default.set. Preview
# opens PNG and JPEG by default, so macOS asks in a dialog whether to use
# PicView instead, and the change applies once it is accepted.
#
# @noargs
# @stderr Each skipped extension, and what to choose in macOS's dialog.
# @exitcode 0 PicView opens PNG and JPEG images.
# @exitcode 1 Launch Services refused a type.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, or osascript is unavailable.
# @exitcode other The status of osascript.
# @example
#   picview.set-default-app
#   mac.app.default.get png
picview.set-default-app() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  mac.app.default.set com.ruben2776.picview png jpg jpeg || return "$?"
  _console.write-error 'If macOS asks whether to keep Preview for PNG or JPEG images, choose PicView.'
}
