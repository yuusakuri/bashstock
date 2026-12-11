#!/usr/bin/env bash
# @file chromium
# @brief Chromium installation.
# @description Ubuntu installs Chromium from the stable Snap channel, Fedora uses its system package, and macOS uses Chromium's development snapshot.

# shellcheck disable=SC2119,SC2120

# @description Install Chromium from its stable Snap channel on Ubuntu.
# @internal
_chromium.install-ubuntu() {
  [[ "$#" -eq 0 ]] || return 64
  if ! shell.command.exists snap; then
    _package.install snapd || return "$?"
  fi
  snap list chromium >/dev/null 2>&1 || shell.command.run-as-root snap install chromium --stable
}

# @description Download and install a Chromium snapshot into a macOS application directory.
# @internal
_chromium.install-darwin() (
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  local destination="$1" target="$1/Chromium.app" platform='' base='' revision=''
  local directory='' staged='' application=''
  local administrator=()
  [[ -d "${destination}" ]] || return 66
  if [[ -e "${target}" || -L "${target}" ]]; then
    [[ -x "${target}/Contents/MacOS/Chromium" ]] && return 0
    _console.write-error "Cannot install Chromium over ${target}."
    return 74
  fi
  case "$(uname -m)" in
    arm64) platform=Mac_Arm ;;
    x86_64) platform=Mac ;;
    *) return 69 ;;
  esac
  base="https://storage.googleapis.com/chromium-browser-snapshots/${platform}"
  revision="$(_package.fetch "${base}/LAST_CHANGE")" || return "$?"
  ( [[ "${revision}" =~ ^[0-9]+$ ]] ) || return 74
  shell.command.require ditto || return "$?"
  directory="$(_package.temporary-directory)" || return "$?"
  trap 'rm -rf -- "${directory}"; if [[ -n "${staged}" ]]; then ${administrator[@]+"${administrator[@]}"} rm -rf -- "${staged}"; fi' EXIT
  _package.download "${base}/${revision}/chrome-mac.zip" "${directory}/chromium.zip" || return "$?"
  ditto -x -k "${directory}/chromium.zip" "${directory}/unpacked" || return 74
  application="${directory}/unpacked/chrome-mac/Chromium.app"
  [[ -x "${application}/Contents/MacOS/Chromium" ]] || return 74
  [[ -w "${destination}" ]] || administrator=(shell.command.run-as-root)
  staged="$(${administrator[@]+"${administrator[@]}"} mktemp -d "${destination}/.bashstock-chromium.XXXXXX")" || return 74
  ${administrator[@]+"${administrator[@]}"} ditto "${application}" "${staged}/Chromium.app" || return 74
  ${administrator[@]+"${administrator[@]}"} mv -n -- "${staged}/Chromium.app" "${destination}/" || return 74
  [[ -x "${target}/Contents/MacOS/Chromium" ]] || return 74
)

# @description Install the Chromium web browser.
#
# Ubuntu uses the stable Chromium snap and installs snapd if needed. Fedora
# installs the chromium RPM with DNF. On macOS the Chromium project's latest
# build is a development snapshot without automatic updates. An existing app
# at the destination is kept if it contains the Chromium executable.
#
# @arg $1 string Optional macOS application directory. Defaults to /Applications.
# @exitcode 0 Chromium is installed.
# @exitcode 64 The arguments are invalid.
# @exitcode 66 The macOS application directory does not exist.
# @exitcode 69 The platform or a required command is unavailable.
# @exitcode 74 The snapshot could not be downloaded or installed.
# @exitcode other The status of APT, Snap, or DNF.
# @example
#   chromium.install
chromium.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin) _chromium.install-darwin "${1:-/Applications}" ;;
    ubuntu | fedora)
      [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
      if [[ "${platform}" == ubuntu ]]; then
        _chromium.install-ubuntu
      else
        _package.install chromium
      fi
      ;;
  esac
}
