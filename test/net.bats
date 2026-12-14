#!/usr/bin/env bats

load test_helper
bats_require_minimum_version 1.5.0

# @description Simulate interrupted HTTPS responses and record the options passed to curl.
prepare_resumable_download() {
  DOWNLOAD_LOG="${BATS_TEST_TMPDIR}/curl.log"
  : >"${DOWNLOAD_LOG}"
  # shellcheck disable=SC2317
  sleep() { :; }
  # shellcheck disable=SC2317
  curl() {
    local headers='' payload='' validator='' resumed=0 attempt=''
    while [[ "$#" -gt 1 ]]; do
      case "$1" in
        --dump-header) headers="$2"; shift ;;
        --output) payload="$2"; shift ;;
        --continue-at) [[ "$2" == - ]] || return 2; resumed=1; shift ;;
        --header)
          [[ "$2" != 'If-Range: '* ]] || validator="${2#If-Range: }"
          shift
          ;;
      esac
      shift
    done
    [[ -n "${headers}" && -n "${payload}" ]] || return 2
    printf '%s\n' "${resumed} ${validator}" >>"${DOWNLOAD_LOG}"
    attempt="$(wc -l <"${DOWNLOAD_LOG}")"
    printf 'https://example.org/file'
    if [[ "${attempt}" -eq 1 ]]; then
      printf 'HTTP/1.1 302 Found\r\nETag: "redirect"\r\n\r\n' >"${headers}"
      printf 'HTTP/2 200\r\nETag: "original"\r\n\r\n' >>"${headers}"
      printf 'first ' >"${payload}"
      return 18
    fi
    case "${DOWNLOAD_CASE:-resume}:${resumed}" in
      resume:1)
        [[ "${validator}" == '"original"' ]] || return 2
        printf 'HTTP/2 206\r\nContent-Range: bytes 6-10/11\r\nETag: "original"\r\n\r\n' >"${headers}"
        printf 'piece' >>"${payload}"
        ;;
      replace:1)
        printf 'HTTP/2 200\r\nETag: "replacement"\r\n\r\n' >"${headers}"
        return 33
        ;;
      replace:0)
        printf 'HTTP/2 200\r\nETag: "replacement"\r\n\r\n' >"${headers}"
        printf 'new file' >"${payload}"
        ;;
      fail:1) return 56 ;;
      *) return 2 ;;
    esac
  }
}

@test "curl resumes an interrupted HTTPS response and saves the complete file" {
  prepare_resumable_download
  local destination="${BATS_TEST_TMPDIR}/file with spaces"
  run net.curl.download https://example.org/file "${destination}"
  [ "${status}" -eq 0 ]
  [ "$(<"${destination}")" = 'first piece' ]
  [ "$(<"${DOWNLOAD_LOG}")" = $'0 \n1 "original"' ]
  [ -z "$(find "${BATS_TEST_TMPDIR}" -maxdepth 1 -name '.bashstock-download.*')" ]
}

@test "curl restarts when the file changes and preserves an existing file if retries fail" {
  prepare_resumable_download
  local destination="${BATS_TEST_TMPDIR}/file"
  printf 'existing file' >"${destination}"
  DOWNLOAD_CASE=fail run net.curl.download https://example.org/file "${destination}"
  [ "${status}" -eq 74 ]
  [ "$(<"${destination}")" = 'existing file' ]
  [ "$(grep -c '^1 ' "${DOWNLOAD_LOG}")" -eq 3 ]

  : >"${DOWNLOAD_LOG}"
  DOWNLOAD_CASE=replace run net.curl.download https://example.org/file "${destination}"
  [ "${status}" -eq 0 ]
  [ "$(<"${destination}")" = 'new file' ]
  [ "$(<"${DOWNLOAD_LOG}")" = $'0 \n1 "original"\n0 ' ]
  [ -z "$(find "${BATS_TEST_TMPDIR}" -maxdepth 1 -name '.bashstock-download.*')" ]
}

