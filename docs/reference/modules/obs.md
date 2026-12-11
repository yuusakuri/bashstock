# obs

obs installation.

## Overview

Install obs with Homebrew on macOS.

## Index

* [obs.install](#obsinstall)

### obs.install

Install OBS Studio with Homebrew on macOS.

#### Example

```bash
obs.install
```

#### Arguments

* **$1** (string): Optional package version. Only the current Homebrew cask release is available.

#### Exit codes

* **0**: OBS Studio is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

