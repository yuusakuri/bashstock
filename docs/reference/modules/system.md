# system

Operating-system identity, sleep, and screen-lock settings.

## Overview

Values are normalized so that callers can branch on them without parsing uname output.

## Index

* [system.operating-system](#systemoperating-system)
* [system.host-name](#systemhost-name)
* [system.set-host-name](#systemset-host-name)
* [system.kernel-name](#systemkernel-name)
* [system.distribution-name](#systemdistribution-name)
* [system.enable-sleep](#systemenable-sleep)
* [system.disable-sleep](#systemdisable-sleep)
* [system.disable-auto-lock](#systemdisable-auto-lock)
* [system.enable-auto-lock](#systemenable-auto-lock)
* [system.setup-host-name](#systemsetup-host-name)

### system.operating-system

Write the normalized operating-system family.

#### Example

```bash
[[ "$(system.operating-system)" == darwin ]] && brew --version
```

_Function has no arguments._

#### Exit codes

* **0**: The family was written.
* **64**: An argument was given.

#### Output on stdout

* darwin, linux, or unknown.

### system.host-name

Write the current host name.

The hostname command is asked first so that a renamed machine does not
return the shell's stale HOSTNAME value. Linux can also use hostnamectl;
HOSTNAME is a fallback when neither command is available.

#### Example

```bash
printf 'Running on %s\n' "$(system.host-name)"
```

_Function has no arguments._

#### Exit codes

* **0**: The host name was written.
* **1**: The host name cannot be determined.
* **64**: An argument was given.

#### Output on stdout

* The host name.

### system.set-host-name

Set the persistent device name and host name on macOS, Ubuntu, or Fedora.

macOS preserves the input case in ComputerName and uses lowercase for
LocalHostName and HostName. Ubuntu and Fedora preserve the input case in
the pretty name and use lowercase for static and transient names.
Existing Ubuntu 127.0.1.1 host entries follow the lowercase network name.
The names are read back, and a failed operation restores the saved names.

#### Example

```bash
system.set-host-name Workstation-01
system.host-name
# workstation-01
```

#### Arguments

* **$1** (string): One DNS label of 1 to 63 ASCII letters, digits, or hyphens; the first and last characters must be letters or digits.

#### Exit codes

* **0**: Display names preserve the input case and network names match its lowercase form.
* **64**: The name or argument count is invalid.
* **69**: The platform or its naming command is unavailable.
* **74**: A name could not be read, written, verified, or restored.
* **77**: sudo authentication failed.
* other The status of the root helper.

#### Output on stderr

* An invalid name, an unsupported platform, or a setting or restoration failure.

### system.kernel-name

Write the kernel name.

#### Example

```bash
system.kernel-name
```

_Function has no arguments._

#### Exit codes

* **0**: The name was written.
* **64**: An argument was given.
* **69**: uname is unavailable.

#### Output on stdout

* The output of uname -s, such as Linux or Darwin.

### system.distribution-name

Write the distribution name.

#### Example

```bash
[[ "$(system.distribution-name)" == ubuntu ]] && sudo apt-get update
```

_Function has no arguments._

#### Exit codes

* **0**: The name was written.
* **64**: An argument was given.
* **69**: The distribution cannot be identified.

#### Output on stdout

* darwin, ubuntu, fedora, or the ID from /etc/os-release.

### system.enable-sleep

Enable system sleep.

#### Example

```bash
system.enable-sleep
```

_Function has no arguments._

#### Exit codes

* **0**: Sleep is enabled again.
* **64**: An argument was given.
* **69**: A required command is missing, or the operating system is unsupported.
* **77**: sudo refused the credentials.
* other The status of pmset or systemctl.

### system.disable-sleep

Disable system sleep.

On Linux the sleep, suspend, hibernate, and hybrid-sleep targets are masked; on macOS pmset sets sleep to 0.

#### Example

```bash
system.disable-sleep
```

_Function has no arguments._

#### Exit codes

* **0**: Sleep is disabled until system.enable-sleep.
* **64**: An argument was given.
* **69**: A required command is missing, or the operating system is unsupported.
* **77**: sudo refused the credentials.
* other The status of pmset or systemctl.

### system.disable-auto-lock

Disable automatic screen locking for the current user.

Linux changes GNOME's lock-enabled setting. macOS turns off the password
prompt after the screen saver or display turns off with sysadminctl, which
asks for the current user's login password; macOS no longer reads
com.apple.screensaver askForPassword. Neither changes system sleep or
whether the screen saver starts.

#### Example

```bash
system.disable-auto-lock
```

_Function has no arguments._

#### Exit codes

* **0**: Automatic screen locking is disabled.
* **64**: An argument was given.
* **69**: The operating system is unsupported, or a required command is missing.
* **74**: The screen-lock setting could not be changed, such as after a wrong password.

### system.enable-auto-lock

Enable automatic screen locking for the current user.

Linux enables GNOME's lock-enabled setting and sets lock-delay. macOS asks
for the password after the screen saver or display turns off, set with
sysadminctl, which asks for the current user's login password. Neither
changes system sleep or when the screen saver starts.

#### Example

```bash
system.enable-auto-lock
system.enable-auto-lock 300
```

#### Arguments

* **$1** (integer): Optional seconds between the screen saver or display turning off and the lock. Defaults to 0, which locks immediately.

#### Exit codes

* **0**: Automatic screen locking is enabled.
* **64**: The argument count is wrong, or the delay is not a non-negative integer.
* **69**: The operating system is unsupported, or a required command is missing.
* **74**: The screen-lock setting could not be changed, such as after a wrong password.

### system.setup-host-name

Set the device and host name during a setup, from an argument, HOST_NAME, or the terminal.

The name comes from the argument, then from HOST_NAME, then from the
controlling terminal, where Enter keeps the current name. Without any of
them, as in an unattended run, the current name stays. A given name goes
to system.set-host-name, so running the setup again with the same name
changes nothing.

#### Example

```bash
HOST_NAME=Workstation-01 system.setup-host-name
system.setup-host-name
```

#### Arguments

* **$1** (string): Optional name. Defaults to HOST_NAME, then to input from the controlling terminal.

#### Exit codes

* **0**: The name was set or kept.
* **64**: More than one argument was given, or the name is invalid.
* **74**: The terminal could not be read.
* other The status of system.set-host-name.

#### Output on stderr

* An invalid name, or what system.set-host-name reports.

