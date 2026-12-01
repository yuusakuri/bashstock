# sound

Sound output and input settings.

## Overview

The sound settings of macOS and GNOME are opened after the current devices are reported.

## Index

* [sound.open-settings](#soundopen-settings)

### sound.open-settings

Open the sound settings, after reporting the current output and input devices.

The names of the default output and input devices are written first, with a
reminder that applications such as Zoom, Teams, and browsers choose their own
devices. On macOS, System Settings opens at the output or input section, or at
the top of Sound without an argument; System Settings is restarted so that an
open window does not stay on another page. On Ubuntu and Fedora, the GNOME
Sound settings open; output and input are on the same page there. The settings
still open when the devices cannot be read.

#### Example

```bash
sound.open-settings
sound.open-settings output
sound.open-settings input
```

#### Arguments

* **$1** (string): Optional section: output or input. Defaults to the top of the sound settings.

#### Exit codes

* **0**: The sound settings were opened.
* **64**: The argument is not output or input, or more than one was given.
* **69**: The system is not macOS, Ubuntu, or Fedora, or gnome-control-center is unavailable.
* other The status of open.

#### Output on stderr

* The current output and input devices, and the reminder about application settings.

