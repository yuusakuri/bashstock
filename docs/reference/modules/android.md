# android

Android SDK installation, virtual devices, and devices over ADB and fastboot.

## Overview

The SDK directory is ANDROID_HOME, then ANDROID_SDK_ROOT, then the Android Studio default; device functions select a device by serial number and wrap one adb or fastboot command each.

## Index

* [android.sdk.directory](#androidsdkdirectory)
* [android.cli.install](#androidcliinstall)
* [android.sdk.install](#androidsdkinstall)
* [android.platform-tools.install](#androidplatform-toolsinstall)
* [android.sdk-platform.install](#androidsdk-platforminstall)
* [android.build-tools.install](#androidbuild-toolsinstall)
* [android.emulator.install](#androidemulatorinstall)
* [android.command-line-tools.install](#androidcommand-line-toolsinstall)
* [android.avd.list](#androidavdlist)
* [android.avd.profiles](#androidavdprofiles)
* [android.system-images.versions](#androidsystem-imagesversions)
* [android.avd.create](#androidavdcreate)
* [android.avd.port.available](#androidavdportavailable)
* [android.avd.port.first](#androidavdportfirst)
* [android.avd.start](#androidavdstart)
* [android.avd.stop](#androidavdstop)
* [android.avd.delete](#androidavddelete)
* [android.build-tools.versions](#androidbuild-toolsversions)
* [android.sdk-platform.versions](#androidsdk-platformversions)
* [android.sdk-platform.latest-version](#androidsdk-platformlatest-version)
* [android.build-tools.latest-version](#androidbuild-toolslatest-version)
* [android.device.wait](#androiddevicewait)
* [android.device.pull](#androiddevicepull)
* [android.device.push](#androiddevicepush)
* [android.logcat.clear](#androidlogcatclear)
* [android.logcat.once](#androidlogcatonce)
* [android.logcat.continuous](#androidlogcatcontinuous)
* [android.device.reboot](#androiddevicereboot)
* [android.device.first](#androiddevicefirst)
* [android.device.list](#androiddevicelist)
* [android.device.wait-for-path](#androiddevicewait-for-path)
* [android.device.screen.capture-once](#androiddevicescreencapture-once)
* [android.device.select-and-pull](#androiddeviceselect-and-pull)
* [android.device.bootloader.enter](#androiddevicebootloaderenter)
* [android.device.bootloader.unlock](#androiddevicebootloaderunlock)
* [android.device.verity.disable](#androiddeviceveritydisable)
* [android.device.partition.remount](#androiddevicepartitionremount)
* [android.device.build.fingerprint](#androiddevicebuildfingerprint)
* [android.device.build.date](#androiddevicebuilddate)
* [android.device.slot.suffix](#androiddeviceslotsuffix)
* [android.device.build.kernel-version](#androiddevicebuildkernel-version)
* [android.device.screen.capture-continuous](#androiddevicescreencapture-continuous)
* [android.device.partition.sha256](#androiddevicepartitionsha256)
* [android.wake.lock](#androidwakelock)
* [android.wake.unlock](#androidwakeunlock)
* [android.wake.list](#androidwakelist)
* [android.device.set-default](#androiddeviceset-default)
* [android.adb-server.start](#androidadb-serverstart)
* [android.adb-server.stop](#androidadb-serverstop)
* [android.adb-server.restart](#androidadb-serverrestart)
* [android.studio.install](#androidstudioinstall)

### android.sdk.directory

Write the SDK directory selected by Android Studio or the caller.

ANDROID_HOME wins, then ANDROID_SDK_ROOT, then Android Studio's default:
~/Library/Android/sdk on macOS and ~/Android/Sdk on Linux.

#### Example

```bash
ls "$(android.sdk.directory)/platforms"
```

_Function has no arguments._

#### Exit codes

* **0**: The directory was written.
* **64**: An argument was given, or ANDROID_HOME and ANDROID_SDK_ROOT name different SDKs.

#### Output on stdout

* The SDK directory, which may not exist yet.

#### Output on stderr

* A message when ANDROID_HOME and ANDROID_SDK_ROOT differ.

### android.cli.install

Install the official Android CLI without replacing a working copy on failure.

The CLI is downloaded to a temporary directory, started once to check its
version, and only then moved to ~/.local/bin/android.

#### Example

```bash
android.cli.install
android --version
```

#### Arguments

* **$1** (string): Optional complete Android CLI version, such as 1.0.16500706. Defaults to the latest.

#### Exit codes

* **0**: The CLI was installed and ~/.local/bin is on PATH.
* **64**: The version is not three dot-separated numbers.
* **69**: The Android SDK tools do not run on this OS and CPU (arm64 Linux), or the downloaded CLI does not start or has another version.
* **74**: The download or installation failed.

### android.sdk.install

Create and configure the selected SDK directory and Android CLI.

ANDROID_HOME is written to the Bash and Zsh startup files and the current process.

#### Example

```bash
android.sdk.install "${HOME}/Android/Sdk"
```

#### Arguments

* **$1** (string): Optional absolute SDK directory. Defaults to android.sdk.directory.
* **$2** (string): Optional complete Android CLI version. Defaults to the latest.

#### Exit codes

* **0**: The SDK directory and CLI are ready.
* **64**: The directory is not absolute or differs from ANDROID_HOME or ANDROID_SDK_ROOT.
* **69**: The Android SDK tools do not run on this OS and CPU, such as arm64 Linux.
* **74**: The directory could not be created or the CLI could not be installed.

#### Output on stderr

* A message when ANDROID_HOME or ANDROID_SDK_ROOT identifies a different SDK.

### android.platform-tools.install

Install Android Platform Tools and add adb and fastboot to PATH.

The SDK license is accepted automatically.

#### Example

```bash
android.platform-tools.install
adb devices
```

#### Arguments

* **$1** (string): Optional package revision, such as 36.0.0. Defaults to the latest stable one.

#### Exit codes

* **0**: adb and fastboot are installed and on PATH.
* **64**: The revision is malformed.
* **69**: The Android CLI is unavailable, or adb or fastboot is missing after installation.
* other The status of the Android CLI.

### android.sdk-platform.install

Install an Android SDK Platform and verify its android.jar file.

Since Android 16 QPR2, SDK Platforms have minor versions, such as 36.1 and
37.2, besides the API levels such as 36; both name the package.

#### Example

```bash
android.sdk-platform.install 35
```

#### Arguments

* **$1** (string): SDK Platform version: an API level such as 35, or a minor version such as 37.2.
* **$2** (string): Optional package revision. Defaults to the latest stable one.

#### Exit codes

* **0**: The platform is installed.
* **64**: The API level or revision is malformed.
* **69**: The Android CLI is unavailable, or android.jar is missing after installation.
* other The status of the Android CLI.

### android.build-tools.install

Install one stable Build Tools version and add its executables to PATH.

#### Example

```bash
android.build-tools.install 35.0.0
aapt2 version
```

#### Arguments

* **$1** (string): Optional Build Tools version, such as 35.0.0. Defaults to the latest stable one.
* **$2** (string): Optional package revision. Defaults to the version's latest revision.

#### Exit codes

* **0**: Build Tools are installed and on PATH.
* **64**: The version or revision is malformed.
* **69**: The Android CLI is unavailable, or aapt2 is missing after installation.
* other The status of the Android CLI.

### android.emulator.install

Install the Android Emulator into the selected SDK.

On Linux, the system libraries that the emulator and its bundled libraries
load, including libX11-xcb that it opens at run time, are installed first.
Current emulators need glibc 2.30 or later, so Ubuntu 18.04 returns 69.

#### Example

```bash
android.emulator.install
```

#### Arguments

* **$1** (string): Optional package revision. Defaults to the latest stable one.

#### Exit codes

* **0**: The emulator is installed and starts.
* **64**: The revision is malformed.
* **69**: The Android SDK tools do not run on this OS and CPU, such as arm64 Linux, or the emulator does not start.
* other The status of the package manager or the Android CLI.

#### Output on stderr

* A message when the installed emulator does not start.

### android.command-line-tools.install

Install SDK Command-line Tools and verify sdkmanager and avdmanager.

sdkmanager and avdmanager run on Java, so a JDK is installed with jdk.install
when neither JAVA_HOME nor PATH provides java.

#### Example

```bash
android.command-line-tools.install
avdmanager list device -c
```

#### Arguments

* **$1** (string): Optional package revision. Defaults to the latest stable one.

#### Exit codes

* **0**: sdkmanager and avdmanager are installed and on PATH.
* **64**: The revision is malformed.
* **69**: The Android CLI is unavailable, or a tool is missing after installation.
* other The status of the Android CLI or jdk.install.

### android.avd.list

List AVD names in the selected Android SDK environment.

#### Example

```bash
android.avd.list | grep -Fqx pixel_api35 || android.avd.create pixel_api35 35
```

_Function has no arguments._

#### Exit codes

* **0**: The names were written.
* **64**: An argument was given, or the SDK settings conflict.
* **69**: The emulator is not installed.
* other The status of emulator -list-avds.

#### Output on stdout

* One AVD name per line.

### android.avd.profiles

List hardware profiles available to avdmanager.

#### Example

```bash
android.avd.profiles | grep pixel
```

_Function has no arguments._

#### Exit codes

* **0**: The profiles were written.
* **64**: An argument was given, or the SDK settings conflict.
* **69**: Command-line Tools are not installed.
* other The status of avdmanager.

#### Output on stdout

* One profile ID per line, such as medium_phone or pixel_8.

### android.system-images.versions

List stable system images as API, tag, ABI, and revision values.

#### Example

```bash
android.system-images.versions 35 google_apis x86_64
# 35 google_apis x86_64 9
```

#### Arguments

* **$1** (string): Optional API level to keep, such as 35.
* **$2** (string): Optional tag to keep, such as google_apis.
* **$3** (string): Optional ABI to keep, such as arm64-v8a.

#### Exit codes

* **0**: The images were written.
* **64**: A filter is malformed, or the SDK settings conflict.
* **69**: The Android CLI is unavailable.
* other The status of the Android CLI.

#### Output on stdout

* Lines of API, tag, ABI, and revision separated by spaces.

### android.avd.create

Create one AVD from a stable Google APIs image without starting it.

The system image is installed first unless it is already installed. An
existing AVD with the same name is kept unless --replace is given, and then
it is backed up until the new one exists.

#### Example

```bash
android.avd.create pixel_api35 35 pixel_8
android.avd.create pixel_api35 35 pixel_8 google_apis arm64-v8a '' --replace
```

#### Options

* **--replace**

  Replace an existing AVD after keeping a recoverable backup; give it last.

#### Arguments

* **$1** (string): New AVD name: letters, digits, ., _, and -.
* **$2** (integer): Optional Android API level. Defaults to the newest available one.
* **$3** (string): Optional avdmanager profile. Defaults to medium_phone.
* **$4** (string): Optional image tag. Defaults to google_apis.
* **$5** (string): Optional image ABI. Defaults to the host CPU's ABI.
* **$6** (string): Optional image revision. Defaults to the installed one, or to the newest one when the image is not installed. An installed image is never changed, because other AVDs may use it.

#### Exit codes

* **0**: The AVD was created.
* **64**: An argument is malformed.
* **69**: Command-line Tools or the emulator is missing, no image matches, or the installed image has a different revision than the requested one.
* **73**: The AVD exists and --replace was not given, or avdmanager could not create it.
* **74**: The existing AVD could not be backed up or restored.
* other The status of the Android CLI or avdmanager.

### android.avd.port.available

Report whether an even emulator console port and its ADB port are both free.

#### Example

```bash
android.avd.port.available 5556 && android.avd.start pixel_api35 5556
```

#### Arguments

* **$1** (integer): Even console port from 5554 to 5682; the ADB port is the next number.

#### Exit codes

* **0**: Both ports are free.
* **1**: One of the ports is in use.
* **64**: The port is odd or out of range.
* **69**: Neither lsof nor ss is available.
* **74**: ss failed.

### android.avd.port.first

Write the first free emulator console port.

#### Example

```bash
port="$(android.avd.port.first)"
```

_Function has no arguments._

#### Exit codes

* **0**: A free port was written.
* **64**: An argument was given.
* **69**: Neither lsof nor ss is available.
* **75**: Every emulator port is in use.

#### Output on stdout

* An even port from 5554 to 5682.

### android.avd.start

Start one AVD and wait for Android to finish booting.

The function returns when sys.boot_completed is 1. The emulator keeps
running in the background after the function returns. When the boot times
out or the wait is interrupted, only the emulator that this call started is
stopped; the ADB server and other emulators keep running.

#### Example

```bash
serial="$(android.avd.start pixel_api35 '' 300 --headless)"
adb -s "${serial}" install app.apk
```

#### Arguments

* **$1** (string): Optional AVD name. Defaults to the only AVD.
* **$2** (integer): Optional console port. Defaults to the first free one.
* **$3** (integer): Optional boot timeout in seconds. Defaults to 180.
* **$4** (string): Optional --headless to run without a window and audio.

#### Exit codes

* **0**: Android finished booting.
* **1**: The port is in use.
* **64**: An argument is invalid, or no name was given and there is not exactly one AVD.
* **66**: No AVD has that name.
* **69**: The emulator or Platform Tools are not installed.
* **74**: A temporary log could not be created.
* **75**: The emulator exited or Android did not boot before the timeout.
* **130**: The wait was interrupted, and the started emulator was stopped.

#### Output on stdout

* The ADB serial, such as emulator-5554.

#### Output on stderr

* The emulator log when it exits or the boot times out.

### android.avd.stop

Stop the named AVD, or the only running AVD when no name is given.

Only the emulator that reports the AVD name is stopped; the ADB server and
other emulators keep running.

#### Example

```bash
android.avd.stop pixel_api35
```

#### Arguments

* **$1** (string): Optional AVD name. Defaults to the only running AVD.

#### Exit codes

* **0**: The emulator stopped.
* **64**: The name is malformed, or several AVDs match.
* **66**: No running emulator matches.
* **69**: Platform Tools are not installed.
* **74**: The clock could not be read.
* **75**: The emulator refused to stop or did not stop within 60 seconds.

### android.avd.delete

Delete one named AVD without changing other AVDs.

#### Example

```bash
android.avd.delete pixel_api35
```

#### Arguments

* **$1** (string): AVD name.

#### Exit codes

* **0**: The AVD was deleted.
* **64**: The name is malformed, or the argument count is not one.
* **66**: No AVD has that name.
* **69**: Command-line Tools are not installed.
* other The status of avdmanager.

### android.build-tools.versions

Write available stable Android Build Tools versions in ascending order.

Use Android CLI when available, otherwise use sdkmanager.

#### Example

```bash
android.build-tools.versions | tail -n 3
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **1**: No stable version was found.
* **64**: An argument was given.
* **69**: Python 3, or both android and sdkmanager, are unavailable.
* other The status of the SDK command that failed.

#### Output on stdout

* One version per line, oldest first.

### android.sdk-platform.versions

List the available stable Android SDK Platform versions.

Uses the Android CLI when it is on PATH, otherwise sdkmanager. Previews,
such as 38.0-beta1, extension platforms, such as 37.2-ext25, and code names
are left out. The versions are API levels, such as 36, or the minor
versions of newer platforms, such as 37.2.

#### Example

```bash
android.sdk-platform.versions | tail -n 3
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **1**: No stable version was found.
* **64**: An argument was given.
* **69**: Python 3, or both android and sdkmanager, are unavailable.
* other The status of the SDK command that failed.

#### Output on stdout

* One version per line, oldest first.

### android.sdk-platform.latest-version

Write the newest available stable Android SDK Platform version.

#### Example

```bash
android.sdk-platform.install "$(android.sdk-platform.latest-version)"
```

_Function has no arguments._

#### Exit codes

* **0**: The version was written.
* **1**: No stable version was found.
* **64**: An argument was given.
* other The status of android.sdk-platform.versions.

#### Output on stdout

* The newest version, such as 37.2.

### android.build-tools.latest-version

Write the newest available stable Android Build Tools version.

#### Example

```bash
sdkmanager "build-tools;$(android.build-tools.latest-version)"
```

_Function has no arguments._

#### Exit codes

* **0**: The version was written.
* **1**: No stable version was found.
* **64**: An argument was given.
* other The status of android.build-tools.versions.

#### Output on stdout

* The newest version, such as 35.0.0.

### android.device.wait

Wait for an ADB device to connect, optionally selected with --serial.

#### Example

```bash
android.device.wait --serial emulator-5554
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The device is connected.
* **64**: --serial is repeated or has no value.
* **69**: adb is unavailable.
* other The status of adb wait-for-device.

### android.device.pull

Copy files from an ADB device to the host.

#### Example

```bash
android.device.pull /sdcard/DCIM/Camera ./camera --serial emulator-5554
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Arguments

* **...** (string): Device paths followed by an optional host destination.

#### Exit codes

* **0**: The files were copied.
* **64**: No path was given.
* **69**: adb is unavailable.
* other The status of adb pull.

### android.device.push

Copy files from the host to an ADB device.

#### Example

```bash
android.device.push app-debug.apk /data/local/tmp/
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Arguments

* **...** (string): Host paths followed by the device destination.

#### Exit codes

* **0**: The files were copied.
* **64**: No path was given.
* **69**: adb is unavailable.
* other The status of adb push.

### android.logcat.clear

Clear the selected device log buffers.

#### Example

```bash
android.logcat.clear --serial emulator-5554
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The log buffers were cleared.
* **64**: --serial is repeated or has no value.
* **69**: adb is unavailable.
* other The status of adb logcat.

### android.logcat.once

Write the selected device log buffers once.

#### Example

```bash
android.logcat.once > device.log
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The log was written.
* **64**: --serial is repeated or has no value.
* **69**: adb is unavailable.
* other The status of adb logcat.

#### Output on stdout

* The current log buffers.

### android.logcat.continuous

Stream logs from the selected device.

#### Example

```bash
android.logcat.continuous | grep -i crash
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: adb logcat ended successfully.
* **64**: --serial is repeated or has no value.
* **69**: adb is unavailable.
* other The status of adb logcat.

#### Output on stdout

* The device log, streamed until interrupted.

### android.device.reboot

Reboot the selected device.

The function returns after the device has disconnected and connected again.

#### Example

```bash
android.device.reboot 120 --serial emulator-5554
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Arguments

* **$1** (integer): Optional seconds to wait for the device to come back. Defaults to 60.

#### Exit codes

* **0**: The device rebooted and reconnected.
* **64**: The arguments are invalid.
* **69**: adb is unavailable.
* **74**: The clock or sleep failed.
* **75**: The device did not reconnect in time.
* other The status of adb reboot.

### android.device.first

Write the first connected ADB device serial.

#### Example

```bash
serial="$(android.device.first)"
```

_Function has no arguments._

#### Exit codes

* **0**: The serial was written.
* **1**: No device is connected.
* **64**: An argument was given.
* **69**: adb is unavailable.
* other The status of adb devices.

#### Output on stdout

* The serial of the first connected device.

### android.device.list

List connected ADB device serials.

#### Example

```bash
android.device.list
```

_Function has no arguments._

#### Exit codes

* **0**: The serials were written; there may be none.
* **64**: An argument was given.
* **69**: adb is unavailable.
* other The status of adb devices.

#### Output on stdout

* One serial per line for devices in the device state.

### android.device.wait-for-path

Wait up to TIMEOUT_SECONDS for a path on the device; return 75 on timeout.

#### Example

```bash
android.device.wait-for-path /sdcard/Download/report.json 60
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Arguments

* **$1** (string): Path on the device.
* **$2** (integer): Optional seconds to wait. Defaults to 30.

#### Exit codes

* **0**: The path exists.
* **64**: The arguments are invalid.
* **74**: The clock or sleep failed.
* **75**: The path did not appear in time.

### android.device.screen.capture-once

Save one screenshot atomically and print its path.

#### Example

```bash
android.device.screen.capture-once ./screen.png --serial emulator-5554
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Arguments

* **$1** (string): Optional output PNG file. Defaults to ${WORK_DIR:-.}/STAMP/STAMP-adb-image.png.

#### Exit codes

* **0**: The screenshot was saved.
* **64**: The arguments are invalid.
* **74**: The file could not be written.
* **75**: The device returned no image.

#### Output on stdout

* The path of the saved screenshot.

### android.device.select-and-pull

Select one requested device path and pull it to the host.

#### Example

```bash
android.device.select-and-pull /sdcard/Download /sdcard/DCIM --output-directory ./device
```

#### Options

* **--output-directory \<DIRECTORY\>**

  Host directory to copy to. Defaults to the current directory.

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Arguments

* **...** (string): Device paths to choose from.

#### Exit codes

* **0**: The selected path was copied.
* **64**: No path was given or an option has no value.
* **74**: The output directory could not be created.
* other The status of the prompt or of adb pull.

### android.device.bootloader.enter

Reboot the selected device into its bootloader.

#### Example

```bash
  android.device.bootloader.enter --serial 0123456789ABCDEF
shellcheck disable=SC2329
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The device is rebooting into its bootloader.
* **64**: The arguments are invalid.
* **69**: adb is unavailable.
* other The status of adb reboot.

### android.device.bootloader.unlock

Request bootloader unlocking and wait for the device to reconnect.

The unlock must be confirmed on the device. Unlocking erases user data. A
device that stays in fastboot afterwards is rebooted.

#### Example

```bash
android.device.bootloader.unlock --serial 0123456789ABCDEF
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The bootloader was unlocked and ADB reconnected.
* **64**: The arguments are invalid.
* **69**: fastboot or adb is unavailable.
* **74**: The clock or sleep failed.
* **75**: The device did not reach fastboot or ADB in time.
* other The status of the adb or fastboot command that failed.

### android.device.verity.disable

Disable dm-verity on a rooted device, reboot it, and wait until ADB reconnects.

#### Example

```bash
android.device.verity.disable && android.device.partition.remount
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: dm-verity is disabled and ADB reconnected.
* **64**: The arguments are invalid.
* **74**: sleep failed.
* **75**: The device did not reconnect in time.
* other The status of the adb command that failed.

### android.device.partition.remount

Make the system partitions of a rooted device writable.

adb root and adb remount run first, and the root file system is then
remounted read-write.

#### Example

```bash
android.device.partition.remount --serial emulator-5554
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The partitions are writable.
* **64**: The arguments are invalid.
* **75**: The device did not reconnect in time.
* other The status of the adb command that failed.

### android.device.build.fingerprint

Write the selected device build fingerprint.

#### Example

```bash
android.device.build.fingerprint
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The value was written.
* **64**: --serial is repeated or has no value.
* **69**: adb is unavailable.
* other The status of adb shell.

#### Output on stdout

* The value of ro.build.fingerprint.

### android.device.build.date

Write the selected device build timestamp as Unix seconds.

#### Example

```bash
date -d "@$(android.device.build.date)"
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The value was written.
* **64**: --serial is repeated or has no value.
* **69**: adb is unavailable.
* other The status of adb shell.

#### Output on stdout

* The value of ro.build.date.utc.

### android.device.slot.suffix

Write the selected device active slot suffix.

#### Example

```bash
android.device.slot.suffix
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The value was written.
* **64**: --serial is repeated or has no value.
* **69**: adb is unavailable.
* other The status of adb shell.

#### Output on stdout

* The value of ro.boot.slot_suffix, such as _a; empty on devices without slots.

### android.device.build.kernel-version

Write the selected device kernel release.

#### Example

```bash
android.device.build.kernel-version
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The value was written.
* **64**: --serial is repeated or has no value.
* **69**: adb is unavailable.
* other The status of adb shell.

#### Output on stdout

* The output of uname -r on the device.

### android.device.screen.capture-continuous

Save repeated screenshots; MAX_COUNT of zero runs until interrupted.

#### Example

```bash
android.device.screen.capture-continuous ./frames 0.5 20
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Arguments

* **$1** (string): Optional output directory. Defaults to ./screencap-loop.
* **$2** (number): Optional seconds between screenshots. Defaults to 1.
* **$3** (integer): Optional number of screenshots; 0 runs until interrupted. Defaults to 0.

#### Exit codes

* **0**: The requested screenshots were saved.
* **64**: The arguments are invalid.
* **74**: The directory could not be created or sleep failed.
* other The status of android.device.screen.capture-once.

#### Output on stdout

* The path of each saved screenshot.

### android.device.partition.sha256

Write a device partition SHA-256 checksum.

#### Example

```bash
android.device.partition.sha256 /dev/block/by-name/boot_a
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Arguments

* **$1** (string): Partition path below /dev/block.

#### Exit codes

* **0**: The checksum was written.
* **64**: The path or options are invalid.
* **69**: adb is unavailable.
* other The status of adb shell.

#### Output on stdout

* The output of sha256sum on the device.

### android.wake.lock

Hold a kernel wake lock using a tag, defaulting to debug.

The device must allow adb root.

#### Example

```bash
android.wake.lock benchmark
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Arguments

* **$1** (string): Optional wake lock tag. Defaults to debug.

#### Exit codes

* **0**: The wake lock is held.
* **64**: The arguments are invalid.
* **69**: adb root is unavailable or /sys/power/wake_lock is not writable.
* other The status of the adb command that failed.

### android.wake.unlock

Release a kernel wake lock using the same tag.

The device must allow adb root.

#### Example

```bash
android.wake.unlock benchmark
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Arguments

* **$1** (string): Optional wake lock tag. Defaults to debug.

#### Exit codes

* **0**: The wake lock was released.
* **64**: The arguments are invalid.
* **69**: adb root is unavailable or /sys/power/wake_unlock is not writable.
* other The status of the adb command that failed.

### android.wake.list

Print active kernel wake locks.

#### Example

```bash
android.wake.list
```

#### Options

* **--serial \<SERIAL\>**

  Device serial. ADB chooses the device when omitted.

#### Exit codes

* **0**: The tags were written.
* **64**: The arguments are invalid.
* **69**: adb root is unavailable or /sys/power/wake_lock is not readable.
* other The status of the adb command that failed.

#### Output on stdout

* The active wake lock tags.

### android.device.set-default

Set the default ADB device for later calls in the current shell by exporting ANDROID_SERIAL.

#### Example

```bash
android.device.set-default "$(android.device.first)"
```

#### Arguments

* **$1** (string): Device serial.

#### Variables set

* **ANDROID_SERIAL** (is): exported in the current shell.

#### Exit codes

* **0**: The variable was set.
* **64**: The argument is not one valid serial.

### android.adb-server.start

Start the host ADB server.

#### Example

```bash
android.adb-server.start
```

_Function has no arguments._

#### Exit codes

* **0**: The server is running.
* **64**: An argument was given.
* **69**: adb is unavailable.
* other The status of adb start-server.

### android.adb-server.stop

Stop the host ADB server.

#### Example

```bash
android.adb-server.stop
```

_Function has no arguments._

#### Exit codes

* **0**: The server stopped.
* **64**: An argument was given.
* **69**: adb is unavailable.
* other The status of adb kill-server.

### android.adb-server.restart

Stop and then start the host ADB server.

#### Example

```bash
android.adb-server.restart
```

_Function has no arguments._

#### Exit codes

* **0**: The server was restarted.
* **64**: An argument was given.
* **69**: adb is unavailable.
* other The status of adb.

### android.studio.install

Install Android Studio with Homebrew on macOS.

#### Example

```bash
android.studio.install
```

#### Arguments

* **$1** (string): Optional package version. Only the current Homebrew cask release is available.

#### Exit codes

* **0**: Android Studio is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

