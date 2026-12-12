#!/usr/bin/env bats

load test_helper
bats_require_minimum_version 1.5.0

write_android_stub() {
  local bin="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$bin"
  cat >"$bin/android" <<'SCRIPT'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$ANDROID_TEST_LOG"
case "$*" in
  *'sdk install '*)
    case "$*" in
      *'platform-tools'*) mkdir -p "$ANDROID_HOME/platform-tools"; touch "$ANDROID_HOME/platform-tools/adb" "$ANDROID_HOME/platform-tools/fastboot"; chmod +x "$ANDROID_HOME/platform-tools/"* ;;
      *'platforms/android-35'*) mkdir -p "$ANDROID_HOME/platforms/android-35"; printf jar >"$ANDROID_HOME/platforms/android-35/android.jar" ;;
      *'platforms/android-37.2'*) mkdir -p "$ANDROID_HOME/platforms/android-37.2"; printf jar >"$ANDROID_HOME/platforms/android-37.2/android.jar" ;;
      *'build-tools/35.0.0'*) mkdir -p "$ANDROID_HOME/build-tools/35.0.0"; touch "$ANDROID_HOME/build-tools/35.0.0/aapt2"; chmod +x "$ANDROID_HOME/build-tools/35.0.0/aapt2" ;;
    esac
    ;;
esac
SCRIPT
  chmod +x "$bin/android"
  PATH="$bin:$PATH"
  export PATH
}

@test "Android SDK rejects conflicting configured directories" {
  export ANDROID_HOME="$BATS_TEST_TMPDIR/first"
  export ANDROID_SDK_ROOT="$BATS_TEST_TMPDIR/second"
  run android.sdk.directory
  [ "$status" -eq 64 ]
}

@test "Android CLI rejects unsupported Linux ARM before downloading" {
  _platform.identifier() { printf 'ubuntu\n'; }
  uname() { [[ "$1" == '-m' ]] && printf 'aarch64\n'; }
  _package.download() { printf 'downloaded\n' >"$BATS_TEST_TMPDIR/download.log"; }
  run --separate-stderr android.cli.install
  [ "$status" -eq 69 ]
  [[ "$stderr" == *'run only on x86_64 Linux'* ]]
  [ ! -e "$BATS_TEST_TMPDIR/download.log" ]
}

@test "Android CLI selects the build for each supported OS and CPU" {
  local system='' expected=''
  for system in darwin:arm64:darwin_arm64 ubuntu:x86_64:linux_x86_64 fedora:x86_64:linux_x86_64; do
    ANDROID_TEST_PLATFORM="${system%%:*}"
    ANDROID_TEST_MACHINE="$(cut -d: -f2 <<<"$system")"
    expected="${system##*:}"
    _package.platform() { printf '%s\n' "$ANDROID_TEST_PLATFORM"; }
    uname() { [[ "$1" == '-m' ]] && printf '%s\n' "$ANDROID_TEST_MACHINE"; }
    run _android.cli-artifact
    [ "$status" -eq 0 ]
    [ "$output" = "$expected" ]
  done
}

@test "Android CLI refuses Intel Macs" {
  _package.platform() { printf 'darwin\n'; }
  uname() { [[ "$1" == '-m' ]] && printf 'x86_64\n'; }
  run --separate-stderr _android.cli-artifact
  [ "$status" -eq 69 ]
  [[ "$stderr" == *'not available for darwin/x86_64'* ]]
}

@test "Android Emulator rejects unsupported Linux ARM before installing dependencies" {
  _platform.identifier() { printf 'ubuntu\n'; }
  uname() { [[ "$1" == '-m' ]] && printf 'aarch64\n'; }
  _package.install() { printf 'installed\n' >"$BATS_TEST_TMPDIR/package.log"; }
  run android.emulator.install
  [ "$status" -eq 69 ]
  [ ! -e "$BATS_TEST_TMPDIR/package.log" ]
}

@test "Android component installers keep the selected SDK and explicit revision" {
  export HOME="$BATS_TEST_TMPDIR/home"
  export ANDROID_HOME="$HOME/Android SDK verify"
  export ANDROID_TEST_LOG="$BATS_TEST_TMPDIR/android.log"
  mkdir -p "$HOME" "$ANDROID_HOME"
  write_android_stub
  # The Android CLI exists only for some systems; this test is about the SDK and revision.
  _android.cli-artifact() { printf 'linux_x86_64\n'; }

  run android.platform-tools.install
  [ "$status" -eq 0 ]
  [ -x "$ANDROID_HOME/platform-tools/adb" ]
  run android.sdk-platform.install 35 2
  [ "$status" -eq 0 ]
  run android.build-tools.install 35.0.0
  [ "$status" -eq 0 ]
  # Newer SDK Platforms are named by a minor version.
  run android.sdk-platform.install 37.2
  [ "$status" -eq 0 ]
  run android.sdk-platform.install 37.2-beta1
  [ "$status" -eq 64 ]
  grep -Fqx -- "--no-metrics --sdk=$ANDROID_HOME sdk install platforms/android-37.2" "$ANDROID_TEST_LOG"
  grep -Fqx -- "--no-metrics --sdk=$ANDROID_HOME sdk install platform-tools" "$ANDROID_TEST_LOG"
  grep -Fqx -- "--no-metrics --sdk=$ANDROID_HOME sdk install --force platforms/android-35@2" "$ANDROID_TEST_LOG"
  grep -Fqx -- "--no-metrics --sdk=$ANDROID_HOME sdk install build-tools/35.0.0" "$ANDROID_TEST_LOG"
}

@test "Android Command-line Tools install a JDK only when Java is missing" {
  export HOME="$BATS_TEST_TMPDIR/home" ANDROID_HOME="$BATS_TEST_TMPDIR/sdk"
  unset ANDROID_SDK_ROOT JAVA_HOME
  mkdir -p "$HOME" "$ANDROID_HOME/cmdline-tools/latest/bin"
  touch "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" "$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager"
  chmod +x "$ANDROID_HOME/cmdline-tools/latest/bin/"*
  JDK_LOG="$BATS_TEST_TMPDIR/jdk.log"
  _android.sdk-install() { :; }
  jdk.install() { printf 'jdk.install %s\n' "$*" >>"$JDK_LOG"; }

  # sdkmanager and avdmanager stop with "JAVA_HOME is not set" without a JDK.
  shell.command.exists() { [[ "$1" != java ]] && command -v "$1" >/dev/null; }
  run android.command-line-tools.install
  [ "$status" -eq 0 ]
  [ "$(<"$JDK_LOG")" = 'jdk.install ' ]

  : >"$JDK_LOG"
  shell.command.exists() { [[ "$1" == java ]] || command -v "$1" >/dev/null; }
  run android.command-line-tools.install
  [ "$status" -eq 0 ]
  [ ! -s "$JDK_LOG" ]
}
