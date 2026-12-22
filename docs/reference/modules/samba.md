# samba

Samba client and file server installation.

## Overview

The Samba client is installed with Homebrew on macOS and from the system package on Ubuntu and Fedora; the file server is installed and started on Ubuntu and Fedora.

## Index

* [samba.client.install](#sambaclientinstall)
* [samba.server.install](#sambaserverinstall)

### samba.client.install

Install the Samba client, smbclient, to use SMB shares of other computers.

macOS installs the Homebrew formula samba, Ubuntu the smbclient package, and
Fedora the samba-client package. The file server is neither installed nor
started on Ubuntu and Fedora; the Homebrew formula carries Samba's server
programs, which are not started.

#### Example

```bash
samba.client.install
smbclient --list fileserver.local --user alice
```

#### Arguments

* **$1** (string): Optional version. Defaults to the newest one.

#### Exit codes

* **0**: The client is installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

### samba.server.install

Install the Samba file server on Ubuntu or Fedora, enable it at boot, and start it.

The samba package is installed, and its file server (smbd on Ubuntu, smb on
Fedora) is enabled at boot and started. Shares, Samba passwords, firewall
rules, and SELinux labels are left as they are. macOS shares files with its
own SMB server, so it is not supported there.

#### Example

```bash
samba.server.install
sudo smbpasswd -a "$USER"
```

#### Arguments

* **$1** (string): Optional version. Defaults to the newest one.

#### Exit codes

* **0**: The file server is installed, enabled at boot, and running.
* **64**: The argument count is wrong.
* **69**: The platform is not Ubuntu or Fedora, or the version is unavailable.
* other The status of the package manager or systemctl.

#### Output on stderr

* What to use instead on macOS.

