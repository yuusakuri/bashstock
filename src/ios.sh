#!/usr/bin/env bash
# @file ios
# @brief iOS app builds, tests, runs, archives, uploads, and simulator runtimes.
# @description The functions wrap xcodebuild, simctl, devicectl, and altool for the project in the current folder.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Write the xcodebuild arguments that select the workspace or project, one per line.
#
# IOS_PROJECT names a .xcworkspace or .xcodeproj. Otherwise the current folder
# must hold exactly one workspace, or no workspace and exactly one project.
# @internal
_ios.project-options() {
  local path='' workspaces=() projects=()
  if [[ -n "${IOS_PROJECT:-}" ]]; then
    path="${IOS_PROJECT%/}"
  else
    for path in *.xcworkspace; do [[ ! -d "${path}" ]] || workspaces+=("${path}"); done
    for path in *.xcodeproj; do [[ ! -d "${path}" ]] || projects+=("${path}"); done
    if [[ "${#workspaces[@]}" -eq 1 ]]; then
      path="${workspaces[0]}"
    elif [[ "${#workspaces[@]}" -eq 0 && "${#projects[@]}" -eq 1 ]]; then
      path="${projects[0]}"
    else
      _console.write-error 'Run this in the folder with one .xcworkspace or .xcodeproj, or set IOS_PROJECT to one.'
      return 64
    fi
  fi
  case "${path}" in
    *.xcworkspace) printf '%s\n%s\n' -workspace "${path}" ;;
    *.xcodeproj) printf '%s\n%s\n' -project "${path}" ;;
    *) _console.write-error "IOS_PROJECT is not a .xcworkspace or .xcodeproj: ${path}"; return 64 ;;
  esac
}

# @description Require macOS, xcodebuild, and xcrun, and read the project arguments into ios_project.
# @internal
_ios.prepare() {
  _package.require-platform darwin || return "$?"
  shell.command.require xcodebuild || return "$?"
  shell.command.require xcrun || return "$?"
  local line=''
  ios_project=()
  while IFS= read -r line; do
    ios_project+=("${line}")
  done < <(_ios.project-options) || true
  [[ "${#ios_project[@]}" -eq 2 ]] || return 64
}

# @description Run xcodebuild, through xcbeautify when it is installed, and return the status of xcodebuild.
# @internal
_ios.xcodebuild() {
  if command -v xcbeautify >/dev/null 2>&1; then
    # The formatter's own status does not change the result of the build.
    xcodebuild "$@" | xcbeautify
    return "${PIPESTATUS[0]}"
  else
    xcodebuild "$@"
  fi
}

# @description Write the folder where the functions keep build products, below the current folder.
# @internal
_ios.derived-data() {
  printf '%s\n' "${IOS_DERIVED_DATA:-build/DerivedData}"
}

# @description Write the identifier of the simulator to use, from a name or identifier, IOS_SIMULATOR, or the first iPhone of the newest available iOS runtime.
#
# A name is looked up in the newest iOS runtime that has it, so the same name
# in an older runtime is not taken.
# @internal
# @arg $1 string Optional simulator name or identifier.
_ios.simulator.udid() {
  [[ "$#" -le 1 ]] || return 64
  local wanted="${1:-${IOS_SIMULATOR:-}}"
  xcrun simctl list devices available -j | _python.run-json 69 '
import re, sys
wanted = sys.argv[1]
def version(runtime):
    return [int(part) for part in re.findall(r"\d+", runtime.rsplit(".", 1)[-1])]
runtimes = sorted((key for key in data["devices"] if ".SimRuntime.iOS-" in key), key=version)
for runtime in reversed(runtimes):
    for device in data["devices"][runtime]:
        name = device.get("name", "")
        if (wanted and wanted in (name, device.get("udid"))) or (not wanted and name.startswith("iPhone")):
            print(device["udid"])
            raise SystemExit(0)
raise SystemExit(1)
' "${wanted}" || {
    if [[ -n "${wanted}" ]]; then
      _console.write-error "No available iOS simulator is named ${wanted}."
    else
      _console.write-error 'No iPhone simulator is available; install one with ios.simulator.install, or set IOS_SIMULATOR.'
    fi
    return 69
  }
}

