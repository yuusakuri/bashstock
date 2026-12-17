#!/usr/bin/env bash
# @file usb
# @brief USB devices, partitions, and file systems.
# @description Devices are listed with lsusb and lsblk.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Write the USB devices with lsusb.
#
# @noargs
# @stdout The output of lsusb.
# @exitcode 0 The devices were written.
# @exitcode 64 An argument was given.
# @exitcode 69 lsusb is unavailable.
# @exitcode other The status of lsusb.
# @example
#   usb.device.list
usb.device.list() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command lsusb; }

# @description Select a USB partition, or a USB disk without partitions, and write its device path.
#
# One candidate is selected automatically; several are offered for
# interactive selection with their size, file system, and label.
#
# @noargs
# @stdout The device path, such as /dev/sdb1.
# @exitcode 0 The path was written.
# @exitcode 1 No USB block device is connected.
# @exitcode 64 An argument was given.
# @exitcode other The status of lsblk or the prompt.
# @example
#   device="$(usb.partition.select)"
usb.partition.select() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local candidates='' line='' selected=''
  local choices=()
  candidates="$(_usb.candidates)" || return "$?"
  [[ -n "${candidates}" ]] || return 1
  if [[ "${candidates}" != *$'\n'* ]]; then
    printf '%s\n' "${candidates%%$'\t'*}"
    return 0
  fi
  while IFS= read -r line; do
    choices+=("${line//$'\t'/ }")
  done <<<"${candidates}"
  selected="$(shell.choose-one 'Select a USB device' "${choices[@]}")" || return "$?"
  printf '%s\n' "${selected%% *}"
}

# @description Unmount every mount point of a block device through administrator execution.
# @internal
_usb.unmount() {
  [[ "$#" -eq 1 && -b "$1" ]] || return 64
  shell.command.require findmnt || return "$?"
  local mount_point='' mount_points='' status=0
  # lsblk's MOUNTPOINT column holds only one location, and MOUNTPOINTS is
  # missing before util-linux 2.37, so findmnt lists every mount of the device.
  # Status 1 means no mount; any other failure stops before the file system is used.
  mount_points="$(findmnt -n -l -o TARGET --source "$1")" || status="$?"
  case "${status}" in
    0) ;;
    1) mount_points='' ;;
    *) return 74 ;;
  esac
  while IFS= read -r mount_point; do
    [[ -n "${mount_point}" ]] || continue
    shell.command.run-as-root umount -- "${mount_point}" || return 74
  done <<<"${mount_points}"
  # A second query confirms that nothing is left mounted.
  status=0
  findmnt -n -l -o TARGET --source "$1" >/dev/null || status="$?"
  [[ "${status}" -eq 1 ]] || return 74
}

# @description Write the USB block devices that can be selected: partitions, or disks without partitions.
#
# Each line holds the device path, the size, the file system type, and the label, separated by tabs.
# @internal
_usb.candidates() {
  [[ "$#" -eq 0 ]] || return 64
  [[ "$(system.operating-system)" == linux ]] || return 69
  shell.command.require lsblk || return "$?"
  local disk='' name='' type='' fstype='' size='' label='' found=0
  while IFS= read -r disk; do
    found=0
    while IFS=$'\t' read -r name type size fstype label; do
      [[ "${type}" == part ]] || continue
      found=1
      printf '%s\t%s\t%s\t%s\n' "${name}" "${size}" "${fstype}" "${label}"
    done < <(lsblk -lnpo NAME,TYPE,SIZE,FSTYPE,LABEL "${disk}" | awk 'BEGIN {OFS = "\t"} {print $1, $2, $3, $4, $5}')
    if [[ "${found}" -eq 0 ]]; then
      lsblk -dnpo NAME,SIZE,FSTYPE,LABEL "${disk}" | awk 'BEGIN {OFS = "\t"} {print $1, $2, $3, $4}'
    fi
  done < <(lsblk -dnpo NAME,TRAN | awk '$2 == "usb" {print $1}')
}

