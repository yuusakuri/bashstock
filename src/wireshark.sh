#!/usr/bin/env bash
# @file wireshark
# @brief Wireshark installation.
# @description Wireshark is installed with Homebrew on macOS and from the system package on Ubuntu and Fedora, and the current user may capture packets.

# shellcheck disable=SC2119,SC2120

# @description Write Wireshark versions available to the current platform.
#
# @noargs
# @stdout Wireshark versions, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported.
# @example
#   wireshark.versions | tail -n 1
wireshark.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local platform=''
  platform="$(_package.platform)" || return "$?"
  if [[ "${platform}" == 'darwin' ]]; then
    _package.cask-versions wireshark-app
  else
    _package.versions wireshark
  fi
}

# @description Install Wireshark and let the current user capture packets.
#
# macOS installs the Homebrew cask wireshark-app, which updates itself and
# links tshark and the other command-line tools. Its ChmodBPF package lets
# administrators and the installing user capture packets. Ubuntu installs
# the wireshark and tshark packages at one version, and Fedora the wireshark
# package, which brings tshark. The current user is added to the wireshark
# group, whose members may run dumpcap to capture. Ubuntu's package asks
# whether that group may capture, and an unattended installation answers no,
# so the answer is set to yes, also for an earlier installation. The group
# applies from the next login.
#
# @arg $1 string Optional version from wireshark.versions; on macOS only the current version. Defaults to the newest one.
# @exitcode 0 Wireshark is installed, and the current user may capture packets.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode 74 The answer of Ubuntu's package could not be set.
# @exitcode other The status of the package manager, dpkg-reconfigure, or the group change.
# @example
#   wireshark.install
#   tshark --version
wireshark.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local platform=''
  platform="$(_package.platform)" || return "$?"
  if [[ "${platform}" == ubuntu ]]; then
    _wireshark.capture.preseed || return "$?"
  fi
  wireshark.install-package "$@" || return "$?"
  case "${platform}" in
    darwin) return 0 ;;
    ubuntu) _wireshark.capture.reconfigure || return "$?" ;;
  esac
  wireshark.capture.add-current-user
}

# @description Install the Wireshark packages for the current platform.
#
# @arg $1 string Optional Wireshark package version.
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   wireshark.install-package
wireshark.install-package() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin) _package.install-cask wireshark-app "${1:-}" ;;
    ubuntu) _package.install "wireshark${1:+=$1}" "tshark${1:+=$1}" ;;
    fedora) _package.install-version wireshark "${1:-}" ;;
  esac
}

# @description Allow the wireshark group to capture packets on Ubuntu.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   wireshark.capture.allow-group
wireshark.capture.allow-group() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform ubuntu || return "$?"
  _wireshark.capture.preseed || return "$?"
  local status=''
  status="$(dpkg-query -W -f '${Status}' wireshark-common 2>/dev/null)" || return 0
  [[ "${status}" != 'install ok installed' ]] || _wireshark.capture.reconfigure
}

# @description Add the current Linux user to the wireshark capture group.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   wireshark.capture.add-current-user
wireshark.capture.add-current-user() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform ubuntu fedora || return "$?"
  _package.add-current-user-to-group wireshark
}

# @description Store the Ubuntu debconf answer that grants the wireshark group permission to capture.
# @internal
_wireshark.capture.preseed() {
  printf 'wireshark-common wireshark-common/install-setuid boolean true\n' |
    shell.command.run-as-root debconf-set-selections || return 74
}

# @description Apply the saved Ubuntu debconf answer to the installed Wireshark capture tool.
# @internal
_wireshark.capture.reconfigure() {
  shell.command.run-as-root dpkg-reconfigure -f noninteractive wireshark-common
}
