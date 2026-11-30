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
  certificate::_installed-files() { printf 'Organization-Root-CA.crt\n'; }
  run certificate::install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'update-ca-certificates --fresh' ]
  [ "$(grep -c '^update-ca-certificates' "${ROOT_LOG}")" -eq 1 ]
  certificate::_installed-files() { :; }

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

  # update-ca-trust reads every certificate of one anchor file and rebuilds everything.
  : >"${ROOT_LOG}"
  printf -- '-----BEGIN CERTIFICATE-----\nMIIBroot\n-----END CERTIFICATE-----\n-----BEGIN CERTIFICATE-----\nMIIBintermediate\n-----END CERTIFICATE-----\n' >"${CERTIFICATE}"
  run certificate::install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(grep -c '^install -m 0644 ' "${ROOT_LOG}")" -eq 1 ]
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
  openssl() {
    printf 'openssl %s\n' "$*" >>"${ROOT_LOG}"
    [[ "$*" == *'-inform DER'* ]] && printf -- '-----BEGIN CERTIFICATE-----\nMIIBder\n-----END CERTIFICATE-----\n' >"${*: -1}"
  }
  run certificate::install-ca "${der}"
  [ "$status" -eq 0 ]
  [[ "$(sed -n 1p "${ROOT_LOG}")" == "openssl x509 -inform DER -in ${der} -outform PEM -out "*'/bundle.pem' ]]
  grep -Eq '^install -m 0644 .+/root\.crt /usr/share/ca-certificates/organization/root\.crt$' "${ROOT_LOG}"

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

@test "CA installation installs only the certificates of a PEM file, never its private key" {
  package::_platform() { printf 'ubuntu\n'; }
  prepare_certificate
  # Keep what install copies into the trust directory, which everyone can read.
  # shellcheck disable=SC2317
  command::run-as-root() {
    printf '%s\n' "$*" >>"${ROOT_LOG}"
    if [[ "$1" == install && "$2" == -m ]]; then cp -- "$4" "${BATS_TEST_TMPDIR}/installed-${5##*/}"; fi
  }
  local combined="${BATS_TEST_TMPDIR}/combined.pem"
  printf '%s\r\n' 'Bag Attributes' '-----BEGIN PRIVATE KEY-----' 'MIIEsecret' '-----END PRIVATE KEY-----' \
    '-----BEGIN CERTIFICATE-----' 'MIIBroot' '-----END CERTIFICATE-----' \
    '-----BEGIN RSA PRIVATE KEY-----' 'MIIEsecret2' '-----END RSA PRIVATE KEY-----' \
    '-----BEGIN CERTIFICATE-----' 'MIIBintermediate' '-----END CERTIFICATE-----' \
    '-----BEGIN CERTIFICATE-----' 'MIIBunterminated' >"${combined}"
  chmod 0600 "${combined}"

  run certificate::install-ca "${combined}"
  [ "$status" -eq 0 ]
  grep -Fq 'install -m 0644 ' "${ROOT_LOG}"
  # Each complete certificate, with LF line ends, in its own file, and nothing else.
  [ "$(<"${BATS_TEST_TMPDIR}/installed-combined-1.crt")" = $'# BashStock bundle combined, certificate 1\n-----BEGIN CERTIFICATE-----\nMIIBroot\n-----END CERTIFICATE-----' ]
  [ "$(<"${BATS_TEST_TMPDIR}/installed-combined-2.crt")" = $'# BashStock bundle combined, certificate 2\n-----BEGIN CERTIFICATE-----\nMIIBintermediate\n-----END CERTIFICATE-----' ]
  [ "$(find "${BATS_TEST_TMPDIR}" -name 'installed-*' | wc -l | tr -d ' ')" -eq 2 ]
  ! cat "${BATS_TEST_TMPDIR}"/installed-* | grep -q 'PRIVATE\|secret\|Bag\|unterminated' || false
  ! cat "${BATS_TEST_TMPDIR}"/installed-* | grep -q $'\r' || false

  # A PEM file without a complete certificate changes nothing.
  : >"${ROOT_LOG}"
  printf '%s\n' '-----BEGIN PRIVATE KEY-----' 'MIIEsecret' '-----END PRIVATE KEY-----' \
    '-----BEGIN CERTIFICATE-----' 'MIIBunterminated' >"${combined}"
  run --separate-stderr certificate::install-ca "${combined}"
  [ "$status" -eq 65 ]
  [[ "$stderr" == *'The PEM file has no complete certificate: '* ]]
  [ ! -s "${ROOT_LOG}" ]
}

