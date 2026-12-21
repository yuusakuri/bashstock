# microsoft-edge

Microsoft Edge installation.

## Overview

Edge is installed from Microsoft's package source.

## Index

* [microsoft-edge.install](#microsoft-edgeinstall)

### microsoft-edge.install

Install Microsoft Edge from vendor metadata, the vendor repository, or Homebrew.

On Linux, a version is accepted only when Microsoft publishes it for the
running CPU, and on Ubuntu only when the installed C library can run it.
Microsoft builds Edge for Linux on amd64 only, so arm64 returns 69.

#### Example

```bash
microsoft-edge.install
```

#### Arguments

* **$1** (string): Optional version; on macOS only the current version. Defaults to the newest runnable one.

#### Exit codes

* **0**: Microsoft Edge is installed.
* **64**: The argument count is wrong.
* **69**: The platform or CPU is unsupported, or the version is unavailable.
* **74**: The package or repository could not be downloaded.
* other The status of the package manager.

