# brave

Brave browser installation.

## Overview

Brave is installed from its official package source.

## Index

* [brave.install](#braveinstall)

### brave.install

Install Brave from its official repository or Homebrew.

On Ubuntu, a version is accepted only when the installed C library can run it,
and an omitted version selects the newest such build.

#### Example

```bash
brave.install
```

#### Arguments

* **$1** (string): Optional version; on macOS only the current version. Defaults to the newest runnable one.

#### Exit codes

* **0**: Brave is installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable or cannot run here.
* **74**: The repository or its key could not be downloaded.
* other The status of the package manager.