# @description Write the device to use: the argument, or IOS_DEVICE.
# @internal
_ios.device.name() {
  [[ "$#" -le 1 ]] || return 64
  local device="${1:-${IOS_DEVICE:-}}"
  if [[ -z "${device}" ]]; then
    _console.write-error 'Name the device, or set IOS_DEVICE; ios.device.list shows the names.'
    return 64
  fi
  printf '%s\n' "${device}"
}

# @description Write the simulator for the file, screenshot, URL, and log functions: IOS_SIMULATOR, or the booted one.
# @internal
_ios.simulator.target() {
  printf '%s\n' "${IOS_SIMULATOR:-booted}"
}

# @description Write the xcodebuild destination of a device given by name or by identifier.
# @internal
_ios.device.destination() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  if ( [[ "$1" =~ ^[0-9A-Fa-f-]{20,}$ ]] ); then
    printf 'id=%s\n' "$1"
  else
    printf 'platform=iOS,name=%s\n' "$1"
  fi
}

# @description Write the path of the built app and its bundle identifier, separated by a tab.
# @internal
# @arg $1 string Scheme.
# @arg $2 string Configuration.
# @arg $3 string xcodebuild destination.
_ios.app-settings() {
  [[ "$#" -eq 3 ]] || return 64
  xcodebuild "${ios_project[@]}" -scheme "$1" -configuration "$2" -destination "$3" \
    -derivedDataPath "$(_ios.derived-data)" -showBuildSettings -json 2>/dev/null |
    _python.run-json 74 '
for target in data:
    settings = target.get("buildSettings", {})
    if settings.get("WRAPPER_EXTENSION") == "app":
        print(settings["TARGET_BUILD_DIR"] + "/" + settings["FULL_PRODUCT_NAME"] + "\t" + settings["PRODUCT_BUNDLE_IDENTIFIER"])
        raise SystemExit(0)
raise SystemExit(1)
' || {
    _console.write-error "The scheme $1 builds no app."
    return 74
  }
}

# @description List the schemes, targets, and configurations of the project in the current folder.
#
# @noargs
# @stdout The output of xcodebuild -list.
# @exitcode 0 The list was written.
# @exitcode 64 An argument was given, or the folder has no single workspace or project.
# @exitcode 69 The system is not macOS, or xcodebuild or xcrun is unavailable.
# @exitcode other The status of xcodebuild.
# @example
#   ios.schemes
ios.schemes() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local ios_project=()
  _ios.prepare || return "$?"
  xcodebuild "${ios_project[@]}" -list
}

# @description Build a scheme for the iOS Simulator.
#
# The products go to build/DerivedData, or IOS_DERIVED_DATA, below the
# current folder, so the other ios functions find them. The output goes
# through xcbeautify when it is installed.
#
# @arg $1 string Scheme.
# @arg $2 string Optional configuration. Defaults to Debug.
# @exitcode 0 The build succeeded.
# @exitcode 64 The argument count is invalid, or the folder has no single workspace or project.
# @exitcode 69 The system is not macOS, or xcodebuild or xcrun is unavailable.
# @exitcode other The status of xcodebuild.
# @example
#   ios.build MyApp
#   ios.build MyApp Release
ios.build() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || { _arg.invalid; return 64; }
  local ios_project=()
  _ios.prepare || return "$?"
  _ios.xcodebuild "${ios_project[@]}" -scheme "$1" -configuration "${2:-Debug}" \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath "$(_ios.derived-data)" build
}

# @description Run the tests of a scheme on an iOS Simulator.
#
# @arg $1 string Scheme.
# @arg $2 string Optional simulator name or identifier. Defaults to IOS_SIMULATOR, then to the first iPhone of the newest iOS runtime.
# @exitcode 0 The tests passed.
# @exitcode 64 The argument count is invalid, or the folder has no single workspace or project.
# @exitcode 69 The system is not macOS, a tool is unavailable, or no iPhone simulator is available.
# @exitcode other The status of xcodebuild.
# @example
#   ios.test MyApp
#   ios.test MyApp 'iPhone 17'
ios.test() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || { _arg.invalid; return 64; }
  local ios_project=() udid=''
  _ios.prepare || return "$?"
  udid="$(_ios.simulator.udid "${2:-}")" || return "$?"
  _ios.xcodebuild "${ios_project[@]}" -scheme "$1" -destination "platform=iOS Simulator,id=${udid}" \
    -derivedDataPath "$(_ios.derived-data)" test
}

