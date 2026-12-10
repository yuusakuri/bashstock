# picview

PicView installation and default application settings.

## Overview

PicView is installed with Homebrew on macOS and can become the default application for the images that Preview opens.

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

Set PicView as the default application for the image types that Preview opens on macOS.

The types are the images that macOS opens in Preview by default and that
PicView reads: JPEG, PNG, GIF, BMP, TIFF, ICO, WebP, AVIF, HEIC and HEIF,
Photoshop PSD, HDR and OpenEXR, XBM, DDS, TGA, JPEG XL, JPEG 2000, PGM and
PPM, FlashPix, and camera raw formats. Types that belong to other
applications stay with them: PDF, SVG, which editors open, PSB and XCF,
which image editors open, and ERF, which is also a Wireshark capture. ICNS
and PBM stay with Preview, because PicView does not read them. The types are
set with mac.app.default.set. Preview opens these types by default, so
macOS asks in a dialog whether to use PicView instead, and each change
applies once it is accepted.

#### Example

```bash
picview.set-default-app
mac.app.default.get png
```

_Function has no arguments._

#### Exit codes

* **0**: PicView opens the listed image types.
* **1**: Launch Services refused a type.
* **64**: An argument was given.
* **69**: The system is not macOS, or osascript is unavailable.
* other The status of osascript.

#### Output on stderr

* Each skipped extension, and what to choose in macOS's dialog.