@test "curl only uses a strong ETag or a sufficiently old HTTP date as a range validator" {
  local modified='Tue, 01 Dec 2026 16:41:37 GMT'
  run _net.curl.download-validator '' "${modified}" 'Tue, 01 Dec 2026 16:42:37 GMT'
  [ "${status}" -eq 0 ]
  [ "${output}" = "${modified}" ]
  run _net.curl.download-validator '' "${modified}" 'Tue, 01 Dec 2026 16:42:36 GMT'
  [ "${status}" -eq 0 ]
  [ -z "${output}" ]
  run _net.curl.download-validator 'W/"weak"' "${modified}" 'Mon, 14 Dec 2026 08:00:00 GMT'
  [ "${status}" -eq 0 ]
  [ -z "${output}" ]
  run _net.curl.download-validator '"strong"' "${modified}" 'Mon, 14 Dec 2026 08:00:00 GMT'
  [ "${status}" -eq 0 ]
  [ "${output}" = '"strong"' ]
}

@test "IPv4 validation accepts canonical addresses and rejects malformed values" {
  run _net.is-ipv4 0.0.0.0
  [ "${status}" -eq 0 ]
  run _net.is-ipv4 192.168.10.250
  [ "${status}" -eq 0 ]
  run _net.is-ipv4 255.255.255.255
  [ "${status}" -eq 0 ]

  run _net.is-ipv4 192.168.1
  [ "${status}" -eq 1 ]
  run _net.is-ipv4 256.1.1.1
  [ "${status}" -eq 1 ]
  run _net.is-ipv4 01.2.3.4
  [ "${status}" -eq 1 ]
  run _net.is-ipv4 '1.2.3.4; command'
  [ "${status}" -eq 1 ]
}

@test "static IPv4 rendering emits validated Netplan YAML" {
  run _net.render-static-ipv4 \
    enp0s3 192.168.1.20 24 192.168.1.1 1.1.1.1,8.8.8.8 networkd
  [ "${status}" -eq 0 ]
  [ "${output}" = "$(cat <<'EOF'
network:
  version: 2
  renderer: networkd
  ethernets:
    enp0s3:
      dhcp4: false
      dhcp6: false
      addresses: [192.168.1.20/24]
      routes:
        - to: default
          via: 192.168.1.1
      nameservers:
        addresses: [1.1.1.1, 8.8.8.8]
EOF
)" ]

  run _net.render-static-ipv4 eth0 192.168.1.20 33 192.168.1.1 1.1.1.1 ''
  [ "${status}" -eq 64 ]
  run _net.render-static-ipv4 'eth0: invalid' 192.168.1.20 24 192.168.1.1 1.1.1.1 ''
  [ "${status}" -eq 64 ]
  run _net.render-static-ipv4 eth0 192.168.1.20 24 192.168.1.1 '1.1.1.1, 8.8.8.8' ''
  [ "${status}" -eq 64 ]
  run _net.render-static-ipv4 eth0 192.168.1.20 24 192.168.1.1 1.1.1.1 invalid
  [ "${status}" -eq 64 ]
}

@test "static IPv4 setup uses explicit values without remote downloads" {
  _platform.identifier() {
    printf 'ubuntu\n'
  }
  shell.command.require() {
    return 0
  }
  netplan() {
    [ "$1" = 'generate' ]
  }
  _net.install-static-ipv4() {
    printf '%s\n' "$2" "$3"
    cat "$1"
  }
  _net.require-netplan-file() {
    return 0
  }

  run net.ip.set-static \
    --interface enp0s3 \
    --address 10.0.0.20 \
    --prefix-length 24 \
    --gateway 10.0.0.1 \
    --dns 9.9.9.9,149.112.112.112 \
    --host-name server-1 \
    --file /etc/netplan/50-cloud-init.yaml \
    --renderer NetworkManager

  [ "${status}" -eq 0 ]
  [[ "${output}" == /etc/netplan/50-cloud-init.yaml$'\n'server-1$'\n'* ]]
  [[ "${output}" == *'renderer: NetworkManager'* ]]
  [[ "${output}" == *'addresses: [10.0.0.20/24]'* ]]
  [[ "${output}" == *'addresses: [9.9.9.9, 149.112.112.112]'* ]]
}