# @description Select a USB file system, unmount it, and repair it through administrator execution.
#
# FAT uses fsck.fat -a, exFAT fsck.exfat -a, and other types fsck -y.
#
# @noargs
# @exitcode 0 The file system was repaired or is clean.
# @exitcode 1 No USB block device is connected.
# @exitcode 64 An argument was given.
# @exitcode 74 The file system type could not be read.
# @exitcode other The status of the unmount or of fsck.
# @example
#   usb.filesystem.repair
usb.filesystem.repair() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local device='' type=''
  device="$(usb.partition.select)" || return "$?"
  type="$(lsblk -no FSTYPE "${device}" | head -n 1)" || return 74
  _usb.unmount "${device}" || return "$?"
  case "${type}" in
    vfat | fat | msdos) shell.command.run-as-root fsck.fat -a "${device}" ;;
    exfat) shell.command.run-as-root fsck.exfat -a "${device}" ;;
    *) shell.command.run-as-root fsck -y "${device}" ;;
  esac
}

# @description Select a USB partition, unmount it, and format it as FAT32 through administrator execution.
#
# Everything on the selected partition is erased.
#
# @noargs
# @exitcode 0 The partition was formatted.
# @exitcode 1 No USB block device is connected.
# @exitcode 64 An argument was given.
# @exitcode other The status of the unmount or of mkfs.vfat.
# @example
#   usb.filesystem.format-fat32
usb.filesystem.format-fat32() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local device=''
  device="$(usb.partition.select)" || return "$?"
  _usb.unmount "${device}" || return "$?"
  shell.command.run-as-root mkfs.vfat -F 32 "${device}"
}