# @description Build a scheme, then install and launch its app on an iOS Simulator.
#
# The simulator boots and its window opens when it is not running yet, and
# the app is installed once the simulator is ready.
#
# @arg $1 string Scheme.
# @arg $2 string Optional simulator name or identifier. Defaults to IOS_SIMULATOR, then to the first iPhone of the newest iOS runtime.
# @exitcode 0 The app was launched.
# @exitcode 64 The argument count is invalid, or the folder has no single workspace or project.
# @exitcode 69 The system is not macOS, a tool is unavailable, or no iPhone simulator is available.
# @exitcode 74 The scheme builds no app.
# @exitcode other The status of xcodebuild or simctl.
# @example
#   ios.simulator.run MyApp
#   ios.simulator.run MyApp 'iPhone 17'
ios.simulator.run() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || { _arg.invalid; return 64; }
  local ios_project=() udid='' destination='' settings=''
  _ios.prepare || return "$?"
  udid="$(_ios.simulator.udid "${2:-}")" || return "$?"
  destination="platform=iOS Simulator,id=${udid}"
  _ios.xcodebuild "${ios_project[@]}" -scheme "$1" -configuration Debug -destination "${destination}" \
    -derivedDataPath "$(_ios.derived-data)" build || return "$?"
  settings="$(_ios.app-settings "$1" Debug "${destination}")" || return "$?"
  # bootstatus -b boots the simulator when needed and waits until it is ready.
  xcrun simctl bootstatus "${udid}" -b >/dev/null || return "$?"
  open -a Simulator >/dev/null 2>&1 || true
  xcrun simctl install "${udid}" "${settings%%$'\t'*}" || return "$?"
  xcrun simctl launch "${udid}" "${settings#*$'\t'}"
}

# @description List the devices that Xcode can install apps on, with their names and identifiers.
#
# @noargs
# @stdout The output of devicectl list devices.
# @exitcode 0 The list was written.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of devicectl.
# @example
#   ios.device.list
ios.device.list() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require xcrun || return "$?"
  xcrun devicectl list devices
}

# @description Build a scheme for a device and install its app there.
#
# The build may update provisioning profiles through the signed-in Apple
# Account in Xcode.
#
# @arg $1 string Scheme.
# @arg $2 string Optional device name or identifier, as ios.device.list shows. Defaults to IOS_DEVICE.
# @stdout The bundle identifier of the installed app.
# @exitcode 0 The app was installed.
# @exitcode 64 The argument count is invalid, no device is given, or the folder has no single workspace or project.
# @exitcode 69 The system is not macOS, or xcodebuild or xcrun is unavailable.
# @exitcode 74 The scheme builds no app.
# @exitcode other The status of xcodebuild or devicectl.
# @example
#   ios.device.install MyApp "Alex's iPhone"
#   IOS_DEVICE="Alex's iPhone" ios.device.install MyApp
ios.device.install() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || { _arg.invalid; return 64; }
  local ios_project=() device='' destination='' settings=''
  device="$(_ios.device.name "${2:-}")" || return "$?"
  _ios.prepare || return "$?"
  destination="$(_ios.device.destination "${device}")"
  _ios.xcodebuild "${ios_project[@]}" -scheme "$1" -configuration Debug -destination "${destination}" \
    -derivedDataPath "$(_ios.derived-data)" -allowProvisioningUpdates build >&2 || return "$?"
  settings="$(_ios.app-settings "$1" Debug "${destination}")" || return "$?"
  xcrun devicectl device install app --device "${device}" "${settings%%$'\t'*}" >&2 || return "$?"
  printf '%s\n' "${settings#*$'\t'}"
}

