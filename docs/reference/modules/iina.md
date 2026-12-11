# iina

IINA installation.

## Overview

IINA is installed with Homebrew on macOS.

## Index

* [iina.set-default-app](#iinaset-default-app)
* [iina.install](#iinainstall)

### iina.set-default-app

Set IINA as the default application for video file extensions on macOS.

The types are set with mac.app.default.set, so duti is not needed.
Extensions that this macOS does not declare are reported and skipped. The
.ts extension is left to VS Code, because TypeScript uses it too.

#### Example

```bash
iina.set-default-app
```

_Function has no arguments._

#### Exit codes

* **0**: IINA opens the listed video types.
* **1**: Launch Services refused a type.
* **64**: An argument was given.
* **69**: The system is not macOS, or osascript is unavailable.
* other The status of osascript.

#### Output on stderr

* Each skipped extension.

### iina.install

Install IINA with Homebrew on macOS.

#### Example

```bash
iina.install
```

#### Arguments

* **$1** (string): Optional package version. Only the current Homebrew cask release is available.

#### Exit codes

* **0**: IINA is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

