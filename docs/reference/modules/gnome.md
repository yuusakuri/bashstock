# gnome

GNOME desktop settings.

## Overview

Settings are written with gsettings.

## Index

* [gnome.keybinding.set-custom](#gnomekeybindingset-custom)
* [gnome.input-source.set-layout](#gnomeinput-sourceset-layout)
* [gnome.keyboard-layout.set-us](#gnomekeyboard-layoutset-us)
* [gnome.keyboard-layout.set-jp](#gnomekeyboard-layoutset-jp)
* [gnome.input-source.set-shortcuts](#gnomeinput-sourceset-shortcuts)
* [gnome.input-source.setup-ime-keys](#gnomeinput-sourcesetup-ime-keys)
* [gnome.input-source.set-mozc-first](#gnomeinput-sourceset-mozc-first)
* [gnome.window.set-button-layout](#gnomewindowset-button-layout)
* [gnome.animation.set](#gnomeanimationset)

### gnome.keybinding.set-custom

Register a GNOME custom keyboard shortcut after removing conflicting shortcuts.

Conflicts are shortcuts with the same name, or with the same command and binding.

#### Example

```bash
gnome.keybinding.set-custom custom100 Terminal gnome-terminal '<Super>Return'
```

#### Arguments

* **$1** (string): Identifier used in the shortcut path, such as custom100.
* **$2** (string): Descriptive shortcut name.
* **$3** (string): Command that GNOME runs.
* **$4** (string): Key combination, such as <Alt>a.

#### Exit codes

* **0**: The shortcut was registered.
* **64**: The identifier is malformed or another argument is empty.
* **74**: A value could not be quoted for gsettings.
* other The status of gsettings.

### gnome.input-source.set-layout

Set GNOME input sources to Mozc followed by one XKB layout.

#### Example

```bash
gnome.input-source.set-layout us
```

#### Arguments

* **$1** (string): XKB layout, such as us or jp.

#### Exit codes

* **0**: The input sources were set.
* **64**: The layout is malformed, or the argument count is not one.
* **69**: gsettings is unavailable.
* other The status of gsettings.

### gnome.keyboard-layout.set-us

Set GNOME input sources and the system keyboard layout to Mozc and US.

#### Example

```bash
gnome.keyboard-layout.set-us
```

_Function has no arguments._

#### Exit codes

* **0**: The layouts were set.
* **64**: An argument was given.
* **69**: gsettings or the system layout tool is unavailable.
* other The status of gsettings or the system layout update.

### gnome.keyboard-layout.set-jp

Set GNOME input sources and the system keyboard layout to Mozc and JP.

#### Example

```bash
gnome.keyboard-layout.set-jp
```

_Function has no arguments._

#### Exit codes

* **0**: The layouts were set.
* **64**: An argument was given.
* **69**: gsettings or the system layout tool is unavailable.
* other The status of gsettings or the system layout update.

### gnome.input-source.set-shortcuts

Set GNOME input-source switching shortcuts and direct US and Mozc shortcuts.

The direct shortcuts are custom keyboard shortcuts that activate the US layout
or Mozc regardless of the current source.

#### Example

```bash
gnome.input-source.set-shortcuts --us '<Alt>u' --mozc '<Alt>j'
```

#### Options

* **--next \<BINDING\>**

  Next input source. Defaults to <Alt>grave.

* **--previous \<BINDING\>**

  Previous input source. Defaults to <Shift><Alt>grave.

* **--us \<BINDING\>**

  Switch to the US layout. Defaults to <Alt>semicolon.

* **--mozc \<BINDING\>**

  Switch to Mozc. Defaults to <Alt>a.

#### Exit codes

* **0**: The shortcuts were set.
* **64**: An option is unknown or has no value.
* **74**: A binding could not be quoted for gsettings.
* other The status of gsettings.

### gnome.input-source.setup-ime-keys

Bind Nonconvert to the US input source and Convert to Mozc.

keyboard.setup-ime-keys maps USB Convert/LANG1 to Henkan_Mode and
Nonconvert/LANG2 to Muhenkan. These shortcuts select the same source on
every press. The HHKB US ANSI (hhkb/ansi) alt_convert_non_convert and
alt_lang keymaps in https://github.com/yuusakuri/qmk_firmware send these
events on Alt taps: English on the left and Japanese on the right.
Held Alt keys keep their normal shortcuts. Mozc should use
mozc.ibus.set-hiragana-as-default to start in Hiragana mode.

#### Example

```bash
keyboard.setup-ime-keys 4653 0001
gnome.input-source.setup-ime-keys
```

_Function has no arguments._

#### Exit codes

* **0**: The IME shortcuts were registered.
* **64**: An argument was given.
* **69**: The system is not Linux, or gsettings or ibus is unavailable.
* other The status of the shortcut registration.

### gnome.input-source.set-mozc-first

Put Mozc first in GNOME input sources while keeping the current XKB layout.

#### Example

```bash
gnome.input-source.set-mozc-first
```

_Function has no arguments._

#### Exit codes

* **0**: The input sources were set.
* **1**: The current input sources have no XKB layout; nothing was changed.
* **64**: An argument was given.
* **69**: gsettings is unavailable.
* **74**: gsettings could not read the current input sources.
* other The status of gsettings.

### gnome.window.set-button-layout

Set the GNOME window title-bar button layout.

#### Example

```bash
gnome.window.set-button-layout close,minimize,maximize:
```

#### Arguments

* **$1** (string): Optional button layout. Defaults to appmenu:minimize,maximize,close.

#### Exit codes

* **0**: The layout was set.
* **64**: The layout has characters other than lowercase letters, commas, and colons.
* **69**: gsettings is unavailable.
* other The status of gsettings.

### gnome.animation.set

Turn the GNOME animations on or off.

The setting covers GNOME Shell, its dock, and GTK apps at once. GNOME has no
reduced level between the two. enabled returns to the GNOME default.

#### Example

```bash
gnome.animation.set
gnome.animation.set enabled
```

#### Arguments

* **$1** (string): Optional enabled or disabled. Defaults to disabled.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not enabled or disabled.
* **69**: gsettings is unavailable.
* other The status of gsettings.