# @description Build a scheme for a device, install its app, and launch it.
#
# @arg $1 string Scheme.
# @arg $2 string Optional device name or identifier, as ios.device.list shows. Defaults to IOS_DEVICE.
# @exitcode 0 The app was launched.
# @exitcode 64 The argument count is invalid, no device is given, or the folder has no single workspace or project.
# @exitcode 69 The system is not macOS, or xcodebuild or xcrun is unavailable.
# @exitcode 74 The scheme builds no app.
# @exitcode other The status of xcodebuild or devicectl.
# @example
#   ios.device.run MyApp "Alex's iPhone"
ios.device.run() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || { _arg.invalid; return 64; }
  local bundle='' device=''
  device="$(_ios.device.name "${2:-}")" || return "$?"
  bundle="$(ios.device.install "$1" "${device}")" || return "$?"
  xcrun devicectl device process launch --device "${device}" "${bundle}"
}

# @description Build a Release archive of a scheme for distribution.
#
# @arg $1 string Scheme.
# @arg $2 string Optional archive path. Defaults to build/SCHEME.xcarchive.
# @exitcode 0 The archive was written.
# @exitcode 64 The argument count is invalid, or the folder has no single workspace or project.
# @exitcode 69 The system is not macOS, or xcodebuild or xcrun is unavailable.
# @exitcode other The status of xcodebuild.
# @example
#   ios.archive MyApp
ios.archive() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || { _arg.invalid; return 64; }
  local ios_project=()
  _ios.prepare || return "$?"
  _ios.xcodebuild "${ios_project[@]}" -scheme "$1" -configuration Release -destination 'generic/platform=iOS' \
    -archivePath "${2:-build/$1.xcarchive}" -allowProvisioningUpdates archive
}

