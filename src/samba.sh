#!/usr/bin/env bash
# @file samba
# @brief Samba client and file server installation.
# @description The Samba client is installed with Homebrew on macOS and from the system package on Ubuntu and Fedora; the file server is installed and started on Ubuntu and Fedora.

# shellcheck disable=SC2119,SC2120

# @description Write the package that provides the Samba client on the current platform.
# @internal
_samba.client.package() {
  [[ "$#" -eq 0 ]] || return 64
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin) printf 'samba\n' ;;
    ubuntu) printf 'smbclient\n' ;;
    fedora) printf 'samba-client\n' ;;
  esac
}

# @description Write the server package and its service on the current platform, separated by a space.
# @internal
_samba.server.names() {
  [[ "$#" -eq 0 ]] || return 64
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    ubuntu) printf 'samba smbd\n' ;;
    fedora) printf 'samba smb\n' ;;
    *)
      _console.write-error 'macOS shares files with its own SMB server; install the Samba file server on Ubuntu or Fedora.'
      return 69
      ;;
  esac
}

# @description Write Samba client versions available to the current platform.
#
# @noargs
# @stdout Versions of the client package, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported.
# @example
#   samba.client.versions | tail -n 1
samba.client.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local package=''
  package="$(_samba.client.package)" || return "$?"
  _package.versions "${package}"
}

# @description Install the Samba client, smbclient, to use SMB shares of other computers.
#
# macOS installs the Homebrew formula samba, Ubuntu the smbclient package, and
# Fedora the samba-client package. The file server is neither installed nor
# started on Ubuntu and Fedora; the Homebrew formula carries Samba's server
# programs, which are not started.
#
# @arg $1 string Optional version from samba.client.versions. Defaults to the newest one.
# @exitcode 0 The client is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode other The status of the package manager.
# @example
#   samba.client.install
#   smbclient --list fileserver.local --user alice
samba.client.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local package=''
  package="$(_samba.client.package)" || return "$?"
  _package.install-version "${package}" "${1:-}"
}

# @description Write Samba file server versions available to the current platform.
#
# @noargs
# @stdout Versions of the samba package, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is not Ubuntu or Fedora.
# @example
#   samba.server.versions | tail -n 1
samba.server.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local server_names=''
  server_names="$(_samba.server.names)" || return "$?"
  _package.versions "${server_names%% *}"
}

# @description Install the Samba file server on Ubuntu or Fedora, enable it at boot, and start it.
#
# The samba package is installed, and its file server (smbd on Ubuntu, smb on
# Fedora) is enabled at boot and started. Shares, Samba passwords, firewall
# rules, and SELinux labels are left as they are. macOS shares files with its
# own SMB server, so it is not supported there.
#
# @arg $1 string Optional version from samba.server.versions. Defaults to the newest one.
# @stderr What to use instead on macOS.
# @exitcode 0 The file server is installed, enabled at boot, and running.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is not Ubuntu or Fedora, or the version is unavailable.
# @exitcode other The status of the package manager or systemctl.
# @example
#   samba.server.install
#   sudo smbpasswd -a "$USER"
samba.server.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local server_names=''
  server_names="$(_samba.server.names)" || return "$?"
  _package.install-version "${server_names%% *}" "${1:-}" || return "$?"
  _package.enable-service "${server_names#* }"
}
