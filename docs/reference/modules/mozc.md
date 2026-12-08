# mozc

Mozc input method installation and settings.

## Overview

Mozc is installed from the platform package source.

## Index

* [mozc.config.open](#mozcconfigopen)
* [mozc.server.versions](#mozcserverversions)
* [mozc.server.install](#mozcserverinstall)
* [mozc.ibus.versions](#mozcibusversions)
* [mozc.ibus.install](#mozcibusinstall)
* [mozc.ibus.upgrade](#mozcibusupgrade)
* [mozc.tool.versions](#mozctoolversions)
* [mozc.tool.install](#mozctoolinstall)
* [mozc.config.set-half-width-space](#mozcconfigset-half-width-space)
* [mozc.config.set-ime-keys](#mozcconfigset-ime-keys)
* [mozc.ibus.set-hiragana-as-default](#mozcibusset-hiragana-as-default)

### mozc.config.open

Open the Mozc settings dialog on a Linux desktop.

#### Example

```bash
mozc.config.open
```

_Function has no arguments._

#### Exit codes

* **0**: The dialog was closed.
* **64**: An argument was given.
* **69**: mozc_tool is unavailable.
* other The status of mozc_tool.

### mozc.server.versions

Write Mozc server versions provided for the running operating-system release.

#### Example

```bash
mozc.server.versions
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.

#### Output on stdout

* Mozc server package versions, one per line.

### mozc.server.install

Install the Mozc server, defaulting to the newest version for the running release.

#### Example

```bash
mozc.server.install
```

#### Arguments

* **$1** (string): Optional version from mozc.server.versions. Defaults to the newest one.

#### Exit codes

* **0**: The Mozc server is installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

### mozc.ibus.versions

Write IBus Mozc versions provided for the running operating-system release.

#### Example

```bash
mozc.ibus.versions
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.

#### Output on stdout

* IBus Mozc package versions, one per line.

### mozc.ibus.install

Install IBus Mozc and the Mozc server of the same version.

#### Example

```bash
mozc.ibus.install
```

#### Arguments

* **$1** (string): Optional version from mozc.ibus.versions. Defaults to the newest one.

#### Exit codes

* **0**: IBus Mozc, and the server of the same version when provided, are installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

### mozc.ibus.upgrade

Install IBus Mozc on Ubuntu, or upgrade it when the release offers a newer version.

The newest version from mozc.ibus.versions is installed through
mozc.ibus.install, with the Mozc server of the same version when the
release provides it. An installed version at least as new is kept, so a
newer version is never downgraded. Fedora is not supported yet.

#### Example

```bash
mozc.ibus.upgrade
```

_Function has no arguments._

#### Exit codes

* **0**: IBus Mozc was installed or upgraded, or is already up to date.
* **64**: An argument was given.
* **69**: The system is not Ubuntu, or the release provides no IBus Mozc version.
* other The status of the package manager.

#### Output on stderr

* A message when the release provides no IBus Mozc version.

### mozc.tool.versions

Write Mozc GUI tool versions provided for the running operating-system release.

#### Example

```bash
mozc.tool.versions
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.

#### Output on stdout

* Mozc GUI tool package versions, one per line.

### mozc.tool.install

Install the Mozc GUI tools.

#### Example

```bash
mozc.tool.install
mozc.config.open
```

#### Arguments

* **$1** (string): Optional version from mozc.tool.versions. Defaults to the newest one.

#### Exit codes

* **0**: The Mozc GUI tools are installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

### mozc.config.set-half-width-space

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
mozc.config.set-half-width-space
```

_Function has no arguments._

#### Exit codes

* **0**: Space types a half-width space from the next Mozc start.
* **64**: An argument was given.
* **65**: The existing file is not a Mozc configuration.
* **69**: Python 3 is unavailable.
* **74**: The file could not be written.

### mozc.config.set-ime-keys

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

GNOME shortcuts on the same keys, such as gnome.input-source.setup-ime-keys,
take the keys before Mozc does, so the keys reach Mozc only without them.

#### Example

```bash
mozc.config.set-ime-keys
```

_Function has no arguments._

#### Exit codes

* **0**: Convert turns Mozc on and Nonconvert turns it off from the next Mozc start.
* **64**: An argument was given.
* **65**: The existing file is not a Mozc configuration.
* **69**: Python 3 is unavailable.
* **74**: The file could not be written.

### mozc.ibus.set-hiragana-as-default

Start Mozc in Hiragana mode and restart IBus.

active_on_launch is set to True in ibus_config.textproto in Mozc's settings
directory (~/.config/mozc, or ~/.mozc when it exists). A
missing file, or one without Mozc's engine list, first gets Mozc's defaults,
because IBus offers no Mozc engine without that list. The IBus cache is then
rewritten so that IBus reads the engine list again.

#### Example

```bash
mozc.ibus.set-hiragana-as-default
```

_Function has no arguments._

#### Exit codes

* **0**: Mozc starts in Hiragana mode from now on.
* **64**: An argument was given.
* **69**: Python 3 or ibus-daemon is unavailable.
* **74**: The configuration file could not be created.
* other The status of the settings update or ibus-daemon.

