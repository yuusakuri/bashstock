# ios

iOS app builds, tests, runs, archives, and uploads.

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
* **$2** (string): Optional simulator name. Defaults to IOS_SIMULATOR, then to the first iPhone of the newest iOS runtime.

#### Exit codes

* **0**: The tests passed.
* **64**: The argument count is invalid, or the folder has no single workspace or project.
* **69**: The system is not macOS, a tool is unavailable, or no iPhone simulator is available.
* other The status of xcodebuild.

### ios.simulator.run

Build a scheme, then install and launch its app on an iOS Simulator.

The simulator boots and its window opens when it is not running yet.

#### Example

```bash
ios.simulator.run MyApp
ios.simulator.run MyApp 'iPhone 17'
```

#### Arguments

* **$1** (string): Scheme.
* **$2** (string): Optional simulator name. Defaults to IOS_SIMULATOR, then to the first iPhone of the newest iOS runtime.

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
```

#### Arguments

* **$1** (string): Scheme.
* **$2** (string): Device name or identifier, as ios.device.list shows.

#### Exit codes

* **0**: The app was installed.
* **64**: The argument count is invalid, or the folder has no single workspace or project.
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
* **$2** (string): Device name or identifier, as ios.device.list shows.

#### Exit codes

* **0**: The app was launched.
* **64**: The argument count is invalid, or the folder has no single workspace or project.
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

