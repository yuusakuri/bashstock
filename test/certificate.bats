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
  shell.command.run-as-root() { printf '%s\n' "$*" >>"${ROOT_LOG}"; }
  # shellcheck disable=SC2317
  file.replace-or-append-text-as-root() {
    [[ "$1" == /etc/ca-certificates.conf ]] || return 64
    shift
    file.replace-or-append-text "${CONF}" "$@"
  }
  # shellcheck disable=SC2317
  update-ca-certificates() { :; }
  # shellcheck disable=SC2317
  update-ca-trust() { :; }
}

@test "CA installation on Ubuntu copies the certificate, selects it once, and shows the browser steps" {
  _package.platform() { printf 'ubuntu\n'; }
  prepare_certificate
  run security.certificate.install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [[ "$(<"${ROOT_LOG}")" == *'install -m 0644 '*'/Organization-Root-CA.crt /usr/share/ca-certificates/organization/Organization-Root-CA.crt'$'\n''update-ca-certificates' ]]
  [ "$(<"${CONF}")" = $'mozilla/Example.crt\norganization/Organization-Root-CA.crt' ]
  [[ "$output" == *'chrome://settings/security'* ]]
  [[ "$output" == *'about:preferences#privacy'* ]]
  [[ "$output" == *"     ${CERTIFICATE}"* ]]

  # A second run and a deselected entry leave one selected entry.
  printf 'mozilla/Example.crt\n!organization/Organization-Root-CA.crt\n' >"${CONF}"
  run security.certificate.install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  run security.certificate.install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(<"${CONF}")" = $'mozilla/Example.crt\norganization/Organization-Root-CA.crt' ]

  # Replacing an installed certificate rebuilds every hash link, because the
  # file name stays the same and update-ca-certificates would see no change.
  : >"${ROOT_LOG}"
  _security.certificate.is-installed() { [ "$1" = /usr/share/ca-certificates/organization/Organization-Root-CA.crt ]; }
  run security.certificate.install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'update-ca-certificates --fresh' ]
  [ "$(grep -c '^update-ca-certificates' "${ROOT_LOG}")" -eq 1 ]
  _security.certificate.is-installed() { return 1; }

  # /usr/local/share/ca-certificates is read without a configuration entry.
  : >"${ROOT_LOG}"
  printf 'mozilla/Example.crt\n' >"${CONF}"
  run security.certificate.install-ca "${CERTIFICATE}" /usr/local/share/ca-certificates/
  [ "$status" -eq 0 ]
  [[ "$(<"${ROOT_LOG}")" == *' /usr/local/share/ca-certificates/Organization-Root-CA.crt'$'\n''update-ca-certificates' ]]
  [ "$(<"${CONF}")" = 'mozilla/Example.crt' ]
}

@test "CA installation on Fedora uses the anchors directory and update-ca-trust" {
  _package.platform() { printf 'fedora\n'; }
  prepare_certificate
  run security.certificate.install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [[ "$(<"${ROOT_LOG}")" == *' /etc/pki/ca-trust/source/anchors/Organization-Root-CA.crt'$'\n''update-ca-trust extract' ]]
  [ "$(<"${CONF}")" = 'mozilla/Example.crt' ]

  # update-ca-trust reads every certificate of one anchor file and rebuilds everything.
  : >"${ROOT_LOG}"
  printf -- '-----BEGIN CERTIFICATE-----\nMIIBroot\n-----END CERTIFICATE-----\n-----BEGIN CERTIFICATE-----\nMIIBintermediate\n-----END CERTIFICATE-----\n' >"${CERTIFICATE}"
  run security.certificate.install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(grep -c '^install -m 0644 ' "${ROOT_LOG}")" -eq 1 ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'update-ca-trust extract' ]
}

@test "CA installation on macOS trusts the certificate in the System keychain" {
  _package.platform() { printf 'darwin\n'; }
  prepare_certificate
  local keychain="${BATS_TEST_TMPDIR}/System.keychain"
  : >"${keychain}"
  # shellcheck disable=SC2317
  security() { :; }
  run security.certificate.install-ca "${CERTIFICATE}" "${keychain}"
  [ "$status" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = "security add-trusted-cert -d -r trustRoot -k ${keychain} ${CERTIFICATE}" ]
  [[ "$output" == *'Import'* ]]
}

