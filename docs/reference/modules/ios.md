# ios

iOS app builds, tests, runs, archives, uploads, and simulator runtimes.

## Overview

The functions wrap xcodebuild, simctl, devicectl, and altool for the project in the current folder.

## Index

* [ios.schemes](#iosschemes)
* [ios.build](#iosbuild)
* [ios.test](#iostest)
* [ios.simulator.run](#iossimulatorrun)
* [ios.device.list](#iosdevicelist)
* [ios.device.install](#iosdeviceinstall)
* [ios.device.run](#iosdevicerun)
* [ios.archive](#iosarchive)
* [ios.export](#iosexport)
* [ios.upload](#iosupload)
* [ios.simulator.container](#iossimulatorcontainer)
* [ios.simulator.pull](#iossimulatorpull)
* [ios.simulator.push](#iossimulatorpush)
* [ios.simulator.screenshot](#iossimulatorscreenshot)
* [ios.simulator.open-url](#iossimulatoropen-url)
* [ios.simulator.logs](#iossimulatorlogs)
* [ios.device.files](#iosdevicefiles)
* [ios.device.pull](#iosdevicepull)
* [ios.device.push](#iosdevicepush)
* [ios.simulator.install](#iossimulatorinstall)

### ios.schemes

List the schemes, targets, and configurations of the project in the current folder.

#### Example

```bash
ios.schemes
```

_Function has no arguments._

#### Exit codes

* **0**: The list was written.
* **64**: An argument was given, or the folder has no single workspace or project.
* **69**: The system is not macOS, or xcodebuild or xcrun is unavailable.
* other The status of xcodebuild.

#### Output on stdout

* The output of xcodebuild -list.

### ios.build

Build a scheme for the iOS Simulator.

The products go to build/DerivedData, or IOS_DERIVED_DATA, below the
current folder, so the other ios functions find them. The output goes
through xcbeautify when it is installed.

#### Example

```bash
ios.build MyApp
ios.build MyApp Release
```

#### Arguments

* **$1** (string): Scheme.
* **$2** (string): Optional configuration. Defaults to Debug.

#### Exit codes

* **0**: The build succeeded.
* **64**: The argument count is invalid, or the folder has no single workspace or project.
* **69**: The system is not macOS, or xcodebuild or xcrun is unavailable.
* other The status of xcodebuild.

### ios.test

Run the tests of a scheme on an iOS Simulator.

#### Example

```bash
ios.test MyApp
ios.test MyApp 'iPhone 17'
```

#### Arguments

* **$1** (string): Scheme.
* **$2** (string): Optional simulator name or identifier. Defaults to IOS_SIMULATOR, then to the first iPhone of the newest iOS runtime.

#### Exit codes

* **0**: The tests passed.
* **64**: The argument count is invalid, or the folder has no single workspace or project.
* **69**: The system is not macOS, a tool is unavailable, or no iPhone simulator is available.
* other The status of xcodebuild.

### ios.simulator.run

Build a scheme, then install and launch its app on an iOS Simulator.

The simulator boots and its window opens when it is not running yet, and
the app is installed once the simulator is ready.

#### Example

```bash
ios.simulator.run MyApp
ios.simulator.run MyApp 'iPhone 17'
```

#### Arguments

* **$1** (string): Scheme.
* **$2** (string): Optional simulator name or identifier. Defaults to IOS_SIMULATOR, then to the first iPhone of the newest iOS runtime.

#### Exit codes

* **0**: The app was launched.
* **64**: The argument count is invalid, or the folder has no single workspace or project.
* **69**: The system is not macOS, a tool is unavailable, or no iPhone simulator is available.
* **74**: The scheme builds no app.
* other The status of xcodebuild or simctl.

### ios.device.list

List the devices that Xcode can install apps on, with their names and identifiers.

#### Example

```bash
ios.device.list
```

_Function has no arguments._

#### Exit codes

* **0**: The list was written.
* **64**: An argument was given.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of devicectl.

#### Output on stdout

* The output of devicectl list devices.

### ios.device.install

Build a scheme for a device and install its app there.

The build may update provisioning profiles through the signed-in Apple
Account in Xcode.

#### Example

```bash
ios.device.install MyApp "Alex's iPhone"
IOS_DEVICE="Alex's iPhone" ios.device.install MyApp
```

#### Arguments

* **$1** (string): Scheme.
* **$2** (string): Optional device name or identifier, as ios.device.list shows. Defaults to IOS_DEVICE.

#### Exit codes

* **0**: The app was installed.
* **64**: The argument count is invalid, no device is given, or the folder has no single workspace or project.
* **69**: The system is not macOS, or xcodebuild or xcrun is unavailable.
* **74**: The scheme builds no app.
* other The status of xcodebuild or devicectl.

#### Output on stdout

* The bundle identifier of the installed app.

### ios.device.run

Build a scheme for a device, install its app, and launch it.

#### Example

```bash
ios.device.run MyApp "Alex's iPhone"
```

#### Arguments

* **$1** (string): Scheme.
* **$2** (string): Optional device name or identifier, as ios.device.list shows. Defaults to IOS_DEVICE.

#### Exit codes

* **0**: The app was launched.
* **64**: The argument count is invalid, no device is given, or the folder has no single workspace or project.
* **69**: The system is not macOS, or xcodebuild or xcrun is unavailable.
* **74**: The scheme builds no app.
* other The status of xcodebuild or devicectl.

### ios.archive

Build a Release archive of a scheme for distribution.

#### Example

```bash
ios.archive MyApp
```

#### Arguments

* **$1** (string): Scheme.
* **$2** (string): Optional archive path. Defaults to build/SCHEME.xcarchive.

#### Exit codes

* **0**: The archive was written.
* **64**: The argument count is invalid, or the folder has no single workspace or project.
* **69**: The system is not macOS, or xcodebuild or xcrun is unavailable.
* other The status of xcodebuild.

### ios.export

Export an archive as an IPA with an export options property list.

The method in the options, such as app-store-connect or ad-hoc, decides the
signing. With destination upload in the options, the export also uploads the
build to App Store Connect.

#### Example

```bash
ios.export build/MyApp.xcarchive ExportOptions.plist
```

#### Arguments

* **$1** (string): Archive path, as ios.archive writes it.
* **$2** (string): ExportOptions.plist path.
* **$3** (string): Optional output folder. Defaults to build/export.

#### Exit codes

* **0**: The export succeeded.
* **64**: The argument count is invalid.
* **66**: The archive or the options file does not exist.
* **69**: The system is not macOS, or xcodebuild is unavailable.
* other The status of xcodebuild.

### ios.upload

Upload an IPA to App Store Connect with an App Store Connect API key.

ASC_KEY_ID and ASC_ISSUER_ID name the key, and its AuthKey_ID.p8 file goes
to ~/.appstoreconnect/private_keys, where altool looks for it.

#### Example

```bash
ASC_KEY_ID=ABC123DEF4 ASC_ISSUER_ID=00000000-0000-0000-0000-000000000000 ios.upload build/export/MyApp.ipa
```

#### Arguments

* **$1** (string): IPA path, as ios.export writes it.

#### Exit codes

* **0**: The upload succeeded.
* **64**: The argument count is invalid, or ASC_KEY_ID or ASC_ISSUER_ID is not set.
* **66**: The IPA does not exist.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of altool.

### ios.simulator.container

Write the data folder of an app on the simulator, which the Mac can open directly.

This is the simulator's counterpart of adb shell: cd to the folder, or open
it in Finder, to see the app's Documents, Library, and tmp.

#### Example

```bash
cd "$(ios.simulator.container com.example.MyApp)"
open "$(ios.simulator.container com.example.MyApp)"
```

#### Arguments

* **$1** (string): Bundle identifier, such as com.example.MyApp.

#### Exit codes

* **0**: The path was written.
* **64**: The argument count is invalid.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of simctl, such as when the app is not installed.

#### Output on stdout

* The path of the app's data folder on the Mac.

### ios.simulator.pull

Copy a file or folder from an app's data folder on the simulator to the Mac, like adb pull.

#### Example

```bash
ios.simulator.pull com.example.MyApp Documents/app.sqlite
```

#### Arguments

* **$1** (string): Bundle identifier.
* **$2** (string): Path inside the app's data folder, such as Documents/app.sqlite.
* **$3** (string): Optional destination on the Mac. Defaults to the current folder.

#### Exit codes

* **0**: The copy was made.
* **64**: The argument count is invalid.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of simctl or cp.

### ios.simulator.push

Copy a file or folder from the Mac into an app's data folder on the simulator, like adb push.

#### Example

```bash
ios.simulator.push com.example.MyApp ./seed.sqlite Documents/app.sqlite
```

#### Arguments

* **$1** (string): Bundle identifier.
* **$2** (string): File or folder on the Mac.
* **$3** (string): Destination inside the app's data folder, such as Documents/.

#### Exit codes

* **0**: The copy was made.
* **64**: The argument count is invalid.
* **66**: The source does not exist.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of simctl or cp.

### ios.simulator.screenshot

Save a screenshot of the simulator, like adb exec-out screencap.

#### Example

```bash
ios.simulator.screenshot
ios.simulator.screenshot home.png
```

#### Arguments

* **$1** (string): Optional PNG path. Defaults to simulator-DATE-TIME.png in the current folder.

#### Exit codes

* **0**: The screenshot was saved.
* **64**: The argument count is invalid.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of simctl.

#### Output on stdout

* The path of the screenshot.

### ios.simulator.open-url

Open a URL or a deep link on the simulator, like adb shell am start -d.

#### Example

```bash
ios.simulator.open-url myapp://item/42
```

#### Arguments

* **$1** (string): URL, such as https://example.com or myapp://item/42.

#### Exit codes

* **0**: The URL was opened.
* **64**: The argument count is invalid.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of simctl.

### ios.simulator.logs

Stream the log of the simulator, like adb logcat, optionally only from one process.

#### Example

```bash
ios.simulator.logs MyApp
```

#### Arguments

* **$1** (string): Optional process name, such as MyApp.

#### Exit codes

* **0**: The stream ended.
* **64**: The argument count is invalid.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of log.

#### Output on stdout

* The log lines until interrupted.

### ios.device.files

List the files in an app's data folder on a device, like adb shell ls.

#### Example

```bash
ios.device.files com.example.MyApp "Alex's iPhone"
```

#### Arguments

* **$1** (string): Bundle identifier.
* **$2** (string): Optional device name or identifier. Defaults to IOS_DEVICE.

#### Exit codes

* **0**: The list was written.
* **64**: The argument count is invalid, or no device is given.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of devicectl.

#### Output on stdout

* The files of the app's data folder.

### ios.device.pull

Copy a file from an app's data folder on a device to the Mac, like adb pull.

The device is IOS_DEVICE. Only apps built for development, such as through
ios.device.install, share their data this way.

#### Example

```bash
IOS_DEVICE="Alex's iPhone" ios.device.pull com.example.MyApp Documents/app.sqlite
```

#### Arguments

* **$1** (string): Bundle identifier.
* **$2** (string): Path inside the app's data folder, such as Documents/app.sqlite.
* **$3** (string): Optional destination on the Mac. Defaults to the file name in the current folder.

#### Exit codes

* **0**: The copy was made.
* **64**: The argument count is invalid, or IOS_DEVICE is not set.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of devicectl.

### ios.device.push

Copy a file from the Mac into an app's data folder on a device, like adb push.

The device is IOS_DEVICE.

#### Example

```bash
IOS_DEVICE="Alex's iPhone" ios.device.push com.example.MyApp ./seed.sqlite Documents/app.sqlite
```

#### Arguments

* **$1** (string): Bundle identifier.
* **$2** (string): File on the Mac.
* **$3** (string): Destination inside the app's data folder, such as Documents/app.sqlite.

#### Exit codes

* **0**: The copy was made.
* **64**: The argument count is invalid, or IOS_DEVICE is not set.
* **66**: The source does not exist.
* **69**: The system is not macOS, or xcrun is unavailable.
* other The status of devicectl.

### ios.simulator.install

Install the iOS Simulator runtime of the selected Xcode when no iOS runtime is available.

The runtime is a download of several gigabytes. An available iOS runtime is
left unchanged, so running it again downloads nothing; one that the selected
Xcode cannot use does not count.

#### Example

```bash
xcode.install && ios.simulator.install
```

_Function has no arguments._

#### Exit codes

* **0**: An iOS Simulator runtime is installed.
* **64**: An argument was given.
* **69**: The system is not macOS, or xcrun or xcodebuild is unavailable.
* other The status of xcodebuild.

