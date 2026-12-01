# xcode

Xcode and the Xcode Command Line Tools.

## Overview

The Command Line Tools are installed and upgraded with softwareupdate, and Xcode comes from the App Store.

## Index

* [xcode.command-line-tools.install](#xcodecommand-line-toolsinstall)
* [xcode.command-line-tools.upgrade](#xcodecommand-line-toolsupgrade)
* [xcode.install](#xcodeinstall)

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

### xcode.install

Open the App Store page of Xcode when Xcode is not installed.

Xcode comes only from the App Store, which needs the user's Apple Account,
so the download is left to the user. An installed Xcode is left unchanged.

#### Example

```bash
xcode.install
```

_Function has no arguments._

#### Exit codes

* **0**: Xcode is installed, or its App Store page opened.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of open.

#### Output on stderr

* What to do in the App Store.

