# xcode

Xcode and the Xcode Command Line Tools.

## Overview

The Command Line Tools are installed and upgraded with softwareupdate, and Xcode comes from the App Store.

## Index

* [xcode.command-line-tools.install](#xcodecommand-line-toolsinstall)
* [xcode.command-line-tools.upgrade](#xcodecommand-line-toolsupgrade)
* [xcode.app-store.open](#xcodeapp-storeopen)
* [xcode.install](#xcodeinstall)
* [xcode.wait-for-install](#xcodewait-for-install)
* [xcode.select](#xcodeselect)
* [xcode.license.accept](#xcodelicenseaccept)
* [xcode.run-first-launch](#xcoderun-first-launch)

### xcode.command-line-tools.install

Install the Xcode Command Line Tools from Software Update when they are missing.

Apple offers the tools only for recent macOS releases (in December 2026,
macOS 26.2 and later among the macOS 26 releases). When Software Update
offers no tools for this macOS version, nothing is installed, the Software
Update pane of System Settings opens, and the function asks to update macOS
first.

#### Example

```bash
xcode.command-line-tools.install
git --version
```

_Function has no arguments._

#### Exit codes

* **0**: The tools are installed.
* **64**: An argument was given.
* **69**: The system is not macOS, xcode-select or softwareupdate is unavailable, or Software Update offers no tools for this macOS version.
* **74**: The marker file could not be created, softwareupdate could not list updates, or xcode-select finds no tools after the installation.
* other The status of softwareupdate.

#### Output on stderr

* A message asking to update macOS when Software Update offers no tools.

### xcode.command-line-tools.upgrade

Update Xcode Command Line Tools without removing the installed tools.

When softwareupdate offers no Command Line Tools update, nothing changes.

#### Example

```bash
xcode.command-line-tools.upgrade
clang --version
```

_Function has no arguments._

#### Exit codes

* **0**: The tools were updated, or no update is available.
* **64**: An argument was given.
* **69**: The system is not macOS, or softwareupdate or xcode-select is unavailable.
* **74**: softwareupdate could not list updates, or xcode-select finds no tools after the update.
* other The status of softwareupdate or pkgutil.

#### Output on stdout

* The package information of the updated tools.

#### Output on stderr

* A message when no update is available.

### xcode.app-store.open

Open the App Store page of Xcode when Xcode is not installed, without waiting.

#### Example

```bash
xcode.app-store.open
```

_Function has no arguments._

#### Exit codes

* **0**: The page opened or Xcode was already installed.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The exit status of open.

### xcode.install

Install Xcode from the App Store and make it ready for command-line builds.

Xcode comes only from the App Store, which needs the user's Apple Account,
so when Xcode is missing its App Store page opens, and the function waits
for Enter until the user has installed it; it fails when Xcode is still
missing or no terminal can wait. xcode-select then points to Xcode instead
of the Command Line Tools, so xcodebuild and simctl work; the license is
accepted and the components of the first launch are installed. Each step is
skipped when it is already done, so running it again changes nothing.

#### Example

```bash
xcode.install
```

_Function has no arguments._

#### Exit codes

* **0**: Xcode is installed and selected, its license is accepted, and its first launch is done.
* **64**: An argument was given.
* **69**: The system is not macOS, or Xcode is still missing.
* **77**: sudo authentication failed.
* other The status of open, xcode-select, xcodebuild, or reading the terminal.

#### Output on stderr

* What to do in the App Store while Xcode is missing.

### xcode.wait-for-install

Open the App Store if needed and wait for Xcode to be installed.

#### Example

```bash
xcode.wait-for-install
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### xcode.select

Select the installed Xcode for command-line builds.

#### Example

```bash
xcode.select
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### xcode.license.accept

Accept the license for the selected Xcode.

#### Example

```bash
xcode.license.accept
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### xcode.run-first-launch

Install the first-launch components for the selected Xcode.

#### Example

```bash
xcode.run-first-launch
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

