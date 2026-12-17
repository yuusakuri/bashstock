#!/usr/bin/env bats

load test_helper

# @description Build a small ISO fixture with an MBR EFI partition.
make_iso_fixture() {
  /usr/bin/perl -e '
    my $data = "\0" x (96 * 512);
    substr($data, 450, 12) = pack("C x3 V V", 0xef, 72, 24);
    substr($data, 510, 2) = "\x55\xaa";
    substr($data, 32768, 7) = "\x01CD001\x01";
    substr($data, 32768 + 80, 4) = pack("V", 24);
    substr($data, 32768 + 128, 2) = pack("v", 2048);
    substr($data, 72 * 512 + 510, 2) = "\x55\xaa";
    print $data;
  ' >"$1"
}

# @description Model the USB disk plist and record destructive operations.
mock_usb_disk() {
  _usb.boot.authorize() { :; }
  _usb.boot.registry-id() {
    if [[ "${SWAP_DISK:-0}" == 1 && -s "${LOG}" ]]; then
      printf '0x100001246\n'
    else
      printf '0x100001245\n'
    fi
  }
  _usb.boot.diskutil() {
    case "$1:$2" in
      list:-plist)
        if [[ "${SECOND_USB:-0}" == 1 ]]; then
          printf '%s\n' '{"WholeDisks":["disk987","disk988"]}'
        else
          printf '%s\n' '{"WholeDisks":["disk987"]}'
        fi
        ;;
      info:-plist)
        case "$3" in
          disk987 | disk988)
            printf '{"DeviceIdentifier":"%s","BusProtocol":"%s","WholeDisk":true,"Internal":false,"WritableMedia":true,"TotalSize":%s,"DeviceBlockSize":512,"MediaName":"%s"}\n' \
              "$3" "${BUS:-USB}" "${CAPACITY:-16777216}" "${LABEL:-Test USB}"
            ;;
          /)
            printf '{"FilesystemType":"apfs","APFSPhysicalStores":[{"APFSPhysicalStore":"%s"}]}\n' "${STARTUP_STORE:-disk0s2}"
            ;;
          *) printf '{"ParentWholeDisk":"%s"}\n' "${SOURCE_STORE:-disk0}" ;;
        esac
        ;;
      unmountDisk:* | eject:*) printf '%s %s\n' "$1" "$2" >>"${LOG}" ;;
      *) return 99 ;;
    esac
  }
  _usb.boot.write-and-verify() {
    local copied=''
    copied="$(/usr/bin/wc -c | /usr/bin/tr -d ' ')"
    [[ "${copied}" == "$2" ]] || return 99
    printf 'write %s\n' "$1" >>"${LOG}"
    return "${WRITE_EXIT:-0}"
  }
}

@test "USB boot ISO validation rejects a truncated or non-hybrid image" {
  [[ "$(uname -s)" == Darwin ]] || skip 'requires macOS'
  make_iso_fixture "${BATS_TEST_TMPDIR}/test iso"
  run _usb.boot.image-size <"${BATS_TEST_TMPDIR}/test iso"
  [ "$status" -eq 0 ]
  [ "$output" = 49152 ]
  /bin/dd if="${BATS_TEST_TMPDIR}/test iso" of="${BATS_TEST_TMPDIR}/truncated" bs=512 count=88 2>/dev/null
  run _usb.boot.image-size <"${BATS_TEST_TMPDIR}/truncated"
  [ "$status" -ne 0 ]
  printf 'not an ISO' >"${BATS_TEST_TMPDIR}/invalid"
  run _usb.boot.image-size <"${BATS_TEST_TMPDIR}/invalid"
  [ "$status" -ne 0 ]
}

