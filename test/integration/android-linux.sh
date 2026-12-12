#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2317

set -euo pipefail

# Run on a disposable Ubuntu runner, or from android-container.sh in a container,
# with KVM available to the emulator.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require disposable os=linux kvm variable=RUNNER_TEMP
export HOME="${RUNNER_TEMP}/bashstock-android-home"
export ANDROID_HOME="${HOME}/Android/Sdk"
export ANDROID_SDK_ROOT="${ANDROID_HOME}"
export ANDROID_USER_HOME="${HOME}/.android"
mkdir -p "${HOME}"
integration.load-library

android.sdk.install
android.platform-tools.install
android.sdk-platform.install 35
android.build-tools.install 35.0.0
android.command-line-tools.install
android.emulator.install
android.platform-tools.install

"$(_android.cli-command)" --version
"${ANDROID_HOME}/platform-tools/adb" version
"${ANDROID_HOME}/build-tools/35.0.0/aapt2" version
"${ANDROID_HOME}/emulator/emulator" -version
test -s "${ANDROID_HOME}/platforms/android-35/android.jar"

name="bashstock_ci_${GITHUB_RUN_ID:-local}"
android.avd.create "${name}" 35
test "$(android.avd.list | grep -Fxc -- "${name}")" -eq 1
serial="$(android.avd.start "${name}" '' 300 --headless)"
test -n "${serial}"
test "$(android.device.first)" = "${serial}"
test -n "$(android.device.build.fingerprint --serial "${serial}")"
printf 'adb transfer verified\n' >"${RUNNER_TEMP}/host file.txt"
android.device.push "${RUNNER_TEMP}/host file.txt" '/data/local/tmp/bashstock ci file.txt' --serial "${serial}"
android.device.wait-for-path '/data/local/tmp/bashstock ci file.txt' 30 --serial "${serial}"
android.device.pull '/data/local/tmp/bashstock ci file.txt' "${RUNNER_TEMP}/pulled file.txt" --serial "${serial}"
cmp "${RUNNER_TEMP}/host file.txt" "${RUNNER_TEMP}/pulled file.txt"
android.device.screen.capture-once "${RUNNER_TEMP}/screen.png" --serial "${serial}"
test -s "${RUNNER_TEMP}/screen.png"
android.device.reboot 120 --serial "${serial}"
android.avd.stop "${name}"
android.avd.delete "${name}"
if android.avd.list | grep -Fx -- "${name}" >/dev/null; then
  printf 'AVD was not removed.\n' >&2
  exit 1
fi
