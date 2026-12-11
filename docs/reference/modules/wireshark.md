# wireshark

Wireshark installation.

## Overview

Wireshark is installed with Homebrew on macOS and from the system package on Ubuntu and Fedora, and the current user may capture packets.

## Index

* [wireshark.versions](#wiresharkversions)
* [wireshark.install](#wiresharkinstall)
* [wireshark.install-package](#wiresharkinstall-package)
* [wireshark.capture.allow-group](#wiresharkcaptureallow-group)
* [wireshark.capture.add-current-user](#wiresharkcaptureadd-current-user)

### wireshark.versions

Write Wireshark versions available to the current platform.

#### Example

```bash
wireshark.versions | tail -n 1
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.

#### Output on stdout

* Wireshark versions, one per line.

### wireshark.install

Install Wireshark and let the current user capture packets.

macOS installs the Homebrew cask wireshark-app, which updates itself and
links tshark and the other command-line tools. Its ChmodBPF package lets
administrators and the installing user capture packets. Ubuntu installs
the wireshark and tshark packages at one version, and Fedora the wireshark
package, which brings tshark. The current user is added to the wireshark
group, whose members may run dumpcap to capture. Ubuntu's package asks
whether that group may capture, and an unattended installation answers no,
so the answer is set to yes, also for an earlier installation. The group
applies from the next login.

#### Example

```bash
wireshark.install
tshark --version
```

#### Arguments

* **$1** (string): Optional version from wireshark.versions; on macOS only the current version. Defaults to the newest one.

#### Exit codes

* **0**: Wireshark is installed, and the current user may capture packets.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* **74**: The answer of Ubuntu's package could not be set.
* other The status of the package manager, dpkg-reconfigure, or the group change.

### wireshark.install-package

Install the Wireshark packages for the current platform.

#### Example

```bash
wireshark.install-package
```

#### Arguments

* **$1** (string): Optional Wireshark package version.

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### wireshark.capture.allow-group

Allow the wireshark group to capture packets on Ubuntu.

#### Example

```bash
wireshark.capture.allow-group
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### wireshark.capture.add-current-user

Add the current Linux user to the wireshark capture group.

#### Example

```bash
wireshark.capture.add-current-user
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

