# thunderbird

Thunderbird installation.

## Overview

Thunderbird is installed with Homebrew on macOS and from the system package on Ubuntu and Fedora.

## Index

* [thunderbird.install](#thunderbirdinstall)

### thunderbird.install

Install the Thunderbird email client.

macOS installs the Homebrew cask thunderbird, which updates itself. Ubuntu
and Fedora install the thunderbird package of the system; on Ubuntu 24.04
and later that package installs the Snap.

#### Example

```bash
thunderbird.install
```

#### Arguments

* **$1** (string): Optional version; on macOS only the current version. Defaults to the newest one.

#### Exit codes

* **0**: Thunderbird is installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

