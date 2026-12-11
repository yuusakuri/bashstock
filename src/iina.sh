#!/usr/bin/env bash
# @file iina
# @brief IINA installation.
# @description IINA is installed with Homebrew on macOS.

# shellcheck disable=SC2119,SC2120

# @description Set IINA as the default application for video file extensions on macOS.
#
# The types are set with mac.app.default.set, so duti is not needed.
# Extensions that this macOS does not declare are reported and skipped. The
# .ts extension is left to VS Code, because TypeScript uses it too.
#
# @noargs
# @stderr Each skipped extension.
# @exitcode 0 IINA opens the listed video types.
# @exitcode 1 Launch Services refused a type.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, or osascript is unavailable.
# @exitcode other The status of osascript.
# @example
#   iina.set-default-app
iina.set-default-app() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  local bundle='com.colliderli.iina'
  local extensions=(
    mp4 mkv mov avi wmv flv webm m4v mpg mpeg 3gp m2ts mts ogv vob asf f4v rmvb divx
  )
  mac.app.default.set "${bundle}" "${extensions[@]}"
}

# @description Install IINA with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 IINA is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   iina.install
iina.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask iina "${1:-}"
}
