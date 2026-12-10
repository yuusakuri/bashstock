#!/usr/bin/env bash
# @file samba
# @brief Samba installation.
# @description Samba is installed with Homebrew on macOS and from the system packages on Ubuntu and Fedora, where its file server is started.

# shellcheck disable=SC2119,SC2120

# @description Write Samba versions available to the current platform.
#
# @noargs
# @stdout Samba versions, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported.
# @example
#   samba.versions | tail -n 1
samba.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.versions samba
}

# @description Install Samba's file server and client, and on Linux start the file server.
#
# macOS installs the Homebrew formula samba for smbclient and the other client
# tools; macOS shares files with its own SMB server, so the formula's server is
# not started. Ubuntu installs samba and smbclient, and Fedora installs samba
# and samba-client, both at the same version; the file server (smbd on
# Ubuntu, smb on Fedora) is then enabled at boot and started. Shares, Samba
# passwords, firewall rules, and SELinux labels are left as they are.
#
# @arg $1 string Optional version from samba.versions. Defaults to the newest one.
# @exitcode 0 Samba is installed, and on Linux the file server is enabled and running.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode other The status of the package manager or systemctl.
# @example
#   samba.install
#   smbclient --list localhost --no-pass
samba.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local platform='' version="${1:-}"
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      _package.install-version samba "${version}"
      ;;
    ubuntu)
      _package.install "samba${version:+=${version}}" "smbclient${version:+=${version}}" || return "$?"
      _package.enable-service smbd
      ;;
    fedora)
      _package.install "samba${version:+=${version}}" "samba-client${version:+=${version}}" || return "$?"
      _package.enable-service smb
      ;;
  esac
}
