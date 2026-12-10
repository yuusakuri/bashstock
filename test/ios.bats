#!/usr/bin/env bats

load test_helper
bats_require_minimum_version 1.5.0

# @description Select macOS, enter a folder with one project, and log xcodebuild and xcrun.
setup_ios() {
  _platform.identifier() { printf 'darwin\n'; }
  system.operating-system() { printf 'darwin\n'; }
  shell.command.require() { return 0; }
  cd "${BATS_TEST_TMPDIR}" || return 1
  mkdir -p MyApp.xcodeproj
  LOG="${BATS_TEST_TMPDIR}/ios.log"
  : >"${LOG}"
  unset IOS_PROJECT IOS_SIMULATOR IOS_DERIVED_DATA ASC_KEY_ID ASC_ISSUER_ID
  xcodebuild() {
    printf 'xcodebuild %s\n' "$*" >>"${LOG}"
    if [[ " $* " == *' -showBuildSettings '* ]]; then
      printf '[{"buildSettings":{"WRAPPER_EXTENSION":"xctest"}},{"buildSettings":{"WRAPPER_EXTENSION":"app","TARGET_BUILD_DIR":"/b/Debug","FULL_PRODUCT_NAME":"MyApp.app","PRODUCT_BUNDLE_IDENTIFIER":"com.example.MyApp"}}]\n'
    fi
    return "${XCODEBUILD_STATUS:-0}"
  }
  xcrun() {
    if [[ "$*" == 'simctl list devices available -j' ]]; then
      # iPhone 17 is in two runtimes; the newest one is meant.
      printf '%s\n' '{"devices":{"com.apple.CoreSimulator.SimRuntime.iOS-18-0":[{"name":"iPhone 17","udid":"OLD-17"},{"name":"iPhone SE","udid":"SE-18"}],"com.apple.CoreSimulator.SimRuntime.iOS-26-2":[{"name":"iPad Air","udid":"PAD-26"},{"name":"iPhone 17","udid":"NEW-17"}],"com.apple.CoreSimulator.SimRuntime.watchOS-26-2":[{"name":"Apple Watch","udid":"WATCH"}]}}'
      return 0
    fi
    printf 'xcrun %s\n' "$*" >>"${LOG}"
  }
  open() { :; }
  command() {
    [[ "$*" != '-v xcbeautify' ]] || return 1
    builtin command "$@"
  }
}

@test "ios functions find the single project or workspace, or IOS_PROJECT" {
  setup_ios
  run ios.schemes
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = 'xcodebuild -project MyApp.xcodeproj -list' ]

  # A workspace wins over projects.
  mkdir -p MyApp.xcworkspace Other.xcodeproj
  : >"${LOG}"
  run ios.schemes
  [ "$(<"${LOG}")" = 'xcodebuild -workspace MyApp.xcworkspace -list' ]

  # Two workspaces need IOS_PROJECT.
  mkdir -p Second.xcworkspace
  : >"${LOG}"
  run --separate-stderr ios.schemes
  [ "${status}" -eq 64 ]
  [[ "${stderr}" == *'set IOS_PROJECT'* ]]
  [ ! -s "${LOG}" ]
  IOS_PROJECT=Second.xcworkspace run ios.schemes
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = 'xcodebuild -workspace Second.xcworkspace -list' ]
  IOS_PROJECT=App.txt run ios.schemes
  [ "${status}" -eq 64 ]
}

@test "ios build and test use the simulator and the shared derived data folder" {
  setup_ios
  run ios.build MyApp
  [ "${status}" -eq 0 ]
  run ios.build MyApp Release
  [ "${status}" -eq 0 ]
  # The newest iOS runtime's first iPhone is the default simulator.
  run ios.test MyApp
  [ "${status}" -eq 0 ]
  IOS_SIMULATOR='iPhone SE' run ios.test MyApp
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = "xcodebuild -project MyApp.xcodeproj -scheme MyApp -configuration Debug -destination generic/platform=iOS Simulator -derivedDataPath build/DerivedData build
xcodebuild -project MyApp.xcodeproj -scheme MyApp -configuration Release -destination generic/platform=iOS Simulator -derivedDataPath build/DerivedData build
xcodebuild -project MyApp.xcodeproj -scheme MyApp -destination platform=iOS Simulator,id=NEW-17 -derivedDataPath build/DerivedData test
xcodebuild -project MyApp.xcodeproj -scheme MyApp -destination platform=iOS Simulator,id=SE-18 -derivedDataPath build/DerivedData test" ]

  XCODEBUILD_STATUS=65 run ios.build MyApp
  [ "${status}" -eq 65 ]
  run ios.build
  [ "${status}" -eq 64 ]
  run ios.test MyApp 'iPhone 17' extra
  [ "${status}" -eq 64 ]
  run --separate-stderr ios.test MyApp 'iPhone 99'
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'No available iOS simulator is named iPhone 99.'* ]]

  # xcbeautify formats the output, but the status is the build's.
  command() { builtin command "$@"; }
  xcbeautify() { cat >/dev/null; return "${BEAUTIFY_STATUS:-0}"; }
  BEAUTIFY_STATUS=7 run ios.build MyApp
  [ "${status}" -eq 0 ]
  XCODEBUILD_STATUS=65 BEAUTIFY_STATUS=7 run ios.build MyApp
  [ "${status}" -eq 65 ]
}

