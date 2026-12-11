# keyboard

Japanese input methods: Mozc and Google Japanese Input.

## Overview

Mozc is installed from the platform package source on Linux; Google Japanese Input, which is based on Mozc, is installed with Homebrew on macOS. Both keep settings in a Mozc configuration file.

## Index

* [keyboard.mozc.config.open](#keyboardmozcconfigopen)
* [keyboard.mozc.server.versions](#keyboardmozcserverversions)
* [keyboard.mozc.server.install](#keyboardmozcserverinstall)
* [keyboard.mozc.ibus.versions](#keyboardmozcibusversions)
* [keyboard.mozc.ibus.install](#keyboardmozcibusinstall)
* [keyboard.mozc.ibus.upgrade](#keyboardmozcibusupgrade)
* [keyboard.mozc.tool.versions](#keyboardmozctoolversions)
* [keyboard.mozc.tool.install](#keyboardmozctoolinstall)
* [keyboard.mozc.config.set-half-width-space](#keyboardmozcconfigset-half-width-space)
* [keyboard.mozc.config.ime.set-henkan-on-muhenkan-off](#keyboardmozcconfigimeset-henkan-on-muhenkan-off)
* [keyboard.mozc.ibus.set-hiragana-as-default](#keyboardmozcibusset-hiragana-as-default)
* [keyboard.google-japanese-input.install](#keyboardgoogle-japanese-inputinstall)
* [keyboard.google-japanese-input.set-half-width-space](#keyboardgoogle-japanese-inputset-half-width-space)
* [keyboard.google-japanese-input.use-windows-keys](#keyboardgoogle-japanese-inputuse-windows-keys)
* [keyboard.google-japanese-input.enable](#keyboardgoogle-japanese-inputenable)
* [keyboard.karabiner-elements.install](#keyboardkarabiner-elementsinstall)

### keyboard.mozc.config.open

Open the Mozc settings dialog on a Linux desktop.

#### Example

```bash
keyboard.mozc.config.open
```

_Function has no arguments._

#### Exit codes

* **0**: The dialog was closed.
* **64**: An argument was given.
* **69**: mozc_tool is unavailable.
* other The status of mozc_tool.

### keyboard.mozc.server.versions

Write Mozc server versions provided for the running operating-system release.

#### Example

```bash
keyboard.mozc.server.versions
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.

#### Output on stdout

* Mozc server package versions, one per line.

### keyboard.mozc.server.install

Install the Mozc server, defaulting to the newest version for the running release.

#### Example

```bash
keyboard.mozc.server.install
```

#### Arguments

* **$1** (string): Optional version from keyboard.mozc.server.versions. Defaults to the newest one.

#### Exit codes

* **0**: The Mozc server is installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

### keyboard.mozc.ibus.versions

Write IBus Mozc versions provided for the running operating-system release.

#### Example

```bash
keyboard.mozc.ibus.versions
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.

#### Output on stdout

* IBus Mozc package versions, one per line.

### keyboard.mozc.ibus.install

Install IBus Mozc and the Mozc server of the same version.

#### Example

```bash
keyboard.mozc.ibus.install
```

#### Arguments

* **$1** (string): Optional version from keyboard.mozc.ibus.versions. Defaults to the newest one.

#### Exit codes

* **0**: IBus Mozc, and the server of the same version when provided, are installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

### keyboard.mozc.ibus.upgrade

Install IBus Mozc on Ubuntu, or upgrade it when the release offers a newer version.

The newest version from keyboard.mozc.ibus.versions is installed through
keyboard.mozc.ibus.install, with the Mozc server of the same version when the
release provides it. An installed version at least as new is kept, so a
newer version is never downgraded. Fedora is not supported yet.

#### Example

```bash
keyboard.mozc.ibus.upgrade
```

_Function has no arguments._

#### Exit codes

* **0**: IBus Mozc was installed or upgraded, or is already up to date.
* **64**: An argument was given.
* **69**: The system is not Ubuntu, or the release provides no IBus Mozc version.
* other The status of the package manager.

#### Output on stderr

* A message when the release provides no IBus Mozc version.

### keyboard.mozc.tool.versions

Write Mozc GUI tool versions provided for the running operating-system release.

#### Example

```bash
keyboard.mozc.tool.versions
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.

#### Output on stdout

* Mozc GUI tool package versions, one per line.

### keyboard.mozc.tool.install

Install the Mozc GUI tools.

#### Example

```bash
keyboard.mozc.tool.install
keyboard.mozc.config.open
```

#### Arguments

* **$1** (string): Optional version from keyboard.mozc.tool.versions. Defaults to the newest one.

#### Exit codes

* **0**: The Mozc GUI tools are installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

### keyboard.mozc.config.set-half-width-space

Make Space type a half-width space in Mozc, and Shift+Space a full-width one.

This is the space input setting of Mozc (space_character_form) set to
half-width, stored in config1.db in Mozc's settings directory
(~/.config/mozc, or ~/.mozc when it exists or Mozc is older than 2.26).
Mozc's key maps insert the
other width with Shift+Space. The other settings in the file stay as they
are; a missing file gets only this setting, and Mozc uses its defaults for
the rest. The Mozc server is stopped so that it reads the file when it
starts again.

#### Example

```bash
keyboard.mozc.config.set-half-width-space
```

_Function has no arguments._

#### Exit codes

* **0**: Space types a half-width space from the next Mozc start.
* **64**: An argument was given.
* **65**: The existing file is not a Mozc configuration.
* **69**: Python 3 is unavailable.
* **74**: The file could not be written.

### keyboard.mozc.config.ime.set-henkan-on-muhenkan-off

Make Convert turn Mozc on and Nonconvert turn it off.

Mozc's MS-IME key settings, which Linux uses by default, reconvert text on
Convert and switch between Hiragana and Katakana on Nonconvert. This
function stores those key settings as custom key settings in config1.db
in Mozc's settings directory (~/.config/mozc, or ~/.mozc when it exists or
Mozc is older than 2.26), with Convert (Henkan) turning Mozc on and
Nonconvert (Muhenkan) turning it off, in every input state. This matches
the setting that newer Mozc offers for these keys. Custom key settings
chosen earlier are replaced, and the other settings stay as they are. The
Mozc server is stopped so that it reads the file when it starts again.

GNOME shortcuts on the same keys, such as linux.gnome.input-source.set-henkan-mozc-muhenkan-us,
take the keys before Mozc does, so the keys reach Mozc only without them.

#### Example

```bash
keyboard.mozc.config.ime.set-henkan-on-muhenkan-off
```

_Function has no arguments._

#### Exit codes

* **0**: Convert turns Mozc on and Nonconvert turns it off from the next Mozc start.
* **64**: An argument was given.
* **65**: The existing file is not a Mozc configuration.
* **69**: Python 3 is unavailable.
* **74**: The file could not be written.

### keyboard.mozc.ibus.set-hiragana-as-default

Start Mozc in Hiragana mode and restart IBus.

active_on_launch is set to True in ibus_config.textproto in Mozc's settings
directory (~/.config/mozc, or ~/.mozc when it exists). A
missing file, or one without Mozc's engine list, first gets Mozc's defaults,
because IBus offers no Mozc engine without that list. The IBus cache is then
rewritten so that IBus reads the engine list again.

#### Example

```bash
keyboard.mozc.ibus.set-hiragana-as-default
```

_Function has no arguments._

#### Exit codes

* **0**: Mozc starts in Hiragana mode from now on.
* **64**: An argument was given.
* **69**: Python 3 or ibus-daemon is unavailable.
* **74**: The configuration file could not be created.
* other The status of the settings update or ibus-daemon.

### keyboard.google-japanese-input.install

Install Google Japanese Input with Homebrew on macOS.

The input method goes to /Library/Input Methods. macOS registers it at the
next login; keyboard.google-japanese-input.enable then adds it to the input sources.

#### Example

```bash
keyboard.google-japanese-input.install
```

#### Arguments

* **$1** (string): Optional Google Japanese Input version; only the current Homebrew version is accepted.

#### Exit codes

* **0**: Google Japanese Input is installed.
* **64**: The argument count is wrong.
* **69**: The system is not macOS, or the version is not the current one.
* other The status of brew.

### keyboard.google-japanese-input.set-half-width-space

Make Space type a half-width space in Google Japanese Input, and Shift+Space a full-width one.

This is the space input setting of Google Japanese Input set to half-width.
The other settings stay as they are, and the converter restarts to read it.

#### Example

```bash
keyboard.google-japanese-input.set-half-width-space
```

_Function has no arguments._

#### Exit codes

* **0**: Space types a half-width space.
* **64**: An argument was given.
* **65**: The existing configuration file is not a Mozc configuration.
* **69**: The system is not macOS, or Python 3 is unavailable.
* **74**: The configuration file could not be written.

### keyboard.google-japanese-input.use-windows-keys

Use the key settings of Windows Japanese input (MS-IME) in Google Japanese Input.

On macOS, Google Japanese Input starts with the key settings of the macOS
Japanese input, where F10 shows the text in half-width letters only. With
the MS-IME key settings, F10 converts the text to half-width letters and,
pressed again, cycles through upper case, lower case, and a capital first
letter. The other settings stay as they are, and the converter restarts to
read them.

#### Example

```bash
keyboard.google-japanese-input.use-windows-keys
```

_Function has no arguments._

#### Exit codes

* **0**: The MS-IME key settings are used.
* **64**: An argument was given.
* **65**: The existing configuration file is not a Mozc configuration.
* **69**: The system is not macOS, or Python 3 is unavailable.
* **74**: The configuration file could not be written.

### keyboard.google-japanese-input.enable

Enable Google Japanese Input as an input source.

macOS keeps the enabled third-party input methods under
AppleEnabledThirdPartyInputSources in com.apple.inputsources. The function
adds Google Japanese Input and its Hiragana mode there, keeping the other
entries, and restarts the input menu. macOS registers a newly installed input
method only at the next login, so right after the installation it appears
from the next login; the function says so every time.

#### Example

```bash
keyboard.google-japanese-input.enable
```

_Function has no arguments._

#### Exit codes

* **0**: Google Japanese Input is in the enabled input sources.
* **64**: An argument was given.
* **69**: The system is not macOS, Google Japanese Input is not installed, or Python 3 is unavailable.
* **74**: The setting could not be read or written.

#### Output on stderr

* That Google Japanese Input appears after logging in again when it is still missing.

### keyboard.karabiner-elements.install

Install Karabiner-Elements with Homebrew on macOS.

#### Example

```bash
keyboard.karabiner-elements.install
```

#### Arguments

* **$1** (string): Optional package version. Only the current Homebrew cask release is available.

#### Exit codes

* **0**: Karabiner-Elements is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

