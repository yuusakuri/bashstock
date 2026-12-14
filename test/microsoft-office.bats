#!/usr/bin/env bats

load test_helper

# @description Record downloads, signature checks, and administrator calls in order.
prepare_microsoft_install() {
  export TMPDIR="${BATS_TEST_TMPDIR}"
  MS_INSTALL_LOG="${BATS_TEST_TMPDIR}/install.log"
  : >"${MS_INSTALL_LOG}"
  # shellcheck disable=SC2317
  _package.platform() { printf 'darwin\n'; }
  # shellcheck disable=SC2317
  curl() {
    local url="${!#}" pkg='' headers=''
    [[ "$*" == *"--proto =https --proto-redir =https"* ]] || return 22
    while [[ "$#" -gt 1 ]]; do
      case "$1" in
        --output) pkg="$2"; shift ;;
        --dump-header) headers="$2"; shift ;;
      esac
      shift
    done
    [[ -n "${pkg}" && -n "${headers}" ]] || return 22
    printf 'download %s\n' "${url##*=}" >>"${MS_INSTALL_LOG}"
    if [[ "${DOWNLOAD_FAILURE:-0}" != 0 ]]; then
      printf 'partial download' >"${pkg}"
      return 22
    fi
    printf '%s\n' "${url##*=}" >"${pkg}"
    printf 'HTTP/2 200\r\n\r\n' >"${headers}"
    printf '%s' "${url}"
  }
  # shellcheck disable=SC2317
  pkgutil() {
    [[ "$1" == --check-signature && -s "$2" ]] || return 1
    printf 'check %s\n' "$(<"$2")" >>"${MS_INSTALL_LOG}"
    printf '   Status: %s\n   Certificate Chain:\n    1. %s\n' \
      "${SIGNATURE_STATUS:-signed by a developer certificate issued by Apple for distribution}" \
      "${SIGNER:-Developer ID Installer: Microsoft Corporation (UBF8T346G9)}"
    return "${SIGNATURE_EXIT:-0}"
  }
  # shellcheck disable=SC2317
  shell.command.run-as-root() {
    [[ "$1 $2 $4 $5" == '/usr/sbin/installer -pkg -target /' && -s "$3" ]] || return 64
    printf 'install %s\n' "$(<"$3")" >>"${MS_INSTALL_LOG}"
    return "${INSTALL_EXIT:-0}"
  }
}

@test "Office and Teams use separate current packages and Word and Teams can be installed independently" {
  prepare_microsoft_install
  run microsoft-office.install
  [ "$status" -eq 0 ]
  [ "$(<"${MS_INSTALL_LOG}")" = $'download 525133\ncheck 525133\ninstall 525133\ndownload 2249065\ncheck 2249065\ninstall 2249065' ]
  : >"${MS_INSTALL_LOG}"
  run microsoft-office.install word
  [ "$status" -eq 0 ]
  [ "$(<"${MS_INSTALL_LOG}")" = $'download 525134\ncheck 525134\ninstall 525134' ]
  : >"${MS_INSTALL_LOG}"
  run microsoft-teams.install
  [ "$status" -eq 0 ]
  [ "$(<"${MS_INSTALL_LOG}")" = $'download 2249065\ncheck 2249065\ninstall 2249065' ]
  [ -z "$(find "${TMPDIR}" -maxdepth 1 -name 'bashstock.*')" ]
}

@test "Office rejects invalid arguments, unsafe packages, and download failures before installation" {
  prepare_microsoft_install
  run microsoft-office.install excel
  [ "$status" -eq 64 ]
  run microsoft-office.install word extra
  [ "$status" -eq 64 ]
  run microsoft-teams.install extra
  [ "$status" -eq 64 ]
  [ ! -s "${MS_INSTALL_LOG}" ]

  SIGNER='Developer ID Installer: Other (ABC1234567)' run microsoft-office.install
  [ "$status" -eq 65 ]
  [ "$(<"${MS_INSTALL_LOG}")" = $'download 525133\ncheck 525133' ]
  SIGNATURE_STATUS='signed by an untrusted certificate' run microsoft-office.install word
  [ "$status" -eq 65 ]
  SIGNATURE_EXIT=1 run microsoft-teams.install
  [ "$status" -eq 65 ]
  DOWNLOAD_FAILURE=1 run microsoft-office.install
  [ "$status" -eq 74 ]
  ! grep -q '^install ' "${MS_INSTALL_LOG}" || false
  [ -z "$(find "${TMPDIR}" -maxdepth 1 -name 'bashstock.*')" ]
}

@test "Microsoft installers reject Linux and stop after the first failed installation" {
  prepare_microsoft_install
  _package.platform() { printf 'ubuntu\n'; }
  run microsoft-office.install
  [ "$status" -eq 69 ]
  run microsoft-teams.install
  [ "$status" -eq 69 ]
  [ ! -s "${MS_INSTALL_LOG}" ]

  _package.platform() { printf 'darwin\n'; }
  INSTALL_EXIT=77 run microsoft-office.install
  [ "$status" -eq 77 ]
  [ "$(<"${MS_INSTALL_LOG}")" = $'download 525133\ncheck 525133\ninstall 525133' ]
  [ -z "$(find "${TMPDIR}" -maxdepth 1 -name 'bashstock.*')" ]
}
