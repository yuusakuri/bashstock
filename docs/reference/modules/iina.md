# iina

IINA installation.

## Overview

IINA is installed with Homebrew on macOS.

## Index

* [iina.set-default-app](#iinaset-default-app)

### iina.set-default-app

Set IINA as the default application for video file extensions on macOS.

The types are set with mac.default-app.set, so duti is not needed.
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