# @description Write a UEFI hybrid ISO, such as the official Ubuntu installer, to a USB disk on macOS.
#
# This overwrites the selected disk's existing partition layout and data. The ISO
# must be on another disk. If no disk is specified, exactly one external USB disk
# must be connected. The command confirms the target on the terminal, writes the
# image with administrator privileges, reads it back, and ejects the disk.
# The selected USB disk must expose 512-byte logical sectors.
#
# @arg $1 string Path to the hybrid ISO file.
# @option --disk diskN Select a whole device shown by diskutil list. /dev/diskN is also accepted.
# @option --yes Skip confirmation. Requires --disk.
# @option --dry-run Check the ISO and target without changing the disk.
# @stdout The verified device, or the selected device for a dry run.
# @exitcode 0 The write was verified and the disk ejected, or the dry run passed.
# @exitcode 1 The user declined.
# @exitcode 64 The arguments are invalid.
# @exitcode 65 The image or target is unsuitable.
# @exitcode 69 macOS or a controlling terminal is unavailable.
# @exitcode 74 The image or disk could not be read, written, verified, or ejected.
# @example
#   usb.boot.write-iso ./ubuntu-24.04-live-server-amd64.iso --disk disk4
usb.boot.write-iso() {
  (
    local image='' disk='' mode='' candidates='' count='' index=0 candidate='' info='' original=''
    local size='' capacity='' block_size='' label='' source_device='' mount='' selected_disk='' registry_id=''
    local -a usb_disks=()
    if [[ "$#" -eq 0 || -z "$1" ]]; then _arg.invalid; return 64; fi
    image="$1"
    shift
    while [[ "$#" -gt 0 ]]; do
      case "$1" in
        --disk)
          if [[ "$#" -lt 2 || -z "$2" || -n "${disk}" ]]; then _arg.invalid; return 64; fi
          disk="${2#/dev/}"
          ( [[ "${disk}" =~ ^disk[0-9]+$ ]] ) || { _arg.invalid; return 64; }
          shift
          ;;
        --yes | --dry-run)
          [[ -z "${mode}" ]] || { _arg.invalid; return 64; }
          mode="$1"
          ;;
        *) _arg.invalid; return 64 ;;
      esac
      shift
    done
    [[ "${mode}" != --yes || -n "${disk}" ]] || { _arg.invalid; return 64; }
    if [[ "$(system.operating-system)" != darwin ]]; then
      _console.write-error 'This command requires macOS.'
      return 69
    fi
    image="$(/usr/bin/perl -MCwd=abs_path -e '
      defined(my $path = abs_path(shift)) && $path !~ /[[:cntrl:]]/ or exit 1;
      print "$path\n";
    ' -- "${image}")" ||
      { _console.write-error 'Could not resolve the ISO path.'; return 74; }
    if [[ ! -f "${image}" || ! -r "${image}" ]]; then
      _console.write-error 'The ISO must be a readable regular file with a single-line path.'
      return 65
    fi
    exec 3<"${image}" || return 74
    size="$(_usb.boot.image-size <&3)" ||
      { _console.write-error 'The file is not a complete UEFI hybrid ISO.'; return 65; }

    candidates="$(_usb.boot.diskutil list -plist external physical)" || return 74
    count="$(_usb.boot.plist WholeDisks array <<<"${candidates}")" || return 74
    for ((index = 0; index < count; index++)); do
      candidate="$(_usb.boot.plist "WholeDisks.${index}" string <<<"${candidates}")" || return 74
      [[ -z "${disk}" || "${candidate}" == "${disk}" ]] || continue
      info="$(_usb.boot.diskutil info -plist "${candidate}")" || return 74
      [[ "$(_usb.boot.plist BusProtocol string <<<"${info}")" == USB ]] || continue
      usb_disks+=("${candidate}")
      original="${info}"
    done
    if [[ "${#usb_disks[@]}" -ne 1 ]]; then
      _console.write-error 'Select one external USB whole disk with --disk diskN. Use diskutil list to find its identifier.'
      return 65
    fi
    selected_disk="${usb_disks[0]}"
    if ! _usb.boot.writable-disk "${selected_disk}" <<<"${original}"; then
      _console.write-error 'The selected disk is not a writable external USB whole disk.'
      return 65
    fi
    registry_id="$(_usb.boot.registry-id "${selected_disk}")" ||
      { _console.write-error 'Could not identify the selected USB disk in the system registry.'; return 74; }
    capacity="$(_usb.boot.plist TotalSize integer <<<"${original}")" || return 74
    block_size="$(_usb.boot.plist DeviceBlockSize integer <<<"${original}")" || return 74
    if ((size > capacity || block_size != 512)); then
      _console.write-error 'The ISO does not fit the capacity or sector size of the selected USB disk.'
      return 65
    fi

    source_device="$(/bin/df -P "${image}" | /usr/bin/awk 'NR == 2 { print $1 }')" || return 74
    [[ -n "${source_device}" ]] || return 74
    # APFS root and Data volumes are synthesized disks. Inspect their physical stores.
    for mount in / /System/Volumes/Data "${source_device}"; do
      case "${mount}" in
        /System/Volumes/Data) [[ -d "${mount}" ]] || continue ;;
        / | /dev/disk*) ;;
        *) continue ;;
      esac
      if ! _usb.boot.exclude-host-disk "${selected_disk}" "${mount}"; then
        _console.write-error 'The selected USB disk contains macOS or the ISO, or its storage could not be identified.'
        return 65
      fi
    done
    label="$(_usb.boot.plist MediaName string <<<"${original}")" || return 74
    if [[ "${mode}" == --dry-run ]]; then
      printf 'Ready to write %s bytes to /dev/%s (%s).\n' "${size}" "${selected_disk}" "${label}"
      return 0
    fi
    if [[ "${mode}" != --yes ]]; then
      if ! terminal.is-available; then
        _console.write-error 'Confirm the write from a terminal, or specify both --disk and --yes.'
        return 69
      fi
      if [[ "$(shell.confirm "Overwrite all data on /dev/${selected_disk} (${label}, ${capacity} bytes) with ${image}?" no </dev/tty)" != yes ]]; then
        return 1
      fi
    fi

    _usb.boot.authorize || return 74
    if [[ "$(_usb.boot.registry-id "${selected_disk}")" != "${registry_id}" ]]; then
      _console.write-error 'The selected USB disk changed. Run the command again to select it.'
      return 65
    fi
    _usb.boot.diskutil unmountDisk "/dev/${selected_disk}" >&2 ||
      { _console.write-error 'Could not unmount the USB disk.'; return 74; }
    if [[ "$(_usb.boot.registry-id "${selected_disk}")" != "${registry_id}" ]]; then
      _console.write-error 'The selected USB disk changed after unmounting.'
      return 65
    fi

    printf 'Writing %s to /dev/%s.\n' "${image}" "${selected_disk}" >&2
    _usb.boot.write-and-verify "/dev/r${selected_disk}" "${size}" <&3 || return "$?"
    _usb.boot.diskutil eject "/dev/${selected_disk}" >&2 ||
      { _console.write-error 'The write was verified, but the USB disk could not be ejected.'; return 74; }
    printf 'Boot media written and verified on /dev/%s.\n' "${selected_disk}"
  )
}

