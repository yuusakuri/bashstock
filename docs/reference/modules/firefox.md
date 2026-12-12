# firefox

firefox installation.

## Overview

Install firefox with Homebrew on macOS.

## Index

* [firefox.install](#firefoxinstall)

### firefox.install

Install Firefox with Homebrew on macOS.

#### Example

```bash
firefox.install
```

#### Arguments

* **$1** (string): Optional package version. Only the current Homebrew cask release is available.

#### Exit codes

* **0**: Firefox is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