@test "rendered static IPv4 YAML passes Netplan validation when available" {
  command -v netplan >/dev/null 2>&1 || skip 'Netplan is unavailable.'

  local temporary_root=''
  temporary_root="$(mktemp -d "${BATS_TEST_TMPDIR}/netplan.XXXXXX")"
  mkdir -p "${temporary_root}/etc/netplan"
  _net.render-static-ipv4 \
    enp0s3 192.0.2.20 24 192.0.2.1 1.1.1.1,8.8.8.8 '' \
    >"${temporary_root}/etc/netplan/50-bashstock.yaml"

  run netplan generate --root-dir "${temporary_root}"
  [ "${status}" -eq 0 ]
}

@test "static IPv4 setup asks for --file unless exactly one Netplan file exists" {
  local directory="${BATS_TEST_TMPDIR}/netplan"
  mkdir -p "${directory}"

  run --separate-stderr _net.only-netplan-file "${directory}"
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'No Netplan file'* ]]

  : >"${directory}/01-network-manager-all.yaml"
  run _net.only-netplan-file "${directory}"
  [ "${status}" -eq 0 ]
  [ "${output}" = "${directory}/01-network-manager-all.yaml" ]

  # NetworkManager on Ubuntu 23.10 and later adds its own file next to the installer's.
  : >"${directory}/90-NM-eecf78b5-6103-3db4-827f-39fcb745991c.yaml"
  run --separate-stderr _net.only-netplan-file "${directory}"
  [ "${status}" -eq 69 ]
  [ -z "${output}" ]
  [[ "${stderr}" == *'Several Netplan files'*'--file'* ]]
}

@test "static IPv4 setup rejects unsupported systems and invalid options" {
  _platform.identifier() {
    printf 'darwin\n'
  }
  run net.ip.set-static
  [ "${status}" -eq 69 ]

  run net.ip.set-static -Unknown value
  [ "${status}" -eq 64 ]
  run net.ip.set-static --address
  [ "${status}" -eq 64 ]
}

@test "static IPv4 installation restores the previous file when apply fails" {
  shell.command.run-as-root() { "$@"; }
  local destination="${BATS_TEST_TMPDIR}/50-bashstock.yaml"
  local candidate="${BATS_TEST_TMPDIR}/candidate.yaml"
  printf 'previous\n' >"${destination}"
  printf 'new\n' >"${candidate}"
  netplan() {
    printf '%s %s\n' "$1" "$(cat "${destination}")" >>"${BATS_TEST_TMPDIR}/netplan.log"
    [ "$1" = 'generate' ] || [ "$(cat "${destination}")" = 'previous' ]
  }
  hostnamectl() {
    return 1
  }

  run _net.install-static-ipv4 "${candidate}" "${destination}" server-1
  [ "${status}" -eq 75 ]
  [ "$(cat "${destination}")" = 'previous' ]
  [ "$(cat "${BATS_TEST_TMPDIR}/netplan.log")" = $'generate new\napply new\ngenerate previous\napply previous' ]
}

@test "static IPv4 setup obtains administrator access before writing any network files" {
  local destination="${BATS_TEST_TMPDIR}/50-bashstock.yaml" candidate="${BATS_TEST_TMPDIR}/candidate.yaml"
  printf 'previous\n' >"${destination}"
  printf 'new\n' >"${candidate}"
  shell.command.run-as-root() { return 77; }
  run _net.install-static-ipv4 "${candidate}" "${destination}" server-1
  [ "${status}" -eq 77 ]
  [ "$(<"${destination}")" = previous ]
  [ ! -e "${candidate}.previous" ]
}
