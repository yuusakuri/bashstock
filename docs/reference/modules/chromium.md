# chromium

Chromium installation.

## Overview

Ubuntu installs Chromium from the stable Snap channel, Fedora uses its system package, and macOS uses Chromium's development snapshot.

## Index

* [chromium.install](#chromiuminstall)

### chromium.install

Install the Chromium web browser.

Ubuntu uses the stable Chromium snap and installs snapd if needed. Fedora
installs the chromium RPM with DNF. On macOS the Chromium project's latest
build is a development snapshot without automatic updates. An existing app
at the destination is kept if it contains the Chromium executable.

#### Example

```bash
chromium.install
```

#### Arguments

* **$1** (string): Optional macOS application directory. Defaults to /Applications.

#### Exit codes

* **0**: Chromium is installed.
* **64**: The arguments are invalid.
* **66**: The macOS application directory does not exist.
* **69**: The platform or a required command is unavailable.
* **74**: The snapshot could not be downloaded or installed.
* other The status of APT, Snap, or DNF.

