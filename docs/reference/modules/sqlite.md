# sqlite

sqlite installation.

## Overview

Install sqlite with Homebrew on macOS.

## Index

* [sqlite.install](#sqliteinstall)

### sqlite.install

Install SQLite with Homebrew on macOS.

#### Example

```bash
sqlite.install
```

#### Arguments

* **$1** (string): Optional package version. Defaults to the package manager's current version.

#### Exit codes

* **0**: SQLite is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

