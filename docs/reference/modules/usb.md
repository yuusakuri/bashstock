# usb

USB devices, partitions, and file systems.

## Overview

Devices are listed with lsusb and lsblk.

## Index

* [usb.device.list](#usbdevicelist)
* [usb.partition.select](#usbpartitionselect)
* [usb.filesystem.repair](#usbfilesystemrepair)
* [usb.filesystem.format-fat32](#usbfilesystemformat-fat32)
* [usb.boot.write-iso](#usbbootwrite-iso)

### usb.device.list

Write the USB devices with lsusb.

#### Example

```bash
usb.device.list
```

_Function has no arguments._

#### Exit codes

* **0**: The devices were written.
* **64**: An argument was given.
* **69**: lsusb is unavailable.
* other The status of lsusb.

#### Output on stdout

* The output of lsusb.

### usb.partition.select

Select a USB partition, or a USB disk without partitions, and write its device path.

One candidate is selected automatically; several are offered for
interactive selection with their size, file system, and label.

#### Example

```bash
device="$(usb.partition.select)"
```

_Function has no arguments._

#### Exit codes

* **0**: The path was written.
* **1**: No USB block device is connected.
* **64**: An argument was given.
* other The status of lsblk or the prompt.

#### Output on stdout

* The device path, such as /dev/sdb1.

### usb.filesystem.repair

Select a USB file system, unmount it, and repair it through administrator execution.

FAT uses fsck.fat -a, exFAT fsck.exfat -a, and other types fsck -y.

#### Example

```bash
usb.filesystem.repair
```

_Function has no arguments._

#### Exit codes

* **0**: The file system was repaired or is clean.
* **1**: No USB block device is connected.
* **64**: An argument was given.
* **74**: The file system type could not be read.
* other The status of the unmount or of fsck.

### usb.filesystem.format-fat32

Select a USB partition, unmount it, and format it as FAT32 through administrator execution.

Everything on the selected partition is erased.

#### Example

```bash
usb.filesystem.format-fat32
```

_Function has no arguments._

#### Exit codes

* **0**: The partition was formatted.
* **1**: No USB block device is connected.
* **64**: An argument was given.
* other The status of the unmount or of mkfs.vfat.

### usb.boot.write-iso

Write a UEFI hybrid ISO, such as the official Ubuntu installer, to a USB disk on macOS.

This overwrites the selected disk's existing partition layout and data. The ISO
must be on another disk. If no disk is specified, exactly one external USB disk
must be connected. The command confirms the target on the terminal, writes the
image with administrator privileges, reads it back, and ejects the disk.
The selected USB disk must expose 512-byte logical sectors.

#### Example

```bash
usb.boot.write-iso ./ubuntu-24.04-live-server-amd64.iso --disk disk4
```

#### Options

* **--disk**

  diskN Select a whole device shown by diskutil list. /dev/diskN is also accepted.

* **--yes**

  Skip confirmation. Requires --disk.

* **--dry-run**

  Check the ISO and target without changing the disk.

#### Arguments

* **$1** (string): Path to the hybrid ISO file.

#### Exit codes

* **0**: The write was verified and the disk ejected, or the dry run passed.
* **1**: The user declined.
* **64**: The arguments are invalid.
* **65**: The image or target is unsuitable.
* **69**: macOS or a controlling terminal is unavailable.
* **74**: The image or disk could not be read, written, verified, or ejected.

#### Output on stdout

* The verified device, or the selected device for a dry run.