# @description List the named arguments of usb.boot.write-iso.
# @internal
_usb.boot.write-iso-args() {
  if [[ -z "${1-}" ]]; then printf '%s\n' --disk --dry-run --yes; fi
}

# @description Call the system disk utility.
# @internal
_usb.boot.diskutil() { /usr/sbin/diskutil "$@"; }

# @description Read a typed value from a macOS disk property list.
# @internal
_usb.boot.plist() {
  /usr/bin/plutil -extract "$1" raw -expect "$2" -o - - 2>/dev/null
}

# @description Accept only a writable, whole, external USB disk with the expected identifier.
# @internal
_usb.boot.writable-disk() {
  local info=''
  info="$(/bin/cat)" || return 1
  [[ "$(_usb.boot.plist DeviceIdentifier string <<<"${info}")" == "$1" &&
    "$(_usb.boot.plist WholeDisk bool <<<"${info}")" == true &&
    "$(_usb.boot.plist Internal bool <<<"${info}")" == false &&
    "$(_usb.boot.plist BusProtocol string <<<"${info}")" == USB &&
    "$(_usb.boot.plist WritableMedia bool <<<"${info}")" == true ]]
}

# @description Identify the attached disk instance independently of its reusable BSD name.
# @internal
_usb.boot.registry-id() {
  LC_ALL=C /usr/sbin/ioreg -r -c IOMedia -l -w0 |
    /usr/bin/awk -v device="$1" '
      /<class .* id 0x[[:xdigit:]]+,/ {
        match($0, / id 0x[[:xdigit:]]+,/)
        identifier = substr($0, RSTART + 4, RLENGTH - 5)
      }
      /"BSD Name" = "/ && $NF == "\"" device "\"" && identifier != "" {
        print identifier
        found = 1
      }
      END { if (!found) exit 1 }
    '
}

# @description Check whether the selected disk backs a startup or source volume.
# @internal
_usb.boot.exclude-host-disk() {
  local disk="$1" volume="$2" info='' count='' index=0 store='' parent=''
  info="$(_usb.boot.diskutil info -plist "${volume}")" || return 1
  if [[ "$(_usb.boot.plist FilesystemType string <<<"${info}")" == apfs ]]; then
    count="$(_usb.boot.plist APFSPhysicalStores array <<<"${info}")" || return 1
    ((count > 0)) || return 1
    for ((index = 0; index < count; index++)); do
      store="$(_usb.boot.plist "APFSPhysicalStores.${index}.APFSPhysicalStore" string <<<"${info}")" || return 1
      parent="${store%%s[0-9]*}"
      ( [[ "${parent}" =~ ^disk[0-9]+$ ]] ) && [[ "${parent}" != "${disk}" ]] || return 1
    done
  else
    # A legacy logical volume can obscure the underlying physical disk.
    [[ -z "$(_usb.boot.plist CoreStorageLogicalVolumeUUID string <<<"${info}")" ]] || return 1
    parent="$(_usb.boot.plist ParentWholeDisk string <<<"${info}")" || return 1
    ( [[ "${parent}" =~ ^disk[0-9]+$ ]] ) && [[ "${parent}" != "${disk}" ]] || return 1
  fi
}

