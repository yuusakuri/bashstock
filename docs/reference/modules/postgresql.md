# postgresql

postgresql installation.

## Overview

Install postgresql with Homebrew on macOS.

## Index

* [postgresql.install](#postgresqlinstall)

### postgresql.install

Install PostgreSQL with Homebrew on macOS.

#### Example

```bash
postgresql.install
```

#### Arguments

* **$1** (string): Optional package version. Defaults to the package manager's current version.

#### Exit codes

* **0**: PostgreSQL is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

