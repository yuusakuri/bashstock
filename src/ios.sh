#!/usr/bin/env bash
# @file ios
# @brief iOS app builds, tests, runs, archives, and uploads.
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
  command.require xcodebuild || return "$?"
  command.require xcrun || return "$?"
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
    (
      set -o pipefail
      xcodebuild "$@" | xcbeautify
    )
  else
    xcodebuild "$@"
  fi
}

# @description Write the folder where the functions keep build products, below the current folder.
# @internal
_ios.derived-data() {
  printf '%s\n' "${IOS_DERIVED_DATA:-build/DerivedData}"
}

# @description Write the name of the simulator to use: IOS_SIMULATOR, or the first iPhone of the newest available iOS runtime.
# @internal
_ios.simulator.default() {
  if [[ -n "${IOS_SIMULATOR:-}" ]]; then
    printf '%s\n' "${IOS_SIMULATOR}"
    return 0
  fi
  xcrun simctl list devices available -j | _python.run-json 69 '
import re
def version(runtime):
    return [int(part) for part in re.findall(r"\d+", runtime.rsplit(".", 1)[-1])]
runtimes = sorted((key for key in data["devices"] if ".SimRuntime.iOS-" in key), key=version)
for runtime in reversed(runtimes):
    for device in data["devices"][runtime]:
        if device.get("name", "").startswith("iPhone"):
            print(device["name"])
            raise SystemExit(0)
raise SystemExit(1)
' || {
    _console.write-error 'No iPhone simulator is available; install one with xcode.ios-simulator.install, or set IOS_SIMULATOR.'
    return 69
  }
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
# @arg $2 string Optional simulator name. Defaults to IOS_SIMULATOR, then to the first iPhone of the newest iOS runtime.
# @exitcode 0 The tests passed.
# @exitcode 64 The argument count is invalid, or the folder has no single workspace or project.
# @exitcode 69 The system is not macOS, a tool is unavailable, or no iPhone simulator is available.
# @exitcode other The status of xcodebuild.
# @example
#   ios.test MyApp
#   ios.test MyApp 'iPhone 17'
ios.test() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || { _arg.invalid; return 64; }
  local ios_project=() device="${2:-}"
  _ios.prepare || return "$?"
  [[ -n "${device}" ]] || device="$(_ios.simulator.default)" || return "$?"
  _ios.xcodebuild "${ios_project[@]}" -scheme "$1" -destination "platform=iOS Simulator,name=${device}" \
    -derivedDataPath "$(_ios.derived-data)" test
}

# @description Build a scheme, then install and launch its app on an iOS Simulator.
#
# The simulator boots and its window opens when it is not running yet.
#
# @arg $1 string Scheme.
# @arg $2 string Optional simulator name. Defaults to IOS_SIMULATOR, then to the first iPhone of the newest iOS runtime.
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
  local ios_project=() device="${2:-}" destination='' settings=''
  _ios.prepare || return "$?"
  [[ -n "${device}" ]] || device="$(_ios.simulator.default)" || return "$?"
  destination="platform=iOS Simulator,name=${device}"
  _ios.xcodebuild "${ios_project[@]}" -scheme "$1" -configuration Debug -destination "${destination}" \
    -derivedDataPath "$(_ios.derived-data)" build || return "$?"
  settings="$(_ios.app-settings "$1" Debug "${destination}")" || return "$?"
  if ! xcrun simctl list devices booted | grep -Fq "    ${device} ("; then
    xcrun simctl boot "${device}" || return "$?"
  fi
  open -a Simulator >/dev/null 2>&1 || true
  xcrun simctl install "${device}" "${settings%%$'\t'*}" || return "$?"
  xcrun simctl launch "${device}" "${settings#*$'\t'}"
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
  command.require xcrun || return "$?"
  xcrun devicectl list devices
}

# @description Build a scheme for a device and install its app there.
#
# The build may update provisioning profiles through the signed-in Apple
# Account in Xcode.
#
# @arg $1 string Scheme.
# @arg $2 string Device name or identifier, as ios.device.list shows.
# @stdout The bundle identifier of the installed app.
# @exitcode 0 The app was installed.
# @exitcode 64 The argument count is invalid, or the folder has no single workspace or project.
# @exitcode 69 The system is not macOS, or xcodebuild or xcrun is unavailable.
# @exitcode 74 The scheme builds no app.
# @exitcode other The status of xcodebuild or devicectl.
# @example
#   ios.device.install MyApp "Alex's iPhone"
ios.device.install() {
  [[ "$#" -eq 2 && -n "$1" && -n "$2" ]] || { _arg.invalid; return 64; }
  local ios_project=() destination='' settings=''
  _ios.prepare || return "$?"
  destination="$(_ios.device.destination "$2")"
  _ios.xcodebuild "${ios_project[@]}" -scheme "$1" -configuration Debug -destination "${destination}" \
    -derivedDataPath "$(_ios.derived-data)" -allowProvisioningUpdates build >&2 || return "$?"
  settings="$(_ios.app-settings "$1" Debug "${destination}")" || return "$?"
  xcrun devicectl device install app --device "$2" "${settings%%$'\t'*}" >&2 || return "$?"
  printf '%s\n' "${settings#*$'\t'}"
}

# @description Build a scheme for a device, install its app, and launch it.
#
# @arg $1 string Scheme.
# @arg $2 string Device name or identifier, as ios.device.list shows.
# @exitcode 0 The app was launched.
# @exitcode 64 The argument count is invalid, or the folder has no single workspace or project.
# @exitcode 69 The system is not macOS, or xcodebuild or xcrun is unavailable.
# @exitcode 74 The scheme builds no app.
# @exitcode other The status of xcodebuild or devicectl.
# @example
#   ios.device.run MyApp "Alex's iPhone"
ios.device.run() {
  [[ "$#" -eq 2 && -n "$1" && -n "$2" ]] || { _arg.invalid; return 64; }
  local bundle=''
  bundle="$(ios.device.install "$1" "$2")" || return "$?"
  xcrun devicectl device process launch --device "$2" "${bundle}"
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
  command.require xcodebuild || return "$?"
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
  command.require xcrun || return "$?"
  [[ -f "$1" ]] || { _console.write-error "No IPA at $1."; return 66; }
  if [[ -z "${ASC_KEY_ID:-}" || -z "${ASC_ISSUER_ID:-}" ]]; then
    _console.write-error 'Set ASC_KEY_ID and ASC_ISSUER_ID to your App Store Connect API key.'
    return 64
  fi
  xcrun altool --upload-app --file "$1" --type ios --apiKey "${ASC_KEY_ID}" --apiIssuer "${ASC_ISSUER_ID}"
}