# @description Verify the ISO9660 volume and the UEFI system partition and return the image size.
# @internal
_usb.boot.image-size() {
  LC_ALL=C /usr/bin/perl -e '
    use strict;
    use warnings;

    sub read_at {
      my ($offset, $length) = @_;
      defined(sysseek(STDIN, $offset, 0)) or exit 1;
      my $data = "";
      while (length($data) < $length) {
        my $read = sysread(STDIN, $data, $length - length($data), length($data));
        defined($read) && $read > 0 or exit 1;
      }
      return $data;
    }

    my $size = (stat(STDIN))[7];
    defined($size) && $size >= 34816 && $size % 512 == 0 or exit 1;
    my $pvd = read_at(32768, 2048);
    substr($pvd, 0, 7) eq "\x01CD001\x01" or exit 1;
    my $blocks = unpack("V", substr($pvd, 80, 4));
    my $block = unpack("v", substr($pvd, 128, 2));
    $block == 2048 && $blocks > 16 && $blocks * $block <= $size or exit 1;

    my $mbr = read_at(0, 512);
    substr($mbr, 510, 2) eq "\x55\xaa" or exit 1;
    my @efi;
    for my $offset (446, 462, 478, 494) {
      my ($type, $start, $length) = unpack("x4 C x3 V V", substr($mbr, $offset, 16));
      push @efi, [$start, $length] if $type == 0xef;
    }

    # Ubuntu uses a GPT ESP. Some other hybrid images mark it directly in the MBR.
    my $gpt = read_at(512, 512);
    if (substr($gpt, 0, 8) eq "EFI PART") {
      my ($table, $entries, $entry_size) = unpack("Q< V V", substr($gpt, 72, 16));
      $entries > 0 && $entries <= 4096 && $entry_size >= 128 && $entry_size <= 4096 or exit 1;
      $table >= 2 && $table < $size / 512 &&
        $entries * $entry_size <= $size - $table * 512 or exit 1;
      my $esp_guid = pack("H*", "28732ac11ff8d211ba4b00a0c93ec93b");
      for my $index (0 .. $entries - 1) {
        my $entry = read_at($table * 512 + $index * $entry_size, 48);
        next unless substr($entry, 0, 16) eq $esp_guid;
        my ($first, $last) = unpack("Q< Q<", substr($entry, 32, 16));
        push @efi, [$first, $last - $first + 1] if $last >= $first && $last < $size / 512;
      }
    }

    for my $part (@efi) {
      my ($start, $length) = @$part;
      next unless $start > 0 && $length > 0 && $start < $size / 512 && $length <= $size / 512 - $start;
      my $boot_sector = read_at($start * 512, 512);
      next unless substr($boot_sector, 510, 2) eq "\x55\xaa";
      defined(sysseek(STDIN, 0, 0)) or exit 1;
      print "$size\n";
      exit 0;
    }
    exit 1;
  '
}

# @description Obtain administrator privileges before unmounting a USB disk.
# @internal
_usb.boot.authorize() {
  [[ "${EUID}" -eq 0 ]] || /usr/bin/sudo -n /usr/bin/true 2>/dev/null || /usr/bin/sudo -v
}

# @description Run a disk I/O command with the administrator privileges already obtained.
# @internal
_usb.boot.io() {
  if [[ "${EUID}" -eq 0 ]]; then
    "$@"
  else
    /usr/bin/sudo -n -- "$@"
  fi
}

# @description Copy an image from standard input to a raw disk and compare the written bytes.
# @internal
_usb.boot.write-and-verify() {
  local raw_disk="$1" size="$2"
  if ! _usb.boot.io /bin/dd "of=${raw_disk}" bs=4m conv=notrunc status=progress; then
    _console.write-error 'Could not finish writing the USB disk.'
    return 74
  fi
  /bin/sync || return 74
  printf 'Verifying the USB disk against the ISO.\n' >&2
  if ! _usb.boot.compare "${raw_disk}" "${size}"; then
    _console.write-error 'The USB disk did not match the ISO or could not be read.'
    return 74
  fi
}

# @description Compare the ISO on standard input to exactly the written portion of a disk.
# @internal
_usb.boot.compare() {
  # shellcheck disable=SC2016 # Keep Perl variables in the Perl program.
  _usb.boot.io /usr/bin/perl -e '
    use strict;
    use warnings;

    sub read_block {
      my ($file, $length) = @_;
      my $block = "";
      while (length($block) < $length) {
        my $read = sysread($file, $block, $length - length($block), length($block));
        defined($read) && $read > 0 or exit 1;
      }
      return $block;
    }

    my ($path, $remaining) = @ARGV;
    open(my $disk, "<", $path) or exit 1;
    defined(sysseek(STDIN, 0, 0)) or exit 1;
    my $block_size = 4 * 1024 * 1024;
    while ($remaining > 0) {
      my $length = $remaining > $block_size ? $block_size : $remaining;
      read_block(\*STDIN, $length) eq read_block($disk, $length) or exit 1;
      $remaining -= $length;
    }
  ' -- "$1" "$2"
}
