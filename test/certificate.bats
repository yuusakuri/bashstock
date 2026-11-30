#!/usr/bin/env bats

load test_helper
bats_require_minimum_version 1.5.0

# These tests replace only external boundaries: the platform, administrator
# execution, the trust store update commands, and the root-owned configuration.

# @description Record administrator commands and keep the Ubuntu configuration in the test directory.
prepare_certificate() {
  ROOT_LOG="${BATS_TEST_TMPDIR}/root.log"
  CONF="${BATS_TEST_TMPDIR}/ca-certificates.conf"
  CERTIFICATE="${BATS_TEST_TMPDIR}/Organization Root CA.pem"
  : >"${ROOT_LOG}"
  printf 'mozilla/Example.crt\n' >"${CONF}"
  printf -- '-----BEGIN CERTIFICATE-----\nMIIB\n-----END CERTIFICATE-----\n' >"${CERTIFICATE}"
  # shellcheck disable=SC2317
  command::run-as-root() { printf '%s\n' "$*" >>"${ROOT_LOG}"; }
  # shellcheck disable=SC2317
  file::replace-or-append-text-as-root() {
    [[ "$1" == /etc/ca-certificates.conf ]] || return 64
    shift
    file::replace-or-append-text "${CONF}" "$@"
  }
  # shellcheck disable=SC2317
  update-ca-certificates() { :; }
  # shellcheck disable=SC2317
  update-ca-trust() { :; }
}

@test "CA installation on Ubuntu copies the certificate, selects it once, and shows the browser steps" {
  package::_platform() { printf 'ubuntu\n'; }
  prepare_certificate
  run certificate::install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [[ "$(<"${ROOT_LOG}")" == *'install -m 0644 '*'/Organization-Root-CA.crt /usr/share/ca-certificates/organization/Organization-Root-CA.crt'$'\n''update-ca-certificates' ]]
  [ "$(<"${CONF}")" = $'mozilla/Example.crt\norganization/Organization-Root-CA.crt' ]
  [[ "$output" == *'chrome://settings/security'* ]]
  [[ "$output" == *'about:preferences#privacy'* ]]
  [[ "$output" == *"     ${CERTIFICATE}"* ]]

  # A second run and a deselected entry leave one selected entry.
  printf 'mozilla/Example.crt\n!organization/Organization-Root-CA.crt\n' >"${CONF}"
  run certificate::install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  run certificate::install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(<"${CONF}")" = $'mozilla/Example.crt\norganization/Organization-Root-CA.crt' ]

  # Replacing an installed certificate rebuilds every hash link, because the
  # file name stays the same and update-ca-certificates would see no change.
  : >"${ROOT_LOG}"
  certificate::_is-installed() { [ "$1" = /usr/share/ca-certificates/organization/Organization-Root-CA.crt ]; }
  run certificate::install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'update-ca-certificates --fresh' ]
  [ "$(grep -c '^update-ca-certificates' "${ROOT_LOG}")" -eq 1 ]
  certificate::_is-installed() { return 1; }

  # /usr/local/share/ca-certificates is read without a configuration entry.
  : >"${ROOT_LOG}"
  printf 'mozilla/Example.crt\n' >"${CONF}"
  run certificate::install-ca "${CERTIFICATE}" /usr/local/share/ca-certificates/
  [ "$status" -eq 0 ]
  [[ "$(<"${ROOT_LOG}")" == *' /usr/local/share/ca-certificates/Organization-Root-CA.crt'$'\n''update-ca-certificates' ]]
  [ "$(<"${CONF}")" = 'mozilla/Example.crt' ]
}

@test "CA installation on Fedora uses the anchors directory and update-ca-trust" {
  package::_platform() { printf 'fedora\n'; }
  prepare_certificate
  run certificate::install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [[ "$(<"${ROOT_LOG}")" == *' /etc/pki/ca-trust/source/anchors/Organization-Root-CA.crt'$'\n''update-ca-trust extract' ]]
  [ "$(<"${CONF}")" = 'mozilla/Example.crt' ]

  # update-ca-trust extract rebuilds everything, so a replacement needs nothing more.
  : >"${ROOT_LOG}"
  certificate::_is-installed() { return 0; }
  run certificate::install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'update-ca-trust extract' ]
}

@test "CA installation on macOS trusts the certificate in the System keychain" {
  package::_platform() { printf 'darwin\n'; }
  prepare_certificate
  local keychain="${BATS_TEST_TMPDIR}/System.keychain"
  : >"${keychain}"
  # shellcheck disable=SC2317
  security() { :; }
  run certificate::install-ca "${CERTIFICATE}" "${keychain}"
  [ "$status" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = "security add-trusted-cert -d -r trustRoot -k ${keychain} ${CERTIFICATE}" ]
  [[ "$output" == *'Import'* ]]
}

@test "CA installation converts DER certificates and rejects invalid input before elevating" {
  package::_platform() { printf 'ubuntu\n'; }
  prepare_certificate
  local der="${BATS_TEST_TMPDIR}/root.der"
  printf '\x30\x82' >"${der}"
  # shellcheck disable=SC2317
  openssl() { printf 'openssl %s\n' "$*" >>"${ROOT_LOG}"; [[ "$*" == *'-inform DER'* ]] && : >"${*: -1}"; }
  run certificate::install-ca "${der}"
  [ "$status" -eq 0 ]
  [[ "$(sed -n 1p "${ROOT_LOG}")" == "openssl x509 -inform DER -in ${der} -outform PEM -out "*'/root.crt' ]]

  : >"${ROOT_LOG}"
  # shellcheck disable=SC2317
  openssl() { return 1; }
  run certificate::install-ca "${der}"
  [ "$status" -eq 65 ]
  run certificate::install-ca "${BATS_TEST_TMPDIR}/missing.crt"
  [ "$status" -eq 66 ]
  run certificate::install-ca "${CERTIFICATE}" /etc/ssl/certs
  [ "$status" -eq 64 ]
  run certificate::install-ca "${CERTIFICATE}" /usr/share/ca-certificates/../../../etc
  [ "$status" -eq 64 ]
  run certificate::install-ca
  [ "$status" -eq 64 ]
  [ ! -s "${ROOT_LOG}" ]

  unset -f update-ca-certificates
  local saved_path="${PATH}"
  PATH="${BATS_TEST_TMPDIR}/empty"
  run certificate::install-ca "${CERTIFICATE}"
  PATH="${saved_path}"
  [ "$status" -eq 69 ]
}
