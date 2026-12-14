# mac

macOS system, Dock, keyboard, and security settings, Homebrew, property lists, and Rosetta.

## Overview

Settings are written with defaults and take effect after the related process restarts; Homebrew comes from its official installer, property lists are written with PlistBuddy, and Rosetta is installed on Apple silicon.

## Index

* [mac.power.wake-on-lan.enable](#macpowerwake-on-lanenable)
* [mac.power.wake-on-lan.disable](#macpowerwake-on-landisable)
* [mac.power.sleep.disable](#macpowersleepdisable)
* [mac.power.sleep.enable](#macpowersleepenable)
* [mac.system.software-update.enable-automatic-install](#macsystemsoftware-updateenable-automatic-install)
* [mac.system.software-update.disable-automatic-install](#macsystemsoftware-updatedisable-automatic-install)
* [mac.keyboard.use-function-keys](#mackeyboarduse-function-keys)
* [mac.keyboard.set-repeat](#mackeyboardset-repeat)
* [mac.keyboard.use-windows-keys](#mackeyboarduse-windows-keys)
* [mac.keyboard.set-globe-key](#mackeyboardset-globe-key)
* [mac.pointer.set-tracking-speed](#macpointerset-tracking-speed)
* [mac.pointer.set-scrolling-speed](#macpointerset-scrolling-speed)
* [mac.pointer.set-double-click-speed](#macpointerset-double-click-speed)
* [mac.pointer.set-acceleration](#macpointerset-acceleration)
* [mac.pointer.set-momentum-scrolling](#macpointerset-momentum-scrolling)
* [mac.pointer.natural-scrolling.enable](#macpointernatural-scrollingenable)
* [mac.pointer.natural-scrolling.disable](#macpointernatural-scrollingdisable)
* [mac.pointer.smart-zoom.disable](#macpointersmart-zoomdisable)
* [mac.pointer.tap-to-click.enable](#macpointertap-to-clickenable)
* [mac.pointer.tap-to-click.disable](#macpointertap-to-clickdisable)
* [mac.dock.set-autohide-instant](#macdockset-autohide-instant)
* [mac.menu-bar.show-sound](#macmenu-barshow-sound)
* [mac.dock.hide-recent-applications](#macdockhide-recent-applications)
* [mac.dock.set-minimize-effect](#macdockset-minimize-effect)
* [mac.dock.set-position](#macdockset-position)
* [mac.finder.set-show-hidden-files](#macfinderset-show-hidden-files)
* [mac.finder.set-show-extensions](#macfinderset-show-extensions)
* [mac.finder.set-show-path-in-title](#macfinderset-show-path-in-title)
* [mac.app.terminal.set-show-tab-bar](#macappterminalset-show-tab-bar)
* [mac.finder.set-show-sidebar-tags](#macfinderset-show-sidebar-tags)
* [mac.finder.set-show-tab-bar](#macfinderset-show-tab-bar)
* [mac.finder.set-show-path-bar](#macfinderset-show-path-bar)
* [mac.finder.set-show-status-bar](#macfinderset-show-status-bar)
* [mac.finder.set-folders-first](#macfinderset-folders-first)
* [mac.finder.set-extension-change-warning](#macfinderset-extension-change-warning)
* [mac.finder.set-network-ds-store](#macfinderset-network-ds-store)
* [mac.finder.set-usb-ds-store](#macfinderset-usb-ds-store)
* [mac.finder.set-search-scope](#macfinderset-search-scope)
* [mac.finder.set-view-style](#macfinderset-view-style)
* [mac.finder.set-open-shortcut](#macfinderset-open-shortcut)
* [mac.finder.set-trash-shortcut](#macfinderset-trash-shortcut)
* [mac.finder.set-back-forward-shortcuts](#macfinderset-back-forward-shortcuts)
* [mac.window.set-tiling-shortcuts](#macwindowset-tiling-shortcuts)
* [mac.window.set-full-screen-shortcut](#macwindowset-full-screen-shortcut)
* [mac.app.remove-bundled](#macappremove-bundled)
* [mac.security.quarantine.remove](#macsecurityquarantineremove)
* [mac.security.full-disk-access.target-paths](#macsecurityfull-disk-accesstarget-paths)
* [mac.security.full-disk-access.show-hint](#macsecurityfull-disk-accessshow-hint)
* [mac.security.full-disk-access.open](#macsecurityfull-disk-accessopen)
* [mac.security.full-disk-access.is-granted](#macsecurityfull-disk-accessis-granted)
* [mac.security.full-disk-access.require](#macsecurityfull-disk-accessrequire)
* [mac.security.gatekeeper.disable](#macsecuritygatekeeperdisable)
* [mac.animation.reduce](#macanimationreduce)
* [mac.animation.set-window](#macanimationset-window)
* [mac.animation.set-window-resize-time](#macanimationset-window-resize-time)
* [mac.animation.set-scroll](#macanimationset-scroll)
* [mac.animation.set-quick-look](#macanimationset-quick-look)
* [mac.animation.set-dock-launch](#macanimationset-dock-launch)
* [mac.animation.set-mission-control-duration](#macanimationset-mission-control-duration)
* [mac.animation.set-finder](#macanimationset-finder)
* [mac.animation.set-mail](#macanimationset-mail)
* [mac.setup](#macsetup)
* [mac.setup-hhkb](#macsetup-hhkb)
* [mac.setup-external](#macsetup-external)
* [mac.app.default.set](#macappdefaultset)
* [mac.app.default.get](#macappdefaultget)
* [mac.keyboard.add-shortcut](#mackeyboardadd-shortcut)
* [mac.keyboard.disable-option-t](#mackeyboarddisable-option-t)
* [mac.homebrew.install](#machomebrewinstall)
* [mac.homebrew.update](#machomebrewupdate)
* [mac.homebrew.upgrade](#machomebrewupgrade)
* [mac.homebrew.cask.disable-quarantine](#machomebrewcaskdisable-quarantine)
* [mac.homebrew.disable-ask](#machomebrewdisable-ask)
* [mac.plist.set](#macplistset)
* [mac.rosetta.install](#macrosettainstall)
* [mac.font.udev-gothic.install](#macfontudev-gothicinstall)

### mac.power.wake-on-lan.enable

Let the Mac wake from sleep through the network (Wake on LAN).

#### Example

```bash
mac.power.wake-on-lan.enable
```

_Function has no arguments._

#### Exit codes

* **0**: Wake on LAN is enabled.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of pmset.

### mac.power.wake-on-lan.disable

Stop the Mac from waking from sleep through the network (Wake on LAN).

#### Example

```bash
mac.power.wake-on-lan.disable
```

_Function has no arguments._

#### Exit codes

* **0**: Wake on LAN is disabled.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of pmset.

### mac.power.sleep.disable

Disable automatic system sleep while preserving display sleep timers.

#### Example

```bash
mac.power.sleep.disable
```

_Function has no arguments._

#### Exit codes

* **0**: Automatic system sleep is disabled.
* **64**: An argument was given.
* **69**: The system is not macOS or pmset is unavailable.
* **77**: sudo refused the credentials.
* other The status of pmset.

### mac.power.sleep.enable

Enable automatic system sleep after ten minutes while preserving display sleep timers.

#### Example

```bash
mac.power.sleep.enable
```

_Function has no arguments._

#### Exit codes

* **0**: Automatic system sleep is enabled with a ten-minute timer.
* **64**: An argument was given.
* **69**: The system is not macOS or pmset is unavailable.
* **77**: sudo refused the credentials.
* other The status of pmset.

### mac.system.software-update.enable-automatic-install

Let macOS updates install automatically.

Automatic downloads and system data and security update settings stay unchanged.
The automatic macOS installation preference is enabled for all users.

#### Example

```bash
mac.system.software-update.enable-automatic-install
```

_Function has no arguments._

#### Exit codes

* **0**: Automatic macOS installation is enabled.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults or the root command.

### mac.system.software-update.disable-automatic-install

Keep macOS updates downloading but stop their automatic installation.

Automatic downloads and system data and security update settings stay unchanged.
The automatic macOS installation preference is disabled for all users.

#### Example

```bash
mac.system.software-update.disable-automatic-install
```

_Function has no arguments._

#### Exit codes

* **0**: Automatic macOS installation is disabled.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults or the root command.

### mac.keyboard.use-function-keys

Make F1 to F12 act as function keys without the fn key.

#### Example

```bash
mac.keyboard.use-function-keys
```

_Function has no arguments._

#### Exit codes

* **0**: The setting was written.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.keyboard.set-repeat

Set the delay before key repeat starts and the repeat interval.

The new values apply after logging in again.

#### Example

```bash
mac.keyboard.set-repeat 15 2
```

#### Arguments

* **$1** (integer): Optional delay before repeating, in units of 15 ms. Defaults to 30.
* **$2** (integer): Optional interval between repeats, in units of 15 ms. Defaults to 1.

#### Exit codes

* **0**: The settings were written.
* **64**: A value is not a non-negative integer.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.keyboard.use-windows-keys

Turn the Windows-like key operation of the macOS Japanese input on or off.

This is the Windows-like key operation option of the Japanese input source
in System Settings. With it on, the conversion keys work as in Windows
Japanese input; for example, F10 turns 。 into a half-width period, as it
turns あ into a. The value is written for the Japanese input and for its
Romaji typing input source, which keep their own preferences.

#### Example

```bash
mac.keyboard.use-windows-keys
mac.keyboard.use-windows-keys false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The settings were written.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.keyboard.set-globe-key

Choose what pressing the Globe (fn) key alone does.

A key that Karabiner-Elements turns into fn counts as the Globe key too.
The new value may apply only after logging in again.

#### Example

```bash
mac.keyboard.set-globe-key
mac.keyboard.set-globe-key input-source
```

#### Arguments

* **$1** (string): Optional action: nothing, input-source, emoji, or dictation. Defaults to nothing.

#### Exit codes

* **0**: The setting was written.
* **64**: The argument count is invalid or the action is unknown.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.pointer.set-tracking-speed

Set the pointer tracking speed of the mouse and the trackpad, and apply it now.

Both devices get the same value.

#### Example

```bash
mac.pointer.set-tracking-speed
mac.pointer.set-tracking-speed 1.5
```

#### Arguments

* **$1** (number): Optional tracking scale. Defaults to 1.

#### Exit codes

* **0**: The settings were written and applied.
* **64**: The argument count is invalid or the value is not a non-negative decimal.
* **69**: The system is not macOS.
* other The status of defaults or activateSettings.

### mac.pointer.set-scrolling-speed

Set the scrolling speed of the mouse and the trackpad, and apply it now.

macOS keeps one speed for the mouse wheel and another for the trackpad; both
get the value.

#### Example

```bash
mac.pointer.set-scrolling-speed
mac.pointer.set-scrolling-speed 0.5
```

#### Arguments

* **$1** (number): Optional scrolling scale. Defaults to 0.5.

#### Exit codes

* **0**: The settings were written and applied.
* **64**: The argument count is invalid or the value is not a non-negative decimal.
* **69**: The system is not macOS.
* other The status of defaults or activateSettings.

### mac.pointer.set-double-click-speed

Set the double-click speed of the mouse and the trackpad.

macOS uses one threshold for both devices.

#### Example

```bash
mac.pointer.set-double-click-speed
mac.pointer.set-double-click-speed 1.5
```

#### Arguments

* **$1** (number): Optional double-click threshold in seconds. Defaults to 0.5.

#### Exit codes

* **0**: The setting was written and applied.
* **64**: The argument count is invalid or the value is not a non-negative decimal.
* **69**: The system is not macOS.
* other The status of defaults or activateSettings.

### mac.pointer.set-acceleration

Enable or disable pointer acceleration, and apply it now.

#### Example

```bash
mac.pointer.set-acceleration
mac.pointer.set-acceleration false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The setting was written and applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults or activateSettings.

### mac.pointer.set-momentum-scrolling

Enable or disable momentum scrolling for the mouse and the trackpad, and apply it now.

Built-in, USB, and Bluetooth devices get the same value.

#### Example

```bash
mac.pointer.set-momentum-scrolling
mac.pointer.set-momentum-scrolling false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The settings were written and applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults or activateSettings.

### mac.pointer.natural-scrolling.enable

Turn on natural scrolling, where the content follows the fingers.

macOS keeps one scroll direction for the mouse and the trackpad, so both change.

#### Example

```bash
mac.pointer.natural-scrolling.enable
```

_Function has no arguments._

#### Exit codes

* **0**: Natural scrolling is enabled.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults or activateSettings.

### mac.pointer.natural-scrolling.disable

Turn off natural scrolling, so the content moves against the fingers like a classic scroll wheel.

macOS keeps one scroll direction for the mouse and the trackpad, so both change.

#### Example

```bash
mac.pointer.natural-scrolling.disable
```

_Function has no arguments._

#### Exit codes

* **0**: Natural scrolling is disabled.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults or activateSettings.

### mac.pointer.smart-zoom.disable

Turn off smart zoom, the two-finger double tap, on built-in and external trackpads.

#### Example

```bash
mac.pointer.smart-zoom.disable
```

_Function has no arguments._

#### Exit codes

* **0**: The settings were written.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.pointer.tap-to-click.enable

Let a tap on built-in and external trackpads act as a click.

The setting applies after logging in again.

#### Example

```bash
mac.pointer.tap-to-click.enable
```

_Function has no arguments._

#### Exit codes

* **0**: The settings were written.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.pointer.tap-to-click.disable

Make built-in and external trackpads click only when pressed, not when tapped.

The setting applies after logging in again.

#### Example

```bash
mac.pointer.tap-to-click.disable
```

_Function has no arguments._

#### Exit codes

* **0**: The settings were written.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.dock.set-autohide-instant

Show and hide the Dock immediately, without a delay or an animation.

The Dock restarts to apply the change.

#### Example

```bash
mac.dock.set-autohide-instant
```

_Function has no arguments._

#### Exit codes

* **0**: The settings were applied.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.menu-bar.show-sound

Always show Sound in the menu bar, so one click chooses the output device.

This is the Always Show choice for Sound in System Settings > Menu Bar,
which macOS keeps as 16 under Sound in the current host's Control Center
settings. Control Center restarts to apply it.

#### Example

```bash
mac.menu-bar.show-sound
```

_Function has no arguments._

#### Exit codes

* **0**: The settings were applied.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.dock.hide-recent-applications

Hide recently used applications in the Dock.

#### Example

```bash
mac.dock.hide-recent-applications
```

_Function has no arguments._

#### Exit codes

* **0**: The setting was applied.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.dock.set-minimize-effect

Set the effect used when a window is minimized into the Dock.

#### Example

```bash
mac.dock.set-minimize-effect genie
```

#### Arguments

* **$1** (string): Optional effect: genie, scale, or suck. Defaults to scale.

#### Exit codes

* **0**: The setting was applied.
* **64**: The effect is not genie, scale, or suck.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.dock.set-position

Place the Dock on one edge of the screen.

#### Example

```bash
mac.dock.set-position bottom
```

#### Arguments

* **$1** (string): Optional position: left, bottom, or right. Defaults to left.

#### Exit codes

* **0**: The setting was applied.
* **64**: The position is not left, bottom, or right.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-show-hidden-files

Show or hide hidden files in Finder.

Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-show-hidden-files
mac.finder.set-show-hidden-files false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-show-extensions

Show or hide every file name extension.

The setting applies to Finder and to open and save dialogs.

Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-show-extensions
mac.finder.set-show-extensions false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-show-path-in-title

Show or hide the full POSIX path in the Finder window title.

Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-show-path-in-title
mac.finder.set-show-path-in-title false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.app.terminal.set-show-tab-bar

Show or hide the tab bar of Terminal windows, even when a window has one tab.

macOS keeps this as the View > Show Tab Bar state of AppKit window tabbing,
under a key that keeps AppKit's spelling "Shoud". Terminal is not
restarted, because the setup itself may run in it, so new Terminal windows
and the next launch show the change.

#### Example

```bash
mac.app.terminal.set-show-tab-bar
mac.app.terminal.set-show-tab-bar false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The settings were written.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-show-sidebar-tags

Show or hide the Tags section of the Finder sidebar.

This is the Recent Tags option in Finder Settings > Sidebar. The tags
themselves stay, so files keep their tags. Finder restarts to apply the
change.

#### Example

```bash
mac.finder.set-show-sidebar-tags
mac.finder.set-show-sidebar-tags true
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to false.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-show-tab-bar

Show or hide the tab bar of Finder windows, even when a window has one tab.

macOS keeps this as the View > Show Tab Bar state of AppKit window tabbing,
under a key that keeps AppKit's spelling "Shoud". Finder restarts to apply
the change.

#### Example

```bash
mac.finder.set-show-tab-bar
mac.finder.set-show-tab-bar false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-show-path-bar

Show or hide the path bar at the bottom of Finder windows.

Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-show-path-bar
mac.finder.set-show-path-bar false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-show-status-bar

Show or hide the status bar at the bottom of Finder windows.

Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-show-status-bar
mac.finder.set-show-status-bar false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-folders-first

Keep folders above files when Finder sorts by name.

Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-folders-first
mac.finder.set-folders-first false
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to true.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-extension-change-warning

Turn the warning on or off that Finder shows before a file name extension changes.

Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-extension-change-warning
mac.finder.set-extension-change-warning true
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to false.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-network-ds-store

Let Finder write .DS_Store files on network volumes, or stop it.

The value says whether .DS_Store files are written, so false stops them. Volumes that are already mounted keep the old behavior until they are mounted again.

Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-network-ds-store
mac.finder.set-network-ds-store true
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to false.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-usb-ds-store

Let Finder write .DS_Store files on USB volumes, or stop it.

The value says whether .DS_Store files are written, so false stops them. Volumes that are already mounted keep the old behavior until they are mounted again.

Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-usb-ds-store
mac.finder.set-usb-ds-store true
```

#### Arguments

* **$1** (boolean): Optional value, true or false. Defaults to false.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not true or false.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-search-scope

Choose where a Finder search looks first.

Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-search-scope
mac.finder.set-search-scope mac
```

#### Arguments

* **$1** (string): Optional scope: current (the current folder), mac (this Mac), or previous (the scope used last). Defaults to current.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the scope is unknown.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-view-style

Choose the view that new Finder windows use.

Folders whose view was already chosen keep it. Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-view-style
mac.finder.set-view-style column
```

#### Arguments

* **$1** (string): Optional view: list, icon, column, or gallery. Defaults to list.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the view is unknown.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-open-shortcut

Open the selected Finder items with Command + Return.

The key replaces Command + O; Command + Down still opens. The File menu item
is named in Japanese and English, the languages that Finder may show.
Finder restarts to apply the change.

#### Example

```bash
mac.finder.set-open-shortcut
```

_Function has no arguments._

#### Exit codes

* **0**: The key was assigned.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-trash-shortcut

Move the selected Finder items to the Trash with the Delete key alone.

The key replaces Command + Delete. While a name is being edited, Delete still
deletes text. On the HHKB firmware, the Delete key alone sends forward
delete, so Fn + Delete moves the items to the Trash there. The File menu item
is named in Japanese and English, the languages that Finder may show. Finder
restarts to apply the change.

#### Example

```bash
mac.finder.set-trash-shortcut
```

_Function has no arguments._

#### Exit codes

* **0**: The key was assigned.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.finder.set-back-forward-shortcuts

Go back and forward in Finder with Option + Left and Option + Right.

The macOS layer of the HHKB firmware sends these keys for Command + Fn + ;
and '. They replace Command + [ and ], and the list view no longer closes and
opens folders with them. While a name is being edited, they go back and
forward instead of moving by word. The Go menu items are named in Japanese
and English, the languages that Finder may show. Finder restarts to apply
the change.

#### Example

```bash
mac.finder.set-back-forward-shortcuts
```

_Function has no arguments._

#### Exit codes

* **0**: The keys were assigned.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.window.set-tiling-shortcuts

Tile, fill, and restore windows with Control + Option + Command and the arrows.

Control + Option + Command + Left and Right place the front window on the
left or right half of the screen, Up fills the screen with it, and Down
returns it to its previous size. They are window shortcuts of the keyboard
settings, which go to every application; keys with Command reach them even in
applications, such as Electron ones, that take Control and the arrows for
themselves. Each replaces the default key of its shortcut, Fn + Control with
the arrow, F, or R; macOS gives one key to each shortcut.

Control and the arrows keep the macOS defaults: the spaces on the left and
right, Mission Control, and the windows of the front application. An earlier
version moved them and gave Control and the arrows to the Window menu items,
so the shortcuts are written back and the menu keys are removed from the
shared menu keys and from Finder's, which restarts; the other menu keys stay.

On the HHKB firmware, Right Control + Fn + ; ' [ / send these keys, and Right
Control + Command with them sends Control and the arrows.

#### Example

```bash
mac.window.set-tiling-shortcuts
```

_Function has no arguments._

#### Exit codes

* **0**: The keys were assigned.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults, activateSettings, or killall.

### mac.window.set-full-screen-shortcut

Enter and exit full screen with F11.

F11 becomes the key of the Enter Full Screen and Exit Full Screen menu items,
which macOS adds to the windows of most applications. The items are named in
Japanese and English, the languages that the menus may show; an application
opened before the change gets the key when it opens again. Finder keeps its
own menu keys, which hide the shared ones, so Finder gets the key too and
restarts.

Show Desktop, which takes F11 by default, is turned off so that F11 reaches
the menus. On a keyboard whose top row controls the Mac, such as the built-in
keyboard, press Fn + F11 unless the keys are set to work as standard function
keys.

#### Example

```bash
mac.window.set-full-screen-shortcut
```

_Function has no arguments._

#### Exit codes

* **0**: The key was assigned.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of defaults, activateSettings, or killall.

### mac.app.remove-bundled

Remove the bundled iMovie, Pages, GarageBand, Keynote, and Numbers applications.

GarageBand's sound library is removed with it. Missing applications are skipped.

#### Example

```bash
mac.app.remove-bundled
```

_Function has no arguments._

#### Exit codes

* **0**: The applications are gone.
* **64**: An argument was given.
* **69**: The system is not macOS.
* **77**: sudo refused the credentials.
* other The status of rm.

### mac.security.quarantine.remove

Remove the quarantine attribute from the applications below /Applications that carry it.

A downloaded application carries the attribute on its bundle, which is what
Gatekeeper checks. Only the items directly below /Applications, and the
applications in the folders there, are checked, and only a bundle with the
attribute is cleared recursively. Large bundles without it, such as Xcode,
are not walked. Errors for files inside a bundle without the attribute are
ignored.

#### Example

```bash
mac.security.quarantine.remove
```

_Function has no arguments._

#### Exit codes

* **0**: The attributes were removed.
* **64**: An argument was given.
* **69**: The system is not macOS.

### mac.security.full-disk-access.target-paths

Write the programs that Full Disk Access must list for a command, a path, or an application.

Symbolic links are resolved, and a file inside an application bundle is
written as the bundle, because System Settings lists bundles. A Python
framework build re-executes as Python.app, so that bundle is written too.
A name that is neither a path nor a command is looked up as an application
in /Applications, /System/Applications, their Utilities folders, and
~/Applications.

#### Example

```bash
mac.security.full-disk-access.target-paths python3.12
mac.security.full-disk-access.target-paths Terminal
```

#### Arguments

* **$1** (string): A command name, a path, or an application name such as Terminal.

#### Exit codes

* **0**: The paths were written.
* **1**: No command or application has the name.
* **64**: The argument count is not one or the argument is empty.
* **66**: The path does not exist.
* **69**: readlink is unavailable.

#### Output on stdout

* The absolute paths to add to Full Disk Access, one per line.

### mac.security.full-disk-access.show-hint

Tell which programs need Full Disk Access in System Settings.

#### Example

```bash
mac.security.full-disk-access.show-hint
```

_Function has no arguments._

#### Exit codes

* **0**: The hint was written.
* **64**: An argument was given.
* **69**: The system is not macOS.

#### Output on stderr

* The programs to add in Privacy & Security.

### mac.security.full-disk-access.open

Open Full Disk Access in System Settings and show the programs to add in Finder.

macOS grants Full Disk Access only through System Settings, so the function
opens the list and reveals each program for dragging into it. A program with
an ad hoc signature, such as a Homebrew build, loses the access when an
update replaces it, which the function reports.

#### Example

```bash
mac.security.full-disk-access.open python3.12 Terminal
```

#### Arguments

* **...** (string): Optional command names, paths, or application names.

#### Exit codes

* **0**: System Settings opened.
* **1**: No command or application has one of the names.
* **64**: An argument is empty.
* **66**: A path does not exist.
* **69**: The system is not macOS.
* other The status of open.

#### Output on stderr

* Each program to add and a note for each ad hoc signed program.

### mac.security.full-disk-access.is-granted

Test whether the application that runs the current shell has Full Disk Access.

macOS usually checks the application that started the shell, such as
Terminal, so the result also applies to the programs the shell starts. The
test opens the system privacy database, which only Full Disk Access permits.

#### Example

```bash
mac.security.full-disk-access.is-granted || mac.security.full-disk-access.open Terminal
```

_Function has no arguments._

#### Exit codes

* **0**: Full Disk Access is granted.
* **1**: Full Disk Access is not granted.
* **64**: An argument was given.
* **69**: The system is not macOS.

### mac.security.full-disk-access.require

Make sure the terminal has Full Disk Access, and stop with a guide when it does not.

macOS applies Full Disk Access to a terminal only after the terminal quits
and opens again. Without the access, the function opens Full Disk Access in
System Settings with the terminal application revealed in Finder, asks the
user to turn it on, reopen the terminal, and run the command again, and
fails without waiting.

#### Example

```bash
mac.security.full-disk-access.require
```

_Function has no arguments._

#### Exit codes

* **0**: The terminal has Full Disk Access.
* **64**: An argument was given.
* **69**: The system is not macOS.
* **77**: Full Disk Access is missing; System Settings was opened for it.
* other The status of open.

#### Output on stderr

* What to turn on, and that the terminal must reopen.

### mac.security.gatekeeper.disable

Ask macOS to allow applications from anywhere and open Privacy & Security.

Recent macOS releases apply spctl --master-disable only after the user
selects "Allow applications from anywhere" in System Settings, so a refusal
from spctl is not a failure. spctl then opens System Settings itself, so the
function opens Privacy & Security only when spctl did not, which would
otherwise show a second window. When System Settings was already running,
the function opens Privacy & Security in it. The settings URL needs the
.extension suffix; without it, System Settings opens General in a new window.

#### Example

```bash
mac.security.gatekeeper.disable
```

_Function has no arguments._

#### Exit codes

* **0**: System Settings shows Privacy & Security.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of open.

#### Output on stderr

* The step to take in System Settings.

### mac.animation.reduce

Reduce motion across macOS, or stop reducing it.

With on, Mission Control, full screen, Spaces, and notifications fade instead
of zooming and sliding, and apps and web pages see prefers-reduced-motion.
macOS lets only apps with Full Disk Access write this setting, so without it
the function explains where to change it instead.

#### Example

```bash
mac.animation.reduce on
mac.animation.reduce
```

#### Arguments

* **$1** (string): Optional on or off. Defaults to off, which keeps the motion.

#### Exit codes

* **0**: The setting was written.
* **64**: The argument count is invalid or the value is not on or off.
* **69**: The system is not macOS.
* **77**: macOS refused the setting, as without Full Disk Access.

#### Output on stderr

* Where to change the setting when macOS refuses it.

### mac.animation.set-window

Turn the window animations on or off.

disabled stops the zoom of new windows, sheets, and dialogs, and the slide
of the toolbar and menu bar in full screen; enabled returns both to the macOS
default. Apps apply the change when they open again.

#### Example

```bash
mac.animation.set-window
mac.animation.set-window enabled
```

#### Arguments

* **$1** (string): Optional enabled or disabled. Defaults to disabled.

#### Exit codes

* **0**: The settings were written.
* **64**: The argument count is invalid or the value is not enabled or disabled.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.animation.set-window-resize-time

Set how long windows and sheets take to resize.

default returns to the macOS default of about 0.2 seconds. Apps apply the
change when they open again.

#### Example

```bash
mac.animation.set-window-resize-time
mac.animation.set-window-resize-time 0.1
mac.animation.set-window-resize-time default
```

#### Arguments

* **$1** (string): Optional seconds, or default. Defaults to 0.001.

#### Exit codes

* **0**: The setting was written.
* **64**: The argument count is invalid or the value is neither a non-negative decimal nor default.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.animation.set-scroll

Turn the smooth scrolling of Page Down, Space, and scroll bar clicks on or off.

Momentum scrolling on the trackpad is separate; see mac.pointer.set-momentum-scrolling.
Apps apply the change when they open again.

#### Example

```bash
mac.animation.set-scroll
mac.animation.set-scroll enabled
```

#### Arguments

* **$1** (string): Optional enabled or disabled. Defaults to disabled.

#### Exit codes

* **0**: The setting was written.
* **64**: The argument count is invalid or the value is not enabled or disabled.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.animation.set-quick-look

Turn the zoom of Quick Look previews on or off.

#### Example

```bash
mac.animation.set-quick-look
mac.animation.set-quick-look enabled
```

#### Arguments

* **$1** (string): Optional enabled or disabled. Defaults to disabled.

#### Exit codes

* **0**: The setting was written.
* **64**: The argument count is invalid or the value is not enabled or disabled.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.animation.set-dock-launch

Turn the bounce of Dock icons on or off while apps launch.

The Dock restarts to apply the change.

#### Example

```bash
mac.animation.set-dock-launch
mac.animation.set-dock-launch enabled
```

#### Arguments

* **$1** (string): Optional enabled or disabled. Defaults to disabled.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not enabled or disabled.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.animation.set-mission-control-duration

Set how long Mission Control takes to open and close.

Switching Spaces still slides; mac.animation.reduce turns it into a fade.
The Dock restarts to apply the change.

#### Example

```bash
mac.animation.set-mission-control-duration
mac.animation.set-mission-control-duration 0.1
mac.animation.set-mission-control-duration default
```

#### Arguments

* **$1** (string): Optional seconds, or default. Defaults to 0.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is neither a non-negative decimal nor default.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.animation.set-finder

Turn the Finder animations on or off.

disabled stops the animations of Finder windows, such as Get Info, and the
slide of new columns in column view; enabled returns both to the macOS
default. Finder restarts to apply the change.

#### Example

```bash
mac.animation.set-finder
mac.animation.set-finder enabled
```

#### Arguments

* **$1** (string): Optional enabled or disabled. Defaults to disabled.

#### Exit codes

* **0**: The settings were applied.
* **64**: The argument count is invalid or the value is not enabled or disabled.
* **69**: The system is not macOS.
* other The status of defaults.

### mac.animation.set-mail

Turn the reply and send animations of Mail on or off.

Mail reads the setting when it opens again. Mail keeps its settings in a
protected container, so without Full Disk Access macOS may refuse the change
or Mail may not read it.

#### Example

```bash
mac.animation.set-mail
mac.animation.set-mail enabled
```

#### Arguments

* **$1** (string): Optional enabled or disabled. Defaults to disabled.

#### Exit codes

* **0**: The settings were written.
* **64**: The argument count is invalid or the value is not enabled or disabled.
* **69**: The system is not macOS.
* **77**: macOS refused the setting, as without Full Disk Access.

#### Output on stderr

* Where to change the setting when macOS refuses it.

### mac.setup

Apply the macOS settings and install Homebrew and Python, stopping at the first failure.

The Command Line Tools are installed first from Software Update. When
Software Update offers none for this macOS version, the setup stops before
changing anything, opens the Software Update pane of System Settings, and
asks to update macOS. sudo is then made passwordless for the current user
and stays so after the setup. The setup registers ~/.env and writes the
shell startup settings. Before installing Homebrew, the setup exports the
system keychains' trusted CA certificates to ~/corp-ca.pem and sets that
file as curl's CA bundle. Homebrew is told to install casks without
quarantine and without asking for confirmation, installed, updated, and
upgraded. wget is installed if missing, and Python is installed. Neither the Homebrew installer nor brew
waits for Return or y.
The host name is set from HOST_NAME or the terminal, where Enter keeps it,
and Git is configured next, with .DS_Store, xcuserdata/, and DerivedData/
in the global ignore file. Automatic system sleep and the automatic
installation of macOS updates are turned off; the keyboard, Windows-like
Japanese input keys, Dock, trackpad,
pointer and scrolling speed, display, menu bar Sound, Finder, Finder menu
shortcuts and Terminal tab bar settings follow. The bundled applications and the quarantine
attributes below /Applications are then removed. Before the animations are
turned off, the setup makes sure the terminal has Full Disk Access, which
Mail needs: without it, the setup opens the setting and
stops, because the terminal must be reopened. Gatekeeper is then disabled, and
the Shortcuts app opens with the keyboard shortcuts to create.
mac.setup-external installs the other applications and tools. Natural
scrolling stays unchanged; the setup ends with a hint on the functions that
turn it off or on. The setup stops at the first failed step; after fixing the
cause, run it again, and the steps that already succeeded are repeated
without duplicating settings.

#### Example

```bash
HOST_NAME=Workstation-01 GIT_EMAIL=alice@example.com GIT_USERNAME='Alice Example' mac.setup
```

_Function has no arguments._

#### Exit codes

* **0**: Every step succeeded.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of the first step that failed.

#### Output on stderr

* The failed step, System Settings steps, the keyboard shortcuts to create, and after every step succeeded, the natural scrolling hint and the HHKB hint.

### mac.setup-hhkb

Set the macOS keys for the HHKB with yuusakuri/qmk_firmware, stopping at the first failure.

The window keys that the macOS layer of the firmware sends are assigned:
Right Control + Fn + ; ' [ / place the front window on the left or right half,
fill the screen with it, and return it to its previous size through Control +
Option + Command and the arrows, and F11 enters and exits full screen. Control
and the arrows keep the macOS defaults, which Right Control + Command + Fn + ;
' [ / send. The keys apply to every keyboard of the Mac, so the built-in
keyboard uses them too; mac.setup leaves them out for a Mac without the HHKB.
Applications opened before the setup get the keys when they open again. The
setup stops at the first failed step; after fixing the cause, run it again.

#### Example

```bash
mac.setup-hhkb
```

_Function has no arguments._

#### Exit codes

* **0**: Every step succeeded.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of the first step that failed.

#### Output on stderr

* The failed step, and after every step succeeded, the HHKB layer keys and a note to reopen applications.

### mac.setup-external

Install Xcode and the external applications and tools on macOS, stopping at the first failure.

Run mac.setup first, which installs Homebrew. sudo is made passwordless for
the current user and stays so after the setup, and the editor of Bash and
Zsh becomes code --wait. The App Store page of Xcode opens when Xcode is
missing. The formulae, Node.js, a JDK, Ruby, Colima, Docker, Rancher
Desktop, Go, Rust (rustup and the stable toolchain), the casks, VS Code,
Android Studio, the Android SDK with its tools, the Emulator, and the newest
SDK Platform, Flutter, OpenCode, Claude Code, Codex, Claude Desktop, the
ChatGPT app, QMK, the Supabase CLI, Graphviz, PlantUML, UTM, Wireshark,
the Samba client, and Chromium follow, each as its own step. Google Japanese Input is set so that Space types a
half-width space and F10 cycles the case of half-width letters as on
Windows, and it is enabled as an input source from the next login. Without Hypervisor.framework, as in a virtual machine
without nested virtualization, Colima and the Docker CLI are installed but
not started, and the setup continues. The quarantine attributes of the applications are
removed again, the VS Code Extensions view opens, and VS Code, IINA,
PicView (the images that Preview opens), and Keka (RAR, 7-Zip, LHA, and ZIPX) become the
default applications. xcode.install runs last, because
Xcode may still be downloading: it waits for Enter until Xcode is
installed, selects it with xcode-select, accepts its license, and runs its
first launch. The iOS Simulator runtime follows when none is installed. The
setup stops at the first failed step; after fixing the cause, run it again.

#### Example

```bash
mac.setup-external
```

_Function has no arguments._

#### Exit codes

* **0**: Every step succeeded.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of the first step that failed.

#### Output on stderr

* The failed step, what to do in the App Store, a note when Colima cannot start, and what to do while Xcode is missing.

### mac.app.default.set

Make an application the default for file types on macOS, without duti.

Launch Services is called through osascript, as duti does. Each type is a
file name extension, with or without the leading dot, or a uniform type
identifier such as public.json; a type with a dot inside, such as
public.json, is an identifier. The application opens files in every role.
Types that this macOS does not declare, such as an extension that no
installed application claims, are reported and skipped. The first type that
Launch Services refuses stops the call.

#### Example

```bash
mac.app.default.set com.microsoft.VSCode .md public.json
```

#### Arguments

* **$1** (string): Bundle identifier of the application, such as com.microsoft.VSCode.
* **...** (string): File name extensions or uniform type identifiers.

#### Exit codes

* **0**: The application opens every declared type.
* **1**: Launch Services refused a type.
* **64**: Fewer than two arguments were given, or an argument is empty.
* **69**: The system is not macOS or osascript is unavailable.
* other The status of osascript.

#### Output on stderr

* Each skipped type, and the type that Launch Services refused.

### mac.app.default.get

Write the bundle identifier of the default application for a file type on macOS.

The type is read like the types of mac.app.default.set.

#### Example

```bash
mac.app.default.get md
```

#### Arguments

* **$1** (string): A file name extension or a uniform type identifier.

#### Exit codes

* **0**: The identifier was written.
* **1**: No application is the default for the type.
* **64**: The argument count is wrong or the type is empty.
* **69**: The system is not macOS or osascript is unavailable.
* other The status of osascript.

#### Output on stdout

* The bundle identifier, such as com.microsoft.VSCode.

### mac.keyboard.add-shortcut

Open the Shortcuts app and guide through the keyboard shortcuts to create.

The shortcuts are created by hand, because macOS stores their keys in the
Shortcuts database, which has no public interface. For each shortcut in the
list, the steps name the action to add and the key to press; a shortcut that
already exists with the same name is marked so that only its key is checked.
With an empty list, nothing opens and nothing is written.

#### Example

```bash
mac.keyboard.add-shortcut
```

_Function has no arguments._

#### Exit codes

* **0**: The Shortcuts app was opened, or the list is empty.
* **64**: An argument was given.
* **69**: The system is not macOS.
* other The status of open.

#### Output on stderr

* The steps and the shortcuts to create, with their actions and keys.

### mac.keyboard.disable-option-t

Disable the Option+T key binding on macOS.

#### Example

```bash
mac.keyboard.disable-option-t
```

_Function has no arguments._

#### Exit codes

* **0**: Option+T no longer types a character.
* **64**: An argument was given.
* **65**: The existing DefaultKeyBinding.dict is not a valid property list.
* **69**: The system is not macOS, or plutil is unavailable.
* **74**: The property list could not be written.

### mac.homebrew.install

Install Homebrew with the official installer when it is missing.

The installer runs with NONINTERACTIVE=1, so it does not wait for Return.
sudo is validated first and asks for a password only when one is needed.
The new Zsh sessions read brew shellenv from .zshrc, and the current
process finds brew on PATH afterwards. Homebrew lives in /opt/homebrew.

#### Example

```bash
mac.homebrew.install
brew --version
```

_Function has no arguments._

#### Exit codes

* **0**: Homebrew is installed.
* **64**: An argument was given.
* **69**: The system is not macOS.
* **74**: The installer could not be downloaded.
* **77**: sudo refused the credentials.
* other The status of the official installer.

### mac.homebrew.update

Refresh the Homebrew package lists.

#### Example

```bash
mac.homebrew.update
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### mac.homebrew.upgrade

Upgrade the installed Homebrew packages.

#### Example

```bash
mac.homebrew.upgrade
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### mac.homebrew.cask.disable-quarantine

Install Homebrew casks without the quarantine attribute from now on.

HOMEBREW_CASK_OPTS=--no-quarantine is written to the Bash and Zsh startup files
and exported to the current process.

#### Example

```bash
mac.homebrew.cask.disable-quarantine
```

_Function has no arguments._

#### Exit codes

* **0**: The setting was written.
* **64**: An argument was given.
* **74**: A startup file could not be written.

### mac.homebrew.disable-ask

Let Homebrew install and upgrade without asking for confirmation from now on.

Homebrew asks before brew install, reinstall, and upgrade by default.
HOMEBREW_NO_ASK=1 is written to the Bash and Zsh startup files and exported
to the current process.

#### Example

```bash
mac.homebrew.disable-ask
```

_Function has no arguments._

#### Exit codes

* **0**: The setting was written.
* **64**: An argument was given.
* **74**: A startup file could not be written.

### mac.plist.set

Set a string value for one top-level key in a macOS property list.

The file is created as an empty dictionary when it does not exist or is
empty, and is validated with plutil before and after the change. A file in
the OpenStep format, which plutil can read but not write, is rewritten as XML.

#### Example

```bash
mac.plist.set "${HOME}/Library/Preferences/com.example.app.plist" Theme dark
```

#### Arguments

* **$1** (string): Property list file. A symbolic link is refused.
* **$2** (string): Top-level key without a dot.
* **$3** (string): String value.

#### Exit codes

* **0**: The value was written.
* **64**: The arguments are invalid.
* **65**: The file is not a valid property list.
* **66**: The path is not a regular file.
* **69**: plutil is unavailable.
* **74**: The file could not be created or changed.

### mac.rosetta.install

Install Rosetta when it is missing, accepting its license.

A Mac that already runs x86_64 code succeeds without changes.

#### Example

```bash
mac.rosetta.install
```

_Function has no arguments._

#### Exit codes

* **0**: Rosetta is installed or was already installed.
* **64**: An argument was given.
* **69**: The system is not macOS or softwareupdate is unavailable.
* other The status of softwareupdate.

### mac.font.udev-gothic.install

Install UDEV Gothic with Homebrew on macOS.

#### Example

```bash
mac.font.udev-gothic.install
```

#### Arguments

* **$1** (string): Optional package version. Only the current Homebrew cask release is available.

#### Exit codes

* **0**: UDEV Gothic is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

