# keka

Keka installation and default application settings.

## Overview

Keka is installed with Homebrew on macOS and can become the default application for archives that macOS and other applications do not use.

## Index

* [keka.install](#kekainstall)
* [keka.set-default-app](#kekaset-default-app)

### keka.install

Install the Keka file archiver with Homebrew on macOS.

The keka cask installs the application into /Applications, and Keka updates
itself afterward.

#### Example

```bash
keka.install
```

#### Arguments

* **$1** (string): Optional Keka version; only the current Homebrew version is accepted.

#### Exit codes

* **0**: Keka is installed.
* **64**: The argument count is wrong.
* **69**: The system is not macOS, or the version is not the current one.
* other The status of brew.

### keka.set-default-app

Set Keka as the default application for RAR, 7-Zip, LHA, and ZIPX archives on macOS.

Only rar, 7z, lzh, lha, and zipx are set: archive formats that no other
application opens. ZIP, tar, gzip, bzip2, and xz stay with Archive Utility,
because application documents and developer files use them too, and disk
images, Windows executables, and comic books keep their applications. The
types are set with mac.app.default.set. For a type that already has a
default application, such as 7z with Archive Utility, macOS asks in a dialog
whether to use Keka instead, and the change applies once it is accepted.

#### Example

```bash
keka.set-default-app
mac.app.default.get rar
```

_Function has no arguments._

#### Exit codes

* **0**: Keka opens the listed archives.
* **1**: Launch Services refused a type.
* **64**: An argument was given.
* **69**: The system is not macOS, or osascript is unavailable.
* other The status of osascript.

#### Output on stderr

* Each skipped extension, and what to choose in macOS's dialog.

