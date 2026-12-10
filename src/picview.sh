#!/usr/bin/env bash
# @file picview
# @brief PicView installation and default application settings.
# @description PicView is installed with Homebrew on macOS and can become the default application for the images that Preview opens.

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

# @description Set PicView as the default application for the image types that Preview opens on macOS.
#
# The types are the images that macOS opens in Preview by default and that
# PicView reads: JPEG, PNG, GIF, BMP, TIFF, ICO, WebP, AVIF, HEIC and HEIF,
# Photoshop PSD, HDR and OpenEXR, XBM, DDS, TGA, JPEG XL, JPEG 2000, PGM and
# PPM, FlashPix, and camera raw formats. Types that belong to other
# applications stay with them: PDF, SVG, which editors open, PSB and XCF,
# which image editors open, and ERF, which is also a Wireshark capture. ICNS
# and PBM stay with Preview, because PicView does not read them. The types are
# set with mac.app.default.set. Preview opens these types by default, so
# macOS asks in a dialog whether to use PicView instead, and each change
# applies once it is accepted.
#
# @noargs
# @stderr Each skipped extension, and what to choose in macOS's dialog.
# @exitcode 0 PicView opens the listed image types.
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
  local extensions=(
    jpg jpeg jpe png gif bmp dib tif tiff ico webp avif heic heif psd hdr exr xbm dds tga jxl jp2
    pgm ppm fpx 3fr arw cr2 cr3 crw dcr dng mos mrw nef nrw orf pef raf raw rw2 srf
  )
  mac.app.default.set com.ruben2776.picview "${extensions[@]}" || return "$?"
  _console.write-error 'If macOS asks whether to keep Preview for an image type, choose PicView.'
}
