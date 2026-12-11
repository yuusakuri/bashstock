# linux

Common Linux setup, systemd, SELinux, APT, GNOME, GSettings, and Linux keyboard settings.

## Overview

The module defines the setup steps that Ubuntu and Fedora share, and wraps systemctl, journalctl, audit2allow, apt-cache, gsettings, localectl, and udev hwdb.

## Index

* [linux.setup](#linuxsetup)
* [linux.keyboard.set-system-xkb-layout](#linuxkeyboardset-system-xkb-layout)
* [linux.keyboard.map-lang-to-henkan-muhenkan](#linuxkeyboardmap-lang-to-henkan-muhenkan)
* [linux.systemd.file](#linuxsystemdfile)
* [linux.systemd.dependencies](#linuxsystemddependencies)
* [linux.systemd.restart](#linuxsystemdrestart)
* [linux.systemd.start](#linuxsystemdstart)
* [linux.systemd.stop](#linuxsystemdstop)
* [linux.systemd.enable](#linuxsystemdenable)
* [linux.systemd.disable](#linuxsystemddisable)
* [linux.systemd.status](#linuxsystemdstatus)
* [linux.systemd.service.list](#linuxsystemdservicelist)
* [linux.systemd.service.list-running](#linuxsystemdservicelist-running)
* [linux.systemd.service.list-failed](#linuxsystemdservicelist-failed)
* [linux.systemd.service.list-files](#linuxsystemdservicelist-files)
* [linux.selinux.generate-rule](#linuxselinuxgenerate-rule)
* [linux.apt.package.candidates](#linuxaptpackagecandidates)
* [linux.apt.package.latest](#linuxaptpackagelatest)
* [linux.apt.deb.install-from-url](#linuxaptdebinstall-from-url)
* [linux.gnome.keybinding.set-custom](#linuxgnomekeybindingset-custom)
* [linux.gnome.input-source.set-layout](#linuxgnomeinput-sourceset-layout)
* [linux.gnome.input-source.set-shortcuts](#linuxgnomeinput-sourceset-shortcuts)
* [linux.gnome.input-source.set-henkan-mozc-muhenkan-us](#linuxgnomeinput-sourceset-henkan-mozc-muhenkan-us)
* [linux.gnome.input-source.bind-henkan-to-mozc](#linuxgnomeinput-sourcebind-henkan-to-mozc)
* [linux.gnome.input-source.bind-muhenkan-to-us](#linuxgnomeinput-sourcebind-muhenkan-to-us)
* [linux.gnome.input-source.set-mozc-first](#linuxgnomeinput-sourceset-mozc-first)
* [linux.gnome.window.set-button-layout](#linuxgnomewindowset-button-layout)
* [linux.gnome.animation.set](#linuxgnomeanimationset)
* [linux.gsettings.string-array.add](#linuxgsettingsstring-arrayadd)
* [linux.gsettings.string-array.remove](#linuxgsettingsstring-arrayremove)

### linux.setup

Apply the common Linux user configuration, stopping at the first failure.

This function supports Ubuntu and Fedora. sudo is first made passwordless
for the current user and stays so after the setup. It then ensures the
setup tools are installed, and configures Wayland, the user's environment,
shell, the host name (HOST_NAME or the terminal; Enter keeps it), Git, and SSH.

#### Example

```bash
linux.setup
```

_Function has no arguments._

#### Exit codes

* **0**: Every step succeeded.
* **64**: An argument was given.
* **69**: The platform is not Ubuntu or Fedora.
* other The status of the first step that failed.

#### Output on stderr

* The step that failed.

### linux.keyboard.set-system-xkb-layout

Set the system keyboard layout.

Ubuntu replaces or appends XKBLAYOUT in /etc/default/keyboard. Other systems
use localectl.

#### Example

```bash
linux.keyboard.set-system-xkb-layout us
```

#### Arguments

* **$1** (string): XKB layout, such as us or jp.

#### Exit codes

* **0**: The layout was set.
* **64**: The layout is malformed, or the argument count is not one.
* **69**: Neither /etc/default/keyboard nor localectl is available.
* other The status of the file update or localectl.

### linux.keyboard.map-lang-to-henkan-muhenkan

Map the USB LANG1 key to henkan and LANG2 to muhenkan.

Linux treats LANG1 and LANG2 as the Korean Hangeul and Hanja keys. Apple
Japanese keyboards send them from the Kana and Eisu keys, and the macOS
layer of the HHKB alt_convert_non_convert keymap in
https://github.com/yuusakuri/qmk_firmware sends them on Alt taps. Convert
(International4) and Nonconvert (International5) need no mapping, because
the kernel already reads them as henkan and muhenkan.
The hwdb entry applies to every USB keyboard, or only to VENDOR_ID and
PRODUCT_ID, and replaces what an earlier run wrote. udev reloads the hwdb
before the keyboards are triggered, so connected keyboards change at once.
Use linux.gnome.input-source.set-henkan-mozc-muhenkan-us or
keyboard.mozc.config.ime.set-henkan-on-muhenkan-off to make the keys switch
the IME.

#### Example

```bash
linux.keyboard.map-lang-to-henkan-muhenkan
linux.keyboard.map-lang-to-henkan-muhenkan 4848 0001
```

#### Arguments

* **$1** (string): Optional vendor ID as four hexadecimal digits. Requires PRODUCT_ID.
* **$2** (string): Optional product ID as four hexadecimal digits. Requires VENDOR_ID.

#### Exit codes

* **0**: The hwdb entry was written and applied.
* **64**: An ID is malformed, or only one ID was given.
* **69**: The system is not Linux, or systemd-hwdb or udevadm is unavailable.
* other The status of the file write, systemd-hwdb, or udevadm.

### linux.systemd.file

Write the path of the file that defines a systemd unit.

#### Example

```bash
linux.systemd.file ssh.service
```

#### Arguments

* **$1** (string): Unit name, such as ssh.service.

#### Exit codes

* **0**: The path was written.
* **64**: The argument is not one valid unit name.
* **69**: The system is not Linux or systemctl is unavailable.
* other The status of systemctl.

#### Output on stdout

* The path of the unit file; empty for a unit without a file.

### linux.systemd.dependencies

Write the After, Requires, and Wants dependencies of a systemd unit as KEY=VALUE lines.

#### Example

```bash
linux.systemd.dependencies docker.service
```

#### Arguments

* **$1** (string): Unit name.

#### Exit codes

* **0**: The dependencies were written.
* **64**: The argument is not one valid unit name.
* **69**: The system is not Linux or systemctl is unavailable.
* other The status of systemctl.

#### Output on stdout

* After=, Requires=, and Wants= lines.

### linux.systemd.restart

Restart a systemd unit through administrator execution.

#### Example

```bash
linux.systemd.restart nginx.service
```

#### Arguments

* **$1** (string): Unit name.

#### Exit codes

* **0**: The unit was restarted.
* **64**: The argument is not one valid unit name.
* **69**: The system is not Linux or systemctl is unavailable.
* other The status of systemctl.

### linux.systemd.start

Start a systemd unit through administrator execution.

#### Example

```bash
linux.systemd.start docker.service
```

#### Arguments

* **$1** (string): Unit name.

#### Exit codes

* **0**: The unit was started.
* **64**: The argument is not one valid unit name.
* **69**: The system is not Linux or systemctl is unavailable.
* other The status of systemctl.

### linux.systemd.stop

Stop a systemd unit through administrator execution.

#### Example

```bash
linux.systemd.stop docker.service
```

#### Arguments

* **$1** (string): Unit name.

#### Exit codes

* **0**: The unit was stopped.
* **64**: The argument is not one valid unit name.
* **69**: The system is not Linux or systemctl is unavailable.
* other The status of systemctl.

### linux.systemd.enable

Enable a systemd unit at boot through administrator execution.

#### Example

```bash
linux.systemd.enable ssh.service
```

#### Arguments

* **$1** (string): Unit name.

#### Exit codes

* **0**: The unit was enabled.
* **64**: The argument is not one valid unit name.
* **69**: The system is not Linux or systemctl is unavailable.
* other The status of systemctl.

### linux.systemd.disable

Disable a systemd unit at boot through administrator execution.

#### Example

```bash
linux.systemd.disable cups.service
```

#### Arguments

* **$1** (string): Unit name.

#### Exit codes

* **0**: The unit was disabled.
* **64**: The argument is not one valid unit name.
* **69**: The system is not Linux or systemctl is unavailable.
* other The status of systemctl.

### linux.systemd.status

Write the current state of a systemd unit and return the status of systemctl status.

#### Example

```bash
linux.systemd.status ssh.service
```

#### Arguments

* **$1** (string): Unit name.

#### Exit codes

* **0**: The unit is active.
* **64**: The argument is not one valid unit name.
* **69**: The system is not Linux or systemctl is unavailable.
* other The status of systemctl status, such as **3**: for an inactive unit.

#### Output on stdout

* The output of systemctl status.

### linux.systemd.service.list

Write every loaded systemd service, including stopped ones.

#### Example

```bash
linux.systemd.service.list
```

_Function has no arguments._

#### Exit codes

* **0**: The services were written.
* **64**: An argument was given.
* **69**: systemctl is unavailable.
* other The status of systemctl.

#### Output on stdout

* The output of systemctl list-units --type=service.

### linux.systemd.service.list-running

Write the running systemd services.

#### Example

```bash
linux.systemd.service.list-running
```

_Function has no arguments._

#### Exit codes

* **0**: The services were written.
* **64**: An argument was given.
* **69**: systemctl is unavailable.
* other The status of systemctl.

#### Output on stdout

* The running services.

### linux.systemd.service.list-failed

Write the failed systemd services.

#### Example

```bash
linux.systemd.service.list-failed
```

_Function has no arguments._

#### Exit codes

* **0**: The services were written.
* **64**: An argument was given.
* **69**: systemctl is unavailable.
* other The status of systemctl.

#### Output on stdout

* The failed services.

### linux.systemd.service.list-files

Write every systemd service unit file and its enablement state.

#### Example

```bash
linux.systemd.service.list-files | grep enabled
```

_Function has no arguments._

#### Exit codes

* **0**: The files were written.
* **64**: An argument was given.
* **69**: systemctl is unavailable.
* other The status of systemctl.

#### Output on stdout

* The service unit files and their states.

### linux.selinux.generate-rule

Generate SELinux allow rules from the AVC denials of an audit log.

#### Example

```bash
linux.selinux.generate-rule /var/log/audit/audit.log ./allow.te
```

#### Arguments

* **$1** (string): Audit log, such as /var/log/audit/audit.log.
* **$2** (string): Optional rule file. Defaults to selinux.txt next to the audit log.

#### Exit codes

* **0**: The rules were written.
* **1**: The log has no AVC denial.
* **64**: The arguments are invalid or the log does not exist.
* **69**: audit2allow is unavailable.
* other The status of audit2allow.

#### Output on stderr

* A message when the log has no AVC denial.

### linux.apt.package.candidates

Write APT packages whose names start with PREFIX followed by a digit, with candidate versions.

Each line contains a package name and its candidate version separated by a tab.

#### Example

```bash
linux.apt.package.candidates gcc-
# gcc-12	12.3.0-1ubuntu1~22.04
```

#### Arguments

* **$1** (string): Package name prefix, such as openjdk- or libstdc++-.

#### Exit codes

* **0**: The candidates were written; none is not an error.
* **64**: The prefix is not a valid package name start.
* **69**: The system is not Ubuntu, or apt-cache or Python 3 is missing.
* **74**: apt-cache policy failed.

#### Output on stdout

* Lines of package name and candidate version separated by a tab, ordered by version.

### linux.apt.package.latest

Write the APT package name with the newest version suffix after PREFIX.

#### Example

```bash
_package.install "$(linux.apt.package.latest gcc-)"
```

#### Arguments

* **$1** (string): Package name prefix followed by a version number in the package names.

#### Exit codes

* **0**: The name was written.
* **1**: No package name starts with the prefix and a digit.
* **64**: The prefix is invalid.
* **69**: The system is not Ubuntu, or apt-cache or Python 3 is missing.
* **74**: apt-cache policy failed.

#### Output on stdout

* The package name with the newest version, such as gcc-14.

### linux.apt.deb.install-from-url

Download a Debian package and install it with its dependencies through APT.

#### Example

```bash
linux.apt.deb.install-from-url https://example.com/tool_1.2.3_amd64.deb
```

#### Arguments

* **$1** (string): HTTPS URL of the Debian package.
* **$2** (string): Optional accepted architecture. Defaults to the system architecture; packages for all architectures are also accepted.

#### Exit codes

* **0**: The package and its dependencies are installed.
* **64**: The URL is not HTTPS, or the argument count is wrong.
* **65**: The package is for another architecture or is not a valid Debian package.
* **69**: The system is not Ubuntu, or curl, dpkg, or apt-get is missing.
* **74**: The download failed.
* other The status of apt-get.

### linux.gnome.keybinding.set-custom

Register a GNOME custom keyboard shortcut after removing conflicting shortcuts.

Conflicts are shortcuts with the same name, or with the same command and binding.

#### Example

```bash
linux.gnome.keybinding.set-custom custom100 Terminal gnome-terminal '<Super>Return'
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

### linux.gnome.input-source.set-layout

Set GNOME input sources to Mozc followed by one XKB layout.

#### Example

```bash
linux.gnome.input-source.set-layout us
```

#### Arguments

* **$1** (string): XKB layout, such as us or jp.

#### Exit codes

* **0**: The input sources were set.
* **64**: The layout is malformed, or the argument count is not one.
* **69**: gsettings is unavailable.
* other The status of gsettings.

### linux.gnome.input-source.set-shortcuts

Set GNOME input-source switching shortcuts and direct US and Mozc shortcuts.

The direct shortcuts are custom keyboard shortcuts that activate the US layout
or Mozc regardless of the current source.

#### Example

```bash
linux.gnome.input-source.set-shortcuts --us '<Alt>u' --mozc '<Alt>j'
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

### linux.gnome.input-source.set-henkan-mozc-muhenkan-us

Bind Nonconvert to the US input source and Convert to Mozc.

linux.keyboard.map-lang-to-henkan-muhenkan maps USB Convert/LANG1 to Henkan_Mode and
Nonconvert/LANG2 to Muhenkan. These shortcuts select the same source on
every press. The HHKB US ANSI (hhkb/ansi) alt_convert_non_convert keymap
in https://github.com/yuusakuri/qmk_firmware sends these events on Alt
taps: English on the left and Japanese on the right.
Held Alt keys keep their normal shortcuts. Mozc should use
keyboard.mozc.ibus.set-hiragana-as-default to start in Hiragana mode.

#### Example

```bash
linux.keyboard.map-lang-to-henkan-muhenkan 4848 0001
linux.gnome.input-source.set-henkan-mozc-muhenkan-us
```

_Function has no arguments._

#### Exit codes

* **0**: The IME shortcuts were registered.
* **64**: An argument was given.
* **69**: The system is not Linux, or gsettings or ibus is unavailable.
* other The status of the shortcut registration.

### linux.gnome.input-source.bind-henkan-to-mozc

Bind Convert to the Mozc input source.

#### Example

```bash
linux.gnome.input-source.bind-henkan-to-mozc
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### linux.gnome.input-source.bind-muhenkan-to-us

Bind Nonconvert to the US input source.

#### Example

```bash
linux.gnome.input-source.bind-muhenkan-to-us
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### linux.gnome.input-source.set-mozc-first

Put Mozc first in GNOME input sources while keeping the current XKB layout.

#### Example

```bash
linux.gnome.input-source.set-mozc-first
```

_Function has no arguments._

#### Exit codes

* **0**: The input sources were set.
* **1**: The current input sources have no XKB layout; nothing was changed.
* **64**: An argument was given.
* **69**: gsettings is unavailable.
* **74**: gsettings could not read the current input sources.
* other The status of gsettings.

### linux.gnome.window.set-button-layout

Set the GNOME window title-bar button layout.

#### Example

```bash
linux.gnome.window.set-button-layout close,minimize,maximize:
```

#### Arguments

* **$1** (string): Optional button layout. Defaults to appmenu:minimize,maximize,close.

#### Exit codes

* **0**: The layout was set.
* **64**: The layout has characters other than lowercase letters, commas, and colons.
* **69**: gsettings is unavailable.
* other The status of gsettings.

### linux.gnome.animation.set

Turn the GNOME animations on or off.

The setting covers GNOME Shell, its dock, and GTK apps at once. GNOME has no
reduced level between the two. enabled returns to the GNOME default.

#### Example

```bash
linux.gnome.animation.set
linux.gnome.animation.set enabled
```

#### Arguments

* **$1** (string): Optional enabled or disabled. Defaults to disabled.

#### Exit codes

* **0**: The setting was applied.
* **64**: The argument count is invalid or the value is not enabled or disabled.
* **69**: gsettings is unavailable.
* other The status of gsettings.

### linux.gsettings.string-array.add

Add a literal value to a GSettings string array when it is absent.

#### Example

```bash
linux.gsettings.string-array.add org.gnome.shell favorite-apps code.desktop
```

#### Arguments

* **$1** (string): GSettings schema, such as org.gnome.shell.
* **$2** (string): Key that holds a string array.
* **$3** (string): Value to add; it must not be empty or contain a newline.

#### Exit codes

* **0**: The value is in the array.
* **64**: The value is empty or contains a newline, or the argument count is not three.
* other The status of gsettings.

### linux.gsettings.string-array.remove

Remove every element equal to a literal value from a GSettings string array.

#### Example

```bash
linux.gsettings.string-array.remove org.gnome.shell favorite-apps firefox.desktop
```

#### Arguments

* **$1** (string): GSettings schema.
* **$2** (string): Key that holds a string array.
* **$3** (string): Value to remove.

#### Exit codes

* **0**: The value is no longer in the array.
* **64**: The value is empty or contains a newline, or the argument count is not three.
* other The status of gsettings.

