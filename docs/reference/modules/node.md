# node

Node.js installation.

## Overview

Node.js is installed through a version manager.

## Index

* [node.versions](#nodeversions)
* [node.install-runtime](#nodeinstall-runtime)
* [node.pnpm.install](#nodepnpminstall)
* [node.install](#nodeinstall)
* [node.corepack.enable](#nodecorepackenable)
* [node.pnpm.set-store-directory](#nodepnpmset-store-directory)

### node.versions

Write complete stable Node.js versions from the selected source.

#### Example

```bash
node.versions official | tail -n 3
```

#### Arguments

* **$1** (string): Optional source: os for the system package manager (default) or official for nodejs.org.

#### Exit codes

* **0**: The versions were written.
* **64**: The source is not os or official.
* **69**: The platform is unsupported, or Python 3 is missing for the official source.
* **74**: The release index could not be downloaded or read.

#### Output on stdout

* Complete versions such as 22.11.0, one per line, oldest first.

### node.install-runtime

Install Node.js from the selected source.

The current shell can use the installed Node.js when this function returns.

#### Example

```bash
node.install-runtime 22.11.0 official
node --version
```

#### Arguments

* **$1** (string): Optional complete version from node.versions. Defaults to the newest stable version of the source.
* **$2** (string): Optional source: os (default) or official.

#### Exit codes

* **0**: Node.js is installed.
* **64**: The version or source is malformed.
* **69**: The version is unavailable from the source, or older than 16.14.
* **74**: The official archive could not be downloaded or unpacked.
* other The status of the package manager or installer.

#### Output on stderr

* A message when the version is unavailable or too old for Corepack.

### node.pnpm.install

Install pnpm with Homebrew on macOS.

#### Example

```bash
node.pnpm.install
```

#### Arguments

* **$1** (string): Optional package version. Defaults to the package manager's current version.

#### Exit codes

* **0**: pnpm is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

### node.install

Install Node.js, enable Corepack, and configure the pnpm store.

#### Example

```bash
node.install
```

#### Arguments

* **$1** (string): Optional Node.js version.
* **$2** (string): Optional package source (os or official).

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### node.corepack.enable

Enable Corepack and prepare pnpm for the installed Node.js.

#### Example

```bash
node.corepack.enable
```

#### Arguments

* **$1** (string): Optional Node.js source (os or official).

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### node.pnpm.set-store-directory

Set the pnpm store directory.

#### Example

```bash
node.pnpm.set-store-directory "${HOME}/.pnpm-store"
```

#### Arguments

* **$1** (string): Directory path.

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