@test "CA installation converts DER certificates and rejects invalid input before elevating" {
  _package.platform() { printf 'ubuntu\n'; }
  prepare_certificate
  local der="${BATS_TEST_TMPDIR}/root.der"
  printf '\x30\x82' >"${der}"
  # shellcheck disable=SC2317
  openssl() {
    printf 'openssl %s\n' "$*" >>"${ROOT_LOG}"
    [[ "$*" == *'-inform DER'* ]] && printf -- '-----BEGIN CERTIFICATE-----\nMIIBder\n-----END CERTIFICATE-----\n' >"${*: -1}"
  }
  run security.certificate.install-ca "${der}"
  [ "$status" -eq 0 ]
  [[ "$(sed -n 1p "${ROOT_LOG}")" == "openssl x509 -inform DER -in ${der} -outform PEM -out "*'/bundle.pem' ]]
  grep -Eq '^install -m 0644 .+/root\.crt /usr/share/ca-certificates/organization/root\.crt$' "${ROOT_LOG}"

  : >"${ROOT_LOG}"
  # shellcheck disable=SC2317
  openssl() { return 1; }
  run security.certificate.install-ca "${der}"
  [ "$status" -eq 65 ]
  run security.certificate.install-ca "${BATS_TEST_TMPDIR}/missing.crt"
  [ "$status" -eq 66 ]
  run security.certificate.install-ca "${CERTIFICATE}" /etc/ssl/certs
  [ "$status" -eq 64 ]
  run security.certificate.install-ca "${CERTIFICATE}" /usr/share/ca-certificates/../../../etc
  [ "$status" -eq 64 ]
  run security.certificate.install-ca
  [ "$status" -eq 64 ]
  [ ! -s "${ROOT_LOG}" ]

  unset -f update-ca-certificates
  local saved_path="${PATH}"
  PATH="${BATS_TEST_TMPDIR}/empty"
  run security.certificate.install-ca "${CERTIFICATE}"
  PATH="${saved_path}"
  [ "$status" -eq 69 ]
}

