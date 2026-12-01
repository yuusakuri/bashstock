# display

Display arrangement.

## Overview

Displays are mirrored or extended through Core Graphics on macOS and through Mutter on GNOME.

## Index

* [display.set-mode](#displayset-mode)

### display.set-mode

Mirror all displays or extend the desktop across them.

On macOS, the configuration changes through Core Graphics with osascript, so
no accessibility permission or System Settings window is needed. With mirror,
the external display with the largest screen becomes the source and keeps its
default resolution, and the built-in display shows the same image scaled; on
a Mac without an external display, the main display is the source. On Ubuntu
and Fedora, the GNOME monitor configuration changes through Mutter on the
session bus, which needs PyGObject and the GNOME session. With mirror, every
monitor shows the largest resolution they all support; with extend, each
monitor uses its preferred mode and they stand side by side from the left,
the primary monitor first; when GNOME needs one scale for all monitors, as on
X11, they share the primary monitor's scale if every monitor supports it.
The current layout mode, logical or physical pixels, is kept. GNOME then asks whether to keep the settings and
restores the previous ones if nobody answers. Displays already in the
requested mode stay unchanged, so a single display always succeeds.

#### Example

```bash
display.set-mode
display.set-mode extend
```

#### Arguments

* **$1** (string): Optional mode, mirror or extend. Defaults to mirror.

#### Exit codes

* **0**: The displays are in the requested mode.
* **64**: The argument count is invalid or the mode is neither mirror nor extend.
* **69**: The system is not macOS, Ubuntu, or Fedora, a required tool is unavailable, the GNOME session cannot be reached, or the monitors have no common resolution.
* **74**: GNOME refused the new configuration.
* other The status of osascript, which reports the Core Graphics error.

#### Output on stderr

* On GNOME, a reminder to keep the new settings, or why they could not be changed.