@test "ios simulator run builds, waits for the simulator to be ready, installs, and launches the app" {
  setup_ios
  run ios.simulator.run MyApp
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = "xcodebuild -project MyApp.xcodeproj -scheme MyApp -configuration Debug -destination platform=iOS Simulator,id=NEW-17 -derivedDataPath build/DerivedData build
xcodebuild -project MyApp.xcodeproj -scheme MyApp -configuration Debug -destination platform=iOS Simulator,id=NEW-17 -derivedDataPath build/DerivedData -showBuildSettings -json
xcrun simctl bootstatus NEW-17 -b
xcrun simctl install NEW-17 /b/Debug/MyApp.app
xcrun simctl launch NEW-17 com.example.MyApp" ]

  # A failed build stops before the simulator.
  : >"${LOG}"
  XCODEBUILD_STATUS=65 run ios.simulator.run MyApp 'iPhone 17'
  [ "${status}" -eq 65 ]
  ! grep -q '^xcrun' "${LOG}" || false
}

@test "ios device install and run sign, install, and launch on the named device" {
  setup_ios
  run --separate-stderr ios.device.install MyApp "Alex's iPhone"
  [ "${status}" -eq 0 ]
  [ "${output}" = com.example.MyApp ]
  : >"${LOG}"
  run ios.device.run MyApp 00008110-001A2B3C4D5E6F78
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = "xcodebuild -project MyApp.xcodeproj -scheme MyApp -configuration Debug -destination id=00008110-001A2B3C4D5E6F78 -derivedDataPath build/DerivedData -allowProvisioningUpdates build
xcodebuild -project MyApp.xcodeproj -scheme MyApp -configuration Debug -destination id=00008110-001A2B3C4D5E6F78 -derivedDataPath build/DerivedData -showBuildSettings -json
xcrun devicectl device install app --device 00008110-001A2B3C4D5E6F78 /b/Debug/MyApp.app
xcrun devicectl device process launch --device 00008110-001A2B3C4D5E6F78 com.example.MyApp" ]

  run ios.device.list
  [ "${status}" -eq 0 ]
  [ "$(tail -n 1 "${LOG}")" = 'xcrun devicectl list devices' ]
  run ios.device.install MyApp
  [ "${status}" -eq 64 ]
  run ios.device.run MyApp
  [ "${status}" -eq 64 ]
}

@test "ios archive, export, and upload prepare a release for App Store Connect" {
  setup_ios
  run ios.archive MyApp
  [ "${status}" -eq 0 ]
  mkdir -p build/MyApp.xcarchive
  : >ExportOptions.plist
  : >MyApp.ipa
  run ios.export build/MyApp.xcarchive ExportOptions.plist
  [ "${status}" -eq 0 ]
  ASC_KEY_ID=ABC123DEF4 ASC_ISSUER_ID=issuer run ios.upload MyApp.ipa
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = "xcodebuild -project MyApp.xcodeproj -scheme MyApp -configuration Release -destination generic/platform=iOS -archivePath build/MyApp.xcarchive -allowProvisioningUpdates archive
xcodebuild -exportArchive -archivePath build/MyApp.xcarchive -exportOptionsPlist ExportOptions.plist -exportPath build/export -allowProvisioningUpdates
xcrun altool --upload-app --file MyApp.ipa --type ios --apiKey ABC123DEF4 --apiIssuer issuer" ]

  run ios.export missing.xcarchive ExportOptions.plist
  [ "${status}" -eq 66 ]
  run ios.export build/MyApp.xcarchive missing.plist
  [ "${status}" -eq 66 ]
  run --separate-stderr ios.upload MyApp.ipa
  [ "${status}" -eq 64 ]
  [[ "${stderr}" == *'ASC_KEY_ID and ASC_ISSUER_ID'* ]]
  ASC_KEY_ID=a ASC_ISSUER_ID=b run ios.upload missing.ipa
  [ "${status}" -eq 66 ]
}