@test "CA installation installs only the certificates of a PEM file, never its private key" {
  _package.platform() { printf 'ubuntu\n'; }
  prepare_certificate
  # Keep what install copies into the trust directory, which everyone can read.
  # shellcheck disable=SC2317
  shell.command.run-as-root() {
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

  run security.certificate.install-ca "${combined}"
  [ "$status" -eq 0 ]
  grep -Fq 'install -m 0644 ' "${ROOT_LOG}"
  # Each complete certificate, with LF line ends, in its own file, and nothing else.
  [ "$(<"${BATS_TEST_TMPDIR}/installed-combined-1.crt")" = $'-----BEGIN CERTIFICATE-----\nMIIBroot\n-----END CERTIFICATE-----' ]
  [ "$(<"${BATS_TEST_TMPDIR}/installed-combined-2.crt")" = $'-----BEGIN CERTIFICATE-----\nMIIBintermediate\n-----END CERTIFICATE-----' ]
  [ "$(find "${BATS_TEST_TMPDIR}" -name 'installed-*' | wc -l | tr -d ' ')" -eq 2 ]
  ! cat "${BATS_TEST_TMPDIR}"/installed-* | grep -q 'PRIVATE\|secret\|Bag\|unterminated' || false
  ! cat "${BATS_TEST_TMPDIR}"/installed-* | grep -q $'\r' || false

  # A PEM file without a complete certificate changes nothing.
  : >"${ROOT_LOG}"
  printf '%s\n' '-----BEGIN PRIVATE KEY-----' 'MIIEsecret' '-----END PRIVATE KEY-----' \
    '-----BEGIN CERTIFICATE-----' 'MIIBunterminated' >"${combined}"
  run --separate-stderr security.certificate.install-ca "${combined}"
  [ "$status" -eq 65 ]
  [[ "$stderr" == *'The PEM file has no complete certificate: '* ]]
  [ ! -s "${ROOT_LOG}" ]
}

@test "CA installation on Ubuntu splits a bundle into one file per certificate and removes nothing" {
  _package.platform() { printf 'ubuntu\n'; }
  prepare_certificate
  printf -- '-----BEGIN CERTIFICATE-----\nMIIBroot\n-----END CERTIFICATE-----\n-----BEGIN CERTIFICATE-----\nMIIBintermediate\n-----END CERTIFICATE-----\n' >"${CERTIFICATE}"
  _security.certificate.is-installed() { return 1; }
  # shellcheck disable=SC2317
  shell.command.run-as-root() {
    printf '%s\n' "$*" >>"${ROOT_LOG}"
    if [[ "$1" == install && "$2" == -m ]]; then cp -- "$4" "${BATS_TEST_TMPDIR}/member-${5##*-}"; fi
  }
  run security.certificate.install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  local dir=/usr/share/ca-certificates/organization
  [ "$(grep '^install -m 0644 ' "${ROOT_LOG}" | sed 's/^.* //')" = "${dir}/Organization-Root-CA-1.crt
${dir}/Organization-Root-CA-2.crt" ]
  # Each file holds one certificate exactly as it was in the bundle.
  [ "$(<"${BATS_TEST_TMPDIR}/member-2.crt")" = $'-----BEGIN CERTIFICATE-----\nMIIBintermediate\n-----END CERTIFICATE-----' ]
  [ "$(<"${CONF}")" = $'mozilla/Example.crt\norganization/Organization-Root-CA-1.crt\norganization/Organization-Root-CA-2.crt' ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = update-ca-certificates ]

  # Overwriting the members rebuilds the hash links, and a different certificate
  # under the same name, such as one installed from NAME-1.pem, is reported.
  : >"${ROOT_LOG}"
  _security.certificate.is-installed() { [[ "$1" == "${dir}/Organization-Root-CA-1.crt" ]]; }
  run --separate-stderr security.certificate.install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'update-ca-certificates --fresh' ]
  [[ "$stderr" == *"Replacing ${dir}/Organization-Root-CA-1.crt, which holds a different certificate."* ]]
  [[ "$stderr" != *'Organization-Root-CA-2.crt'* ]]

  # A single certificate of the same name is written next to the members, which stay.
  : >"${ROOT_LOG}"
  printf -- '-----BEGIN CERTIFICATE-----\nMIIBroot\n-----END CERTIFICATE-----\n' >"${CERTIFICATE}"
  _security.certificate.is-installed() { return 1; }
  run security.certificate.install-ca "${CERTIFICATE}"
  [ "$status" -eq 0 ]
  [ "$(grep '^install -m 0644 ' "${ROOT_LOG}" | sed 's/^.* //')" = "${dir}/Organization-Root-CA.crt" ]
  ! grep -q '^rm ' "${ROOT_LOG}" || false
  [ "$(<"${CONF}")" = $'mozilla/Example.crt\norganization/Organization-Root-CA-1.crt\norganization/Organization-Root-CA-2.crt\norganization/Organization-Root-CA.crt' ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = update-ca-certificates ]
}

@test "a PEM file is split into NAME.crt or numbered files, one certificate each" {
  local dir="${BATS_TEST_TMPDIR}/split" pem="${BATS_TEST_TMPDIR}/in.pem"
  mkdir -p "${dir}"
  printf -- '-----BEGIN CERTIFICATE-----\nMIIBone\n-----END CERTIFICATE-----\n' >"${pem}"
  run _security.certificate.split-pem "${pem}" "${dir}" org
  [ "$status" -eq 0 ]
  [ "$output" = org.crt ]
  [ "$(<"${dir}/org.crt")" = $'-----BEGIN CERTIFICATE-----\nMIIBone\n-----END CERTIFICATE-----' ]

  printf -- '-----BEGIN CERTIFICATE-----\nMIIB%s\n-----END CERTIFICATE-----\n' a b c >"${pem}"
  run _security.certificate.split-pem "${pem}" "${dir}" org
  [ "$status" -eq 0 ]
  [ "$output" = $'org-1.crt\norg-2.crt\norg-3.crt' ]
  [ "$(<"${dir}/org-3.crt")" = $'-----BEGIN CERTIFICATE-----\nMIIBc\n-----END CERTIFICATE-----' ]

  : >"${pem}"
  run _security.certificate.split-pem "${pem}" "${dir}" org
  [ "$status" -eq 65 ]
}

# @description Isolate the user configuration and simulate macOS TLS trust decisions.
prepare_curl_keychains() {
  export HOME="${BATS_TEST_TMPDIR}/home with spaces"
  export TMPDIR="${BATS_TEST_TMPDIR}"
  unset CURL_HOME XDG_CONFIG_HOME
  mkdir "${HOME}"
  # shellcheck disable=SC2317
  system.operating-system() { printf 'darwin\n'; }
  # shellcheck disable=SC2317
  openssl() {
    if grep -q 'server certificate' "$3"; then
      printf '                CA:FALSE\n'
    elif grep -q 'code signing CA' "$3"; then
      printf '                CA:TRUE\nSSL server CA : No\n'
    else
      printf '                CA:TRUE, pathlen:0\nSSL server CA : Yes\n'
    fi
  }
  # shellcheck disable=SC2317
  security() {
    case "$1" in
      find-certificate)
        [ "$2 $3" = '-a -p' ] || return 1
        case "$4" in
          /System/Library/Keychains/SystemRootCertificates.keychain)
            printf -- '-----BEGIN CERTIFICATE-----\npublic CA\n-----END CERTIFICATE-----\n'
            ;;
          /Library/Keychains/System.keychain)
            printf -- '-----BEGIN CERTIFICATE-----\n%s\n-----END CERTIFICATE-----\n' \
              'organization CA' 'untrusted CA' 'intermediate CA' 'server certificate' 'code signing CA'
            ;;
          *) return 1 ;;
        esac
        ;;
      verify-cert)
        [ "$4 $5 $6 $7 $8" = '-p basic -l -L -P' ] || return 1
        grep -q 'untrusted CA' "$3" && return 1
        cat "$3" || return 1
        if grep -q 'intermediate CA' "$3"; then
          printf -- '-----BEGIN CERTIFICATE-----\norganization CA\n-----END CERTIFICATE-----\n'
        fi
        ;;
      *) return 1 ;;
    esac
  }
}

