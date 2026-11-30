#!/usr/bin/env bash

# @description Prepare one test.
# @noargs
setup() {
  # shellcheck disable=SC2034
  PROJECT_ROOT="$(CDPATH='' cd -- "${BATS_TEST_DIRNAME}/.." >/dev/null 2>&1 && pwd -P)"

  # CI runners preinstall an Android SDK; tests select their own SDK and devices.
  unset ANDROID_HOME ANDROID_SDK_ROOT ANDROID_USER_HOME ANDROID_AVD_HOME ANDROID_SERIAL

  # The distribution is checked once by itself, so ShellCheck does not follow it here.
  # shellcheck source=/dev/null
  source "${PROJECT_ROOT}/dist/bashstock.sh"
}
