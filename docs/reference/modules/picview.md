# picview

PicView installation and default application settings.

## Overview

PicView is installed with Homebrew on macOS and can become the default application for PNG and JPEG images.

## Index

* [picview.install](#picviewinstall)
* [picview.set-default-app](#picviewset-default-app)

### picview.install

Install PicView with Homebrew on macOS.

The picview cask installs the application into /Applications.

#### Example

```bash
picview.install
```

#### Arguments

* **$1** (string): Optional PicView version; only the current Homebrew version is accepted.

#### Exit codes

* **0**: PicView is installed.
* **64**: The argument count is wrong.
* **69**: The system is not macOS, or the version is not the current one.
* other The status of brew.

### picview.set-default-app

Set PicView as the default application for PNG and JPEG images on macOS.

Only png, jpg, and jpeg are set, because image viewers are all that open
them. GIF, HEIC, TIFF, SVG, WebP, and the other image types keep their
current applications. The types are set with mac.app.default.set. Preview
opens PNG and JPEG by default, so macOS asks in a dialog whether to use
PicView instead, and the change applies once it is accepted.

#### Example

```bash
picview.set-default-app
mac.app.default.get png
```

_Function has no arguments._

#### Exit codes

* **0**: PicView opens PNG and JPEG images.
* **1**: Launch Services refused a type.
* **64**: An argument was given.
* **69**: The system is not macOS, or osascript is unavailable.
* other The status of osascript.

#### Output on stderr

* Each skipped extension, and what to choose in macOS's dialog.