# @description Export an archive as an IPA with an export options property list.
#
# The method in the options, such as app-store-connect or ad-hoc, decides the
# signing. With destination upload in the options, the export also uploads the
# build to App Store Connect.
#
# @arg $1 string Archive path, as ios.archive writes it.
# @arg $2 string ExportOptions.plist path.
# @arg $3 string Optional output folder. Defaults to build/export.
# @exitcode 0 The export succeeded.
# @exitcode 64 The argument count is invalid.
# @exitcode 66 The archive or the options file does not exist.
# @exitcode 69 The system is not macOS, or xcodebuild is unavailable.
# @exitcode other The status of xcodebuild.
# @example
#   ios.export build/MyApp.xcarchive ExportOptions.plist
ios.export() {
  [[ "$#" -ge 2 && "$#" -le 3 && -n "$1" && -n "$2" ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require xcodebuild || return "$?"
  [[ -d "$1" ]] || { _console.write-error "No archive at $1."; return 66; }
  [[ -f "$2" ]] || { _console.write-error "No export options at $2."; return 66; }
  _ios.xcodebuild -exportArchive -archivePath "$1" -exportOptionsPlist "$2" -exportPath "${3:-build/export}" \
    -allowProvisioningUpdates
}

# @description Upload an IPA to App Store Connect with an App Store Connect API key.
#
# ASC_KEY_ID and ASC_ISSUER_ID name the key, and its AuthKey_ID.p8 file goes
# to ~/.appstoreconnect/private_keys, where altool looks for it.
#
# @arg $1 string IPA path, as ios.export writes it.
# @exitcode 0 The upload succeeded.
# @exitcode 64 The argument count is invalid, or ASC_KEY_ID or ASC_ISSUER_ID is not set.
# @exitcode 66 The IPA does not exist.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of altool.
# @example
#   ASC_KEY_ID=ABC123DEF4 ASC_ISSUER_ID=00000000-0000-0000-0000-000000000000 ios.upload build/export/MyApp.ipa
ios.upload() {
  [[ "$#" -eq 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require xcrun || return "$?"
  [[ -f "$1" ]] || { _console.write-error "No IPA at $1."; return 66; }
  if [[ -z "${ASC_KEY_ID:-}" || -z "${ASC_ISSUER_ID:-}" ]]; then
    _console.write-error 'Set ASC_KEY_ID and ASC_ISSUER_ID to your App Store Connect API key.'
    return 64
  fi
  xcrun altool --upload-app --file "$1" --type ios --apiKey "${ASC_KEY_ID}" --apiIssuer "${ASC_ISSUER_ID}"
}

# @description Write the data folder of an app on the simulator, which the Mac can open directly.
#
# This is the simulator's counterpart of adb shell: cd to the folder, or open
# it in Finder, to see the app's Documents, Library, and tmp.
#
# @arg $1 string Bundle identifier, such as com.example.MyApp.
# @stdout The path of the app's data folder on the Mac.
# @exitcode 0 The path was written.
# @exitcode 64 The argument count is invalid.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of simctl, such as when the app is not installed.
# @example
#   cd "$(ios.simulator.container com.example.MyApp)"
#   open "$(ios.simulator.container com.example.MyApp)"
ios.simulator.container() {
  [[ "$#" -eq 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require xcrun || return "$?"
  xcrun simctl get_app_container "$(_ios.simulator.target)" "$1" data
}

# @description Copy a file or folder from an app's data folder on the simulator to the Mac, like adb pull.
#
# @arg $1 string Bundle identifier.
# @arg $2 string Path inside the app's data folder, such as Documents/app.sqlite.
# @arg $3 string Optional destination on the Mac. Defaults to the current folder.
# @exitcode 0 The copy was made.
# @exitcode 64 The argument count is invalid.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of simctl or cp.
# @example
#   ios.simulator.pull com.example.MyApp Documents/app.sqlite
ios.simulator.pull() {
  [[ "$#" -ge 2 && "$#" -le 3 && -n "$1" && -n "$2" ]] || { _arg.invalid; return 64; }
  local container=''
  container="$(ios.simulator.container "$1")" || return "$?"
  cp -R -- "${container}/${2#/}" "${3:-.}"
}

# @description Copy a file or folder from the Mac into an app's data folder on the simulator, like adb push.
#
# @arg $1 string Bundle identifier.
# @arg $2 string File or folder on the Mac.
# @arg $3 string Destination inside the app's data folder, such as Documents/.
# @exitcode 0 The copy was made.
# @exitcode 64 The argument count is invalid.
# @exitcode 66 The source does not exist.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of simctl or cp.
# @example
#   ios.simulator.push com.example.MyApp ./seed.sqlite Documents/app.sqlite
ios.simulator.push() {
  [[ "$#" -eq 3 && -n "$1" && -n "$2" && -n "$3" ]] || { _arg.invalid; return 64; }
  [[ -e "$2" ]] || { _console.write-error "No file at $2."; return 66; }
  local container=''
  container="$(ios.simulator.container "$1")" || return "$?"
  cp -R -- "$2" "${container}/${3#/}"
}

# @description Save a screenshot of the simulator, like adb exec-out screencap.
#
# @arg $1 string Optional PNG path. Defaults to simulator-DATE-TIME.png in the current folder.
# @stdout The path of the screenshot.
# @exitcode 0 The screenshot was saved.
# @exitcode 64 The argument count is invalid.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of simctl.
# @example
#   ios.simulator.screenshot
#   ios.simulator.screenshot home.png
ios.simulator.screenshot() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require xcrun || return "$?"
  local file="${1:-simulator-$(date +%Y%m%d-%H%M%S).png}"
  xcrun simctl io "$(_ios.simulator.target)" screenshot "${file}" >/dev/null || return "$?"
  printf '%s\n' "${file}"
}

# @description Open a URL or a deep link on the simulator, like adb shell am start -d.
#
# @arg $1 string URL, such as https://example.com or myapp://item/42.
# @exitcode 0 The URL was opened.
# @exitcode 64 The argument count is invalid.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of simctl.
# @example
#   ios.simulator.open-url myapp://item/42
ios.simulator.open-url() {
  [[ "$#" -eq 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require xcrun || return "$?"
  xcrun simctl openurl "$(_ios.simulator.target)" "$1"
}

# @description Stream the log of the simulator, like adb logcat, optionally only from one process.
#
# @arg $1 string Optional process name, such as MyApp.
# @stdout The log lines until interrupted.
# @exitcode 0 The stream ended.
# @exitcode 64 The argument count is invalid.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of log.
# @example
#   ios.simulator.logs MyApp
ios.simulator.logs() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require xcrun || return "$?"
  if [[ -n "${1:-}" ]]; then
    xcrun simctl spawn "$(_ios.simulator.target)" log stream --style compact --predicate "process == \"$1\""
  else
    xcrun simctl spawn "$(_ios.simulator.target)" log stream --style compact
  fi
}

# @description List the files in an app's data folder on a device, like adb shell ls.
#
# @arg $1 string Bundle identifier.
# @arg $2 string Optional device name or identifier. Defaults to IOS_DEVICE.
# @stdout The files of the app's data folder.
# @exitcode 0 The list was written.
# @exitcode 64 The argument count is invalid, or no device is given.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of devicectl.
# @example
#   ios.device.files com.example.MyApp "Alex's iPhone"
ios.device.files() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || { _arg.invalid; return 64; }
  local device=''
  _package.require-platform darwin || return "$?"
  shell.command.require xcrun || return "$?"
  device="$(_ios.device.name "${2:-}")" || return "$?"
  xcrun devicectl device info files --device "${device}" --domain-type appDataContainer --domain-identifier "$1"
}

# @description Copy a file from an app's data folder on a device to the Mac, like adb pull.
#
# The device is IOS_DEVICE. Only apps built for development, such as through
# ios.device.install, share their data this way.
#
# @arg $1 string Bundle identifier.
# @arg $2 string Path inside the app's data folder, such as Documents/app.sqlite.
# @arg $3 string Optional destination on the Mac. Defaults to the file name in the current folder.
# @exitcode 0 The copy was made.
# @exitcode 64 The argument count is invalid, or IOS_DEVICE is not set.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of devicectl.
# @example
#   IOS_DEVICE="Alex's iPhone" ios.device.pull com.example.MyApp Documents/app.sqlite
ios.device.pull() {
  [[ "$#" -ge 2 && "$#" -le 3 && -n "$1" && -n "$2" ]] || { _arg.invalid; return 64; }
  local device=''
  _package.require-platform darwin || return "$?"
  shell.command.require xcrun || return "$?"
  device="$(_ios.device.name)" || return "$?"
  xcrun devicectl device copy from --device "${device}" --domain-type appDataContainer \
    --domain-identifier "$1" --source "$2" --destination "${3:-${2##*/}}"
}

# @description Copy a file from the Mac into an app's data folder on a device, like adb push.
#
# The device is IOS_DEVICE.
#
# @arg $1 string Bundle identifier.
# @arg $2 string File on the Mac.
# @arg $3 string Destination inside the app's data folder, such as Documents/app.sqlite.
# @exitcode 0 The copy was made.
# @exitcode 64 The argument count is invalid, or IOS_DEVICE is not set.
# @exitcode 66 The source does not exist.
# @exitcode 69 The system is not macOS, or xcrun is unavailable.
# @exitcode other The status of devicectl.
# @example
#   IOS_DEVICE="Alex's iPhone" ios.device.push com.example.MyApp ./seed.sqlite Documents/app.sqlite
ios.device.push() {
  [[ "$#" -eq 3 && -n "$1" && -n "$2" && -n "$3" ]] || { _arg.invalid; return 64; }
  local device=''
  [[ -e "$2" ]] || { _console.write-error "No file at $2."; return 66; }
  _package.require-platform darwin || return "$?"
  shell.command.require xcrun || return "$?"
  device="$(_ios.device.name)" || return "$?"
  xcrun devicectl device copy to --device "${device}" --domain-type appDataContainer \
    --domain-identifier "$1" --source "$2" --destination "$3"
}

# @description Install the iOS Simulator runtime of the selected Xcode when no iOS runtime is available.
#
# The runtime is a download of several gigabytes. An available iOS runtime is
# left unchanged, so running it again downloads nothing; one that the selected
# Xcode cannot use does not count.
#
# @noargs
# @exitcode 0 An iOS Simulator runtime is installed.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, or xcrun or xcodebuild is unavailable.
# @exitcode other The status of xcodebuild.
# @example
#   xcode.install && ios.simulator.install
ios.simulator.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require xcrun || return "$?"
  shell.command.require xcodebuild || return "$?"
  # An unavailable runtime, such as one left by an earlier Xcode, does not count.
  xcrun simctl list runtimes available 2>/dev/null | grep -q '^iOS ' && return 0
  xcodebuild -downloadPlatform iOS
}
