#!/usr/bin/env bash

# Write to an image file attached as a virtual disk. The public command rejects
# such disks. Only this test calls the writer directly with the attached device.
set -euo pipefail

# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require os=darwin command=hdiutil command=diskutil command=perl
integration.load-library
iso="$1"
backing="$2"
device=''

# @description Eject the virtual device created by this test.
cleanup() {
  if [[ -n "${device}" ]]; then
    /usr/sbin/diskutil eject "${device}" >/dev/null || :
  fi
}
trap cleanup EXIT

exec 3<"${iso}"
size="$(_usb.boot.image-size <&3)"
[[ ! -e "${backing}" ]]
_usb.boot.authorize
/usr/bin/perl -MFcntl=O_WRONLY,O_CREAT,O_EXCL -e '
  sysopen(my $file, $ARGV[0], O_WRONLY | O_CREAT | O_EXCL, 0600) or die $!;
  truncate($file, $ARGV[1]) or die $!;
' "${backing}" "$((size + 4194304))"
attached="$(/usr/bin/hdiutil attach -nomount -plist -imagekey diskimage-class=CRawDiskImage "${backing}")"
device="$(_usb.boot.plist system-entities.0.dev-entry string <<<"${attached}")"
( [[ "${device}" =~ ^/dev/disk[0-9]+$ ]] )
metadata="$(/usr/sbin/diskutil info -plist "${device}")"
[[ "$(_usb.boot.plist BusProtocol string <<<"${metadata}")" == 'Disk Image' ]]
[[ "$(_usb.boot.plist VirtualOrPhysical string <<<"${metadata}")" == Virtual ]]
[[ "$(_usb.boot.registry-id "${device#/dev/}")" == 0x* ]]

status=0
usb.boot.write-iso "${iso}" --disk "${device}" --dry-run || status="$?"
[[ "${status}" == 65 ]]
_usb.boot.write-and-verify "/dev/r${device#/dev/}" "${size}" <&3
/usr/sbin/diskutil eject "${device}"
device=''
_usb.boot.compare "${backing}" "${size}" <"${iso}"