@test "CA installation on Ubuntu splits a bundle into one file per certificate and removes leftovers" {
  package::_platform() { printf 'ubuntu\n'; }
  prepare_certificate
  printf -- '-----BEGIN CERTIFICATE-----\nMIIBroot\n-----END CERTIFICATE-----\n-----BEGIN CERTIFICATE-----\nMIIBintermediate\n-----END CERTIFICATE-----\n' >"${CERTIFICATE}"
  certificate::_installed-files() { :; }
  # shellcheck disable=SC2317
  command::run-as-root() {
    printf '%s\n' "$*" >>"${ROOT_LOG}"
    if [[ "$1" == install && "$2" == -m ]]; then cp -- "$4" "${BATS_TEST_TMPDIR}/member-${5##*-}"; fi
  }
  run certificate::install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  local dir=/usr/share/ca-certificates/organization
  [ "$(grep '^install -m 0644 ' "${ROOT_LOG}" | sed 's/^.* //')" = "${dir}/Organization-Root-CA-1.crt
${dir}/Organization-Root-CA-2.crt" ]
  # Each member starts with the marker that tells it apart from a certificate installed on its own.
  [ "$(<"${BATS_TEST_TMPDIR}/member-2.crt")" = $'# BashStock bundle Organization-Root-CA, certificate 2\n-----BEGIN CERTIFICATE-----\nMIIBintermediate\n-----END CERTIFICATE-----' ]
  [ "$(<"${CONF}")" = $'mozilla/Example.crt\norganization/Organization-Root-CA-1.crt\norganization/Organization-Root-CA-2.crt' ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = update-ca-certificates ]

  # An earlier installation left NAME.crt and a third certificate; both go, and
  # --fresh rebuilds the links of the files that keep their names.
  : >"${ROOT_LOG}"
  printf 'organization/Organization-Root-CA.crt\norganization/Organization-Root-CA-3.crt\n' >>"${CONF}"
  certificate::_installed-files() {
    printf '%s\n' Organization-Root-CA.crt Organization-Root-CA-1.crt Organization-Root-CA-2.crt Organization-Root-CA-3.crt
  }
  run certificate::install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(grep '^rm ' "${ROOT_LOG}")" = "rm -f -- ${dir}/Organization-Root-CA.crt
rm -f -- ${dir}/Organization-Root-CA-3.crt" ]
  [ "$(<"${CONF}")" = $'mozilla/Example.crt\norganization/Organization-Root-CA-1.crt\norganization/Organization-Root-CA-2.crt\n!organization/Organization-Root-CA.crt\n!organization/Organization-Root-CA-3.crt' ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'update-ca-certificates --fresh' ]
}

@test "installed certificate files are NAME.crt and the marked members of the NAME bundle" {
  local dir="${BATS_TEST_TMPDIR}/trust" file=''
  mkdir -p "${dir}"
  certificate::_bundle-marker org 1 >"${dir}/org-1.crt"
  certificate::_bundle-marker org 12 >"${dir}/org-12.crt"
  # A certificate installed on its own from org-3.pem, and members of other bundles, are not members.
  printf -- '-----BEGIN CERTIFICATE-----\n' >"${dir}/org-3.crt"
  certificate::_bundle-marker org-4 1 >"${dir}/org-4-1.crt"
  certificate::_bundle-marker org 1 >"${dir}/org-5.crt"
  for file in org.crt org-0.crt org-old.crt org-2.pem organization.crt other-1.crt; do
    certificate::_bundle-marker org 1 >"${dir}/${file}"
  done
  run certificate::_installed-files "${dir}" org
  [ "$status" -eq 0 ]
  [ "$(LC_ALL=C sort <<<"${output}")" = $'org-1.crt\norg-12.crt\norg.crt' ]
  [ "$(certificate::_bundle-marker org 2)" = '# BashStock bundle org, certificate 2' ]
  run certificate::_installed-files "${dir}" missing
  [ "$status" -eq 0 ]
  [ -z "${output}" ]
}
