# antigravity

antigravity installation.

## Overview

Install antigravity with Homebrew on macOS.

## Index

* [antigravity.install](#antigravityinstall)
* [antigravity.ide.install](#antigravityideinstall)

### antigravity.install

Install Antigravity with Homebrew on macOS.

#### Example

```bash
antigravity.install
```

#### Arguments

* **$1** (string): Optional package version. Only the current Homebrew cask release is available.

#### Exit codes

* **0**: Antigravity is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

### antigravity.ide.install

Install Antigravity IDE with Homebrew on macOS.

#### Example

```bash
antigravity.ide.install
```

#### Arguments

* **$1** (string): Optional package version. Only the current Homebrew cask release is available.

#### Exit codes

* **0**: Antigravity IDE is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