@test "USB boot write rejects unsafe choices before unmounting or writing" {
  [[ "$(uname -s)" == Darwin ]] || skip 'requires macOS'
  local iso="${BATS_TEST_TMPDIR}/test.iso"
  LOG="${BATS_TEST_TMPDIR}/operations"
  make_iso_fixture "${iso}"
  mock_usb_disk

  run usb.boot.write-iso "${iso}" --yes
  [ "$status" -eq 64 ]
  run usb.boot.write-iso "${iso}" --disk disk987s1
  [ "$status" -eq 64 ]
  SECOND_USB=1 run usb.boot.write-iso "${iso}" --dry-run
  [ "$status" -eq 65 ]
  BUS=Thunderbolt run usb.boot.write-iso "${iso}" --disk disk987 --yes
  [ "$status" -eq 65 ]
  CAPACITY=32768 run usb.boot.write-iso "${iso}" --disk disk987 --yes
  [ "$status" -eq 65 ]
  STARTUP_STORE=disk987s2 run usb.boot.write-iso "${iso}" --disk disk987 --yes
  [ "$status" -eq 65 ]
  SOURCE_STORE=disk987 run usb.boot.write-iso "${iso}" --disk disk987 --yes
  [ "$status" -eq 65 ]
  [ ! -e "${LOG}" ]
}

@test "USB boot write validates the selection, copies the full ISO, and ejects after verification" {
  [[ "$(uname -s)" == Darwin ]] || skip 'requires macOS'
  local iso="${BATS_TEST_TMPDIR}/test.iso"
  LOG="${BATS_TEST_TMPDIR}/operations"
  make_iso_fixture "${iso}"
  mock_usb_disk

  run usb.boot.write-iso "${iso}" --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *'/dev/disk987'* ]]
  [ ! -e "${LOG}" ]
  SWAP_DISK=1 run usb.boot.write-iso "${iso}" --disk disk987 --yes
  [ "$status" -eq 65 ]
  [ "$(<"${LOG}")" = 'unmountDisk /dev/disk987' ]
  : >"${LOG}"
  WRITE_EXIT=74 run usb.boot.write-iso "${iso}" --disk disk987 --yes
  [ "$status" -eq 74 ]
  [ "$(<"${LOG}")" = $'unmountDisk /dev/disk987\nwrite /dev/rdisk987' ]
  : >"${LOG}"
  SECOND_USB=1 run usb.boot.write-iso "${iso}" --disk /dev/disk988 --yes
  [ "$status" -eq 0 ]
  [ "$(<"${LOG}")" = $'unmountDisk /dev/disk988\nwrite /dev/rdisk988\neject /dev/disk988' ]
}

@test "USB boot writing uses the native macOS device and verifies all bytes in a virtual disk" {
  [[ "$(uname -s)" == Darwin ]] || skip 'requires macOS'
  local iso="${BATS_TEST_TMPDIR}/test.iso"
  make_iso_fixture "${iso}"
  run /bin/bash "${PROJECT_ROOT}/test/integration/macos-usb-boot.sh" "${iso}" "${BATS_TEST_TMPDIR}/usb.img"
  [ "$status" -eq 0 ]
  [ -s "${BATS_TEST_TMPDIR}/usb.img" ]
}

@test "USB boot comparison detects a changed byte or an incomplete write" {
  [[ "$(uname -s)" == Darwin ]] || skip 'requires macOS'
  local iso="${BATS_TEST_TMPDIR}/test.iso" image="${BATS_TEST_TMPDIR}/output.img"
  _usb.boot.io() { "$@"; }
  make_iso_fixture "${iso}"
  /bin/cp "${iso}" "${image}"
  printf 'extra disk space' >>"${image}"
  run _usb.boot.compare "${image}" 49152 <"${iso}"
  [ "$status" -eq 0 ]
  printf '\001' | /bin/dd "of=${image}" bs=1 seek=49151 conv=notrunc 2>/dev/null
  run _usb.boot.compare "${image}" 49152 <"${iso}"
  [ "$status" -ne 0 ]
  /bin/dd "if=${iso}" "of=${image}" bs=512 count=95 2>/dev/null
  run _usb.boot.compare "${image}" 49152 <"${iso}"
  [ "$status" -ne 0 ]
}
