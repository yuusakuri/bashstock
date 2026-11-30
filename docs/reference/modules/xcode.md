# xcode

Xcode and the Xcode Command Line Tools.

## Overview

The Command Line Tools are upgraded with softwareupdate, and Xcode comes from the App Store.

## Index

* [xcode::command-line-tools::upgrade](#xcodecommand-line-toolsupgrade)
* [xcode::install](#xcodeinstall)

### xcode::command-line-tools::upgrade

Update Xcode Command Line Tools without removing the installed tools.

When softwareupdate offers no Command Line Tools update, nothing changes.

#### Example

```bash
xcode::command-line-tools::upgrade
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

### xcode::install

Open the App Store page of Xcode when Xcode is not installed.

Xcode comes only from the App Store, which needs the user's Apple Account,
so the download is left to the user. An installed Xcode is left unchanged.

#### Example

```bash
xcode::install
```

_Function has no arguments._

#### Exit codes

* **0**: Xcode is installed, or its App Store page opened.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of open.

#### Output on stderr

* What to do in the App Store.

