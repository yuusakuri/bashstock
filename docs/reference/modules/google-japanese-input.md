# google-japanese-input

Google Japanese Input installation and settings on macOS.

## Overview

Google Japanese Input is installed with Homebrew (the google-japanese-ime cask). It is based on Mozc and keeps its settings in a Mozc configuration file.

## Index

* [google-japanese-input.install](#google-japanese-inputinstall)
* [google-japanese-input.set-half-width-space](#google-japanese-inputset-half-width-space)
* [google-japanese-input.use-windows-keys](#google-japanese-inputuse-windows-keys)
* [google-japanese-input.enable](#google-japanese-inputenable)

### google-japanese-input.install

Install Google Japanese Input with Homebrew on macOS.

The input method goes to /Library/Input Methods. macOS registers it at the
next login; google-japanese-input.enable then adds it to the input sources.

#### Example

```bash
google-japanese-input.install
```

#### Arguments

* **$1** (string): Optional Google Japanese Input version; only the current Homebrew version is accepted.

#### Exit codes

* **0**: Google Japanese Input is installed.
* **64**: The argument count is wrong.
* **69**: The system is not macOS, or the version is not the current one.
* other The status of brew.

### google-japanese-input.set-half-width-space

Make Space type a half-width space in Google Japanese Input, and Shift+Space a full-width one.

This is the space input setting of Google Japanese Input set to half-width.
The other settings stay as they are, and the converter restarts to read it.

#### Example

```bash
google-japanese-input.set-half-width-space
```

_Function has no arguments._

#### Exit codes

* **0**: Space types a half-width space.
* **64**: An argument was given.
* **65**: The existing configuration file is not a Mozc configuration.
* **69**: The system is not macOS, or Python 3 is unavailable.
* **74**: The configuration file could not be written.

### google-japanese-input.use-windows-keys

Use the key settings of Windows Japanese input (MS-IME) in Google Japanese Input.

On macOS, Google Japanese Input starts with the key settings of the macOS
Japanese input, where F10 shows the text in half-width letters only. With
the MS-IME key settings, F10 converts the text to half-width letters and,
pressed again, cycles through upper case, lower case, and a capital first
letter. The other settings stay as they are, and the converter restarts to
read them.

#### Example

```bash
google-japanese-input.use-windows-keys
```

_Function has no arguments._

#### Exit codes

* **0**: The MS-IME key settings are used.
* **64**: An argument was given.
* **65**: The existing configuration file is not a Mozc configuration.
* **69**: The system is not macOS, or Python 3 is unavailable.
* **74**: The configuration file could not be written.

### google-japanese-input.enable

Enable Google Japanese Input as an input source.

macOS keeps the enabled third-party input methods under
AppleEnabledThirdPartyInputSources in com.apple.inputsources. The function
adds Google Japanese Input and its Hiragana mode there, keeping the other
entries, and restarts the input menu. macOS registers a newly installed input
method only at the next login, so right after the installation it appears
from the next login; the function says so every time.

#### Example

```bash
google-japanese-input.enable
```

_Function has no arguments._

#### Exit codes

* **0**: Google Japanese Input is in the enabled input sources.
* **64**: An argument was given.
* **69**: The system is not macOS, Google Japanese Input is not installed, or Python 3 is unavailable.
* **74**: The setting could not be read or written.

#### Output on stderr

* That Google Japanese Input appears after logging in again when it is still missing.

