#!/usr/bin/env bash
# @file ffmpeg
# @brief ffmpeg installation.
# @description Install ffmpeg with Homebrew on macOS.

# shellcheck disable=SC2119,SC2120

# @description Install FFmpeg with Homebrew on macOS.
#
# @arg $1 string Optional package version. Defaults to the package manager's current version.
# @exitcode 0 FFmpeg is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   ffmpeg.install
ffmpeg.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _package.install-version ffmpeg "${1:-}"
}