@test "curl uses the exported System and System Roots trust anchors without adding duplicate settings" {
  prepare_curl_keychains
  local expected="cacert = \"${HOME}/corp-ca.pem\""
  run security.certificate.configure-curl
  [ "$status" -eq 0 ]
  [ "$(<"${HOME}/.curlrc")" = "${expected}" ]
  [ "$(grep -v '^-----' "${HOME}/corp-ca.pem")" = $'public CA\norganization CA' ]

  export CURL_HOME="${HOME}/curl" XDG_CONFIG_HOME="${HOME}/config"
  mkdir "${CURL_HOME}" "${XDG_CONFIG_HOME}"
  printf 'silent\n  --cacert old.pem\ncacert: older.pem\n# curl settings' >"${XDG_CONFIG_HOME}/curlrc"
  run security.certificate.configure-curl
  [ "$status" -eq 0 ]
  run security.certificate.configure-curl
  [ "$status" -eq 0 ]
  [ "$(<"${XDG_CONFIG_HOME}/curlrc")" = $'silent\n# curl settings\n'"${expected}" ]
  [ ! -e "${CURL_HOME}/.curlrc" ]
  printf 'show-error\n' >"${CURL_HOME}/.curlrc"
  run security.certificate.configure-curl
  [ "$status" -eq 0 ]
  [ "$(<"${CURL_HOME}/.curlrc")" = $'show-error\n'"${expected}" ]
}

@test "curl CA configuration keeps the existing bundle and settings on keychain failures" {
  prepare_curl_keychains
  printf 'existing bundle\n' >"${HOME}/corp-ca.pem"
  printf 'silent\n' >"${HOME}/.curlrc"
  run security.certificate.configure-curl extra
  [ "$status" -eq 64 ]
  system.operating-system() { printf 'linux\n'; }
  run security.certificate.configure-curl
  [ "$status" -eq 69 ]
  system.operating-system() { printf 'darwin\n'; }
  security() { return 1; }
  run security.certificate.configure-curl
  [ "$status" -eq 66 ]
  security() {
    if [[ "$1" == find-certificate ]]; then
      printf -- '-----BEGIN CERTIFICATE-----\nvalid PEM\n-----END CERTIFICATE-----\n'
    else
      return 1
    fi
  }
  run security.certificate.configure-curl
  [ "$status" -eq 65 ]
  [ "$(<"${HOME}/corp-ca.pem")" = 'existing bundle' ]
  [ "$(<"${HOME}/.curlrc")" = 'silent' ]
  [ -z "$(find "${BATS_TEST_TMPDIR}" -name 'bashstock-curl-ca.*' -o -name '*.bashstock.*')" ]
}