@test "ios functions refuse other systems and report a missing simulator" {
  setup_ios
  xcrun() { [[ "$*" == 'simctl list devices available -j' ]] && printf '{"devices":{}}\n'; }
  run --separate-stderr ios.test MyApp
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'No iPhone simulator is available'* ]]

  _platform.identifier() { printf 'ubuntu\n'; }
  for function in ios.schemes ios.device.list; do
    run "${function}"
    [ "${status}" -eq 69 ]
  done
  run ios.build MyApp
  [ "${status}" -eq 69 ]
}

@test "ios simulator file, screenshot, URL, and log functions use the booted simulator or IOS_SIMULATOR" {
  setup_ios
  CONTAINER_DIR="${BATS_TEST_TMPDIR}/container"
  mkdir -p "${CONTAINER_DIR}/Documents"
  printf 'data\n' >"${CONTAINER_DIR}/Documents/app.sqlite"
  xcrun() {
    printf 'xcrun %s\n' "$*" >>"${LOG}"
    [[ "$1 $2" != 'simctl get_app_container' ]] || printf '%s\n' "${CONTAINER_DIR}"
  }

  run ios.simulator.container com.example.MyApp
  [ "${status}" -eq 0 ]
  [ "${output}" = "${CONTAINER_DIR}" ]
  # Pull copies out of the app's data folder, push copies into it.
  run ios.simulator.pull com.example.MyApp Documents/app.sqlite pulled.sqlite
  [ "${status}" -eq 0 ]
  [ "$(<pulled.sqlite)" = data ]
  printf 'seed\n' >seed.sqlite
  run ios.simulator.push com.example.MyApp seed.sqlite /Documents/seed.sqlite
  [ "${status}" -eq 0 ]
  [ "$(<"${CONTAINER_DIR}/Documents/seed.sqlite")" = seed ]
  run ios.simulator.push com.example.MyApp missing.sqlite Documents/
  [ "${status}" -eq 66 ]

  : >"${LOG}"
  run ios.simulator.screenshot home.png
  [ "${status}" -eq 0 ]
  [ "${output}" = home.png ]
  run ios.simulator.open-url myapp://item/42
  [ "${status}" -eq 0 ]
  IOS_SIMULATOR='iPhone 17' run ios.simulator.logs MyApp
  [ "${status}" -eq 0 ]
  run ios.simulator.logs
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = 'xcrun simctl io booted screenshot home.png
xcrun simctl openurl booted myapp://item/42
xcrun simctl spawn iPhone 17 log stream --style compact --predicate process == "MyApp"
xcrun simctl spawn booted log stream --style compact' ]

  # Without a name, the screenshot gets a dated name.
  run ios.simulator.screenshot
  [[ "${output}" =~ ^simulator-[0-9]{8}-[0-9]{6}\.png$ ]]
  run ios.simulator.pull com.example.MyApp
  [ "${status}" -eq 64 ]
  run ios.simulator.open-url
  [ "${status}" -eq 64 ]
}

@test "ios device file functions copy through devicectl on IOS_DEVICE or the named device" {
  setup_ios
  printf 'seed\n' >seed.sqlite
  IOS_DEVICE='Test iPhone' run ios.device.files com.example.MyApp
  [ "${status}" -eq 0 ]
  run ios.device.files com.example.MyApp 'Other iPhone'
  [ "${status}" -eq 0 ]
  IOS_DEVICE='Test iPhone' run ios.device.pull com.example.MyApp Documents/app.sqlite
  [ "${status}" -eq 0 ]
  IOS_DEVICE='Test iPhone' run ios.device.push com.example.MyApp seed.sqlite Documents/app.sqlite
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = "xcrun devicectl device info files --device Test iPhone --domain-type appDataContainer --domain-identifier com.example.MyApp
xcrun devicectl device info files --device Other iPhone --domain-type appDataContainer --domain-identifier com.example.MyApp
xcrun devicectl device copy from --device Test iPhone --domain-type appDataContainer --domain-identifier com.example.MyApp --source Documents/app.sqlite --destination app.sqlite
xcrun devicectl device copy to --device Test iPhone --domain-type appDataContainer --domain-identifier com.example.MyApp --source seed.sqlite --destination Documents/app.sqlite" ]

  # IOS_DEVICE also stands in for the device of install and run.
  : >"${LOG}"
  IOS_DEVICE='Test iPhone' run ios.device.run MyApp
  [ "${status}" -eq 0 ]
  [ "$(tail -n 1 "${LOG}")" = 'xcrun devicectl device process launch --device Test iPhone com.example.MyApp' ]

  run --separate-stderr ios.device.pull com.example.MyApp Documents/app.sqlite
  [ "${status}" -eq 64 ]
  [[ "${stderr}" == *'set IOS_DEVICE'* ]]
  IOS_DEVICE='Test iPhone' run ios.device.push com.example.MyApp missing.sqlite Documents/
  [ "${status}" -eq 66 ]
}
