# samba

Samba installation.

## Overview

Samba is installed with Homebrew on macOS and from the system packages on Ubuntu and Fedora, where its file server is started.

## Index

* [samba.versions](#sambaversions)
* [samba.install](#sambainstall)

### samba.versions

Write Samba versions available to the current platform.

#### Example

```bash
samba.versions | tail -n 1
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.

#### Output on stdout

* Samba versions, one per line.

### samba.install

Install Samba's file server and client, and on Linux start the file server.

macOS installs the Homebrew formula samba for smbclient and the other client
tools; macOS shares files with its own SMB server, so the formula's server is
not started. Ubuntu installs samba and smbclient, and Fedora installs samba
and samba-client, both at the same version; the file server (smbd on
Ubuntu, smb on Fedora) is then enabled at boot and started. Shares, Samba
passwords, firewall rules, and SELinux labels are left as they are.

#### Example

```bash
samba.install
smbclient --list localhost --no-pass
```

#### Arguments

* **$1** (string): Optional version from samba.versions. Defaults to the newest one.

#### Exit codes

* **0**: Samba is installed, and on Linux the file server is enabled and running.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager or systemctl.

