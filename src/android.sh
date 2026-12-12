#!/usr/bin/env bash
# @file android
# @brief Android SDK installation, virtual devices, and devices over ADB and fastboot.
# @description The SDK directory is ANDROID_HOME, then ANDROID_SDK_ROOT, then the Android Studio default; device functions select a device by serial number and wrap one adb or fastboot command each.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Write the SDK directory selected by Android Studio or the caller.
#
# ANDROID_HOME wins, then ANDROID_SDK_ROOT, then Android Studio's default:
# ~/Library/Android/sdk on macOS and ~/Android/Sdk on Linux.
#
# @noargs
# @stdout The SDK directory, which may not exist yet.
# @stderr A message when ANDROID_HOME and ANDROID_SDK_ROOT differ.
# @exitcode 0 The directory was written.
# @exitcode 64 An argument was given, or ANDROID_HOME and ANDROID_SDK_ROOT name different SDKs.
# @example
#   ls "$(android.sdk.directory)/platforms"
android.sdk.directory() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  if [[ -n "${ANDROID_HOME:-}" && -n "${ANDROID_SDK_ROOT:-}" &&
    "${ANDROID_HOME}" != "${ANDROID_SDK_ROOT}" ]]; then
    _console.write-error 'ANDROID_HOME and ANDROID_SDK_ROOT identify different SDKs.'
    return 64
  fi
  if [[ -n "${ANDROID_HOME:-}" ]]; then
    printf '%s\n' "${ANDROID_HOME}"
  elif [[ -n "${ANDROID_SDK_ROOT:-}" ]]; then
    printf '%s\n' "${ANDROID_SDK_ROOT}"
  elif [[ "$(_package.platform)" == darwin ]]; then
    printf '%s\n' "${HOME}/Library/Android/sdk"
  else
    printf '%s\n' "${HOME}/Android/Sdk"
  fi
}

# @description Write the official Android CLI artifact path for this OS and CPU.
#
# BashStock supports macOS on Apple silicon only, so Intel Macs are refused.
# Google publishes the CLI for Linux on x86_64 and arm64, but on arm64 Linux
# Platform Tools and Build Tools exist only as x86_64 programs and the
# Emulator not at all, so that system is refused before anything is installed.
# @internal
_android.cli-artifact() {
  [[ "$#" -eq 0 ]] || return 64
  local platform='' architecture=''
  platform="$(_package.platform)" || return "$?"
  architecture="$(uname -m)" || return 74
  case "${platform}:${architecture}" in
    darwin:arm64 | darwin:aarch64) printf 'darwin_arm64\n' ;;
    ubuntu:x86_64 | fedora:x86_64) printf 'linux_x86_64\n' ;;
    ubuntu:aarch64 | ubuntu:arm64 | fedora:aarch64 | fedora:arm64)
      _console.write-error 'The Android SDK tools run only on x86_64 Linux: Google publishes Platform Tools and Build Tools for arm64 Linux as x86_64 programs and no Emulator.'
      return 69
      ;;
    *) _console.write-error "The Android SDK is not available for ${platform}/${architecture}."; return 69 ;;
  esac
}

# @description Write the usable Android CLI command, preferring this user's local installation.
# @internal
_android.cli-command() {
  [[ "$#" -eq 0 ]] || return 64
  if [[ -x "${HOME}/.local/bin/android" ]]; then
    printf '%s\n' "${HOME}/.local/bin/android"
  else
    command -v android || return 69
  fi
}

# @description Install the official Android CLI without replacing a working copy on failure.
#
# The CLI is downloaded to a temporary directory, started once to check its
# version, and only then moved to ~/.local/bin/android.
#
# @arg $1 string Optional complete Android CLI version, such as 1.0.16500706. Defaults to the latest.
# @exitcode 0 The CLI was installed and ~/.local/bin is on PATH.
# @exitcode 64 The version is not three dot-separated numbers.
# @exitcode 69 The Android SDK tools do not run on this OS and CPU (arm64 Linux), or the downloaded CLI does not start or has another version.
# @exitcode 74 The download or installation failed.
# @example
#   android.cli.install
#   android --version
android.cli.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local version="${1:-}" artifact='' temporary='' actual='' path=''
  ( [[ -z "${version}" || "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  artifact="$(_android.cli-artifact)" || return "$?"
  temporary="$(_package.temporary-directory)" || return "$?"
  if [[ -n "${version}" ]]; then path="${version}"; else path='latest'; fi
  _package.download "https://dl.google.com/android/cli/${path}/${artifact}/android" \
    "${temporary}/android" || { rm -rf -- "${temporary}"; return 74; }
  chmod 0755 "${temporary}/android" || { rm -rf -- "${temporary}"; return 74; }
  actual="$("${temporary}/android" --version 2>/dev/null |
    awk '/^[0-9]+\.[0-9]+\.[0-9]+$/ {print; exit}')" ||
    { rm -rf -- "${temporary}"; return 69; }
  [[ -n "${actual}" && ( -z "${version}" || "${actual}" == "${version}" ) ]] ||
    { rm -rf -- "${temporary}"; return 69; }
  mkdir -p -- "${HOME}/.local/bin" || { rm -rf -- "${temporary}"; return 74; }
  mv -f -- "${temporary}/android" "${HOME}/.local/bin/android" ||
    { rm -rf -- "${temporary}"; return 74; }
  rm -rf -- "${temporary}"
  env.add-path "${HOME}/.local/bin"
}

# @description Create and configure the selected SDK directory and Android CLI.
#
# ANDROID_HOME is written to the Bash and Zsh startup files and the current process.
#
# @arg $1 string Optional absolute SDK directory. Defaults to android.sdk.directory.
# @arg $2 string Optional complete Android CLI version. Defaults to the latest.
# @stderr A message when ANDROID_HOME or ANDROID_SDK_ROOT identifies a different SDK.
# @exitcode 0 The SDK directory and CLI are ready.
# @exitcode 64 The directory is not absolute or differs from ANDROID_HOME or ANDROID_SDK_ROOT.
# @exitcode 69 The Android SDK tools do not run on this OS and CPU, such as arm64 Linux.
# @exitcode 74 The directory could not be created or the CLI could not be installed.
# @example
#   android.sdk.install "${HOME}/Android/Sdk"
android.sdk.install() {
  [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }
  local directory='' selected=''
  selected="$(android.sdk.directory)" || return "$?"
  directory="${1:-${selected}}"
  [[ -n "${directory}" && "${directory}" == /* ]] || { _arg.invalid; return 64; }
  if [[ -n "${ANDROID_HOME:-}" && "${ANDROID_HOME}" != "${directory}" ]]; then
    _console.write-error "ANDROID_HOME identifies a different SDK: ${ANDROID_HOME}"
    return 64
  fi
  if [[ -n "${ANDROID_SDK_ROOT:-}" && "${ANDROID_SDK_ROOT}" != "${directory}" ]]; then
    _console.write-error "ANDROID_SDK_ROOT identifies a different SDK: ${ANDROID_SDK_ROOT}"
    return 64
  fi
  android.cli.install "${2:-}" || return "$?"
  mkdir -p -- "${directory}" || return 74
  env.set-variable ANDROID_HOME "${directory}"
}

# @description Install one stable SDK package, accepting its license from standard input.
# @internal
_android.sdk-install() {
  [[ "$#" -eq 2 && -n "$1" ]] || return 64
  local package="$1" revision="$2" command='' directory='' specification=''
  ( [[ -z "${revision}" || "${revision}" =~ ^[0-9]+(\.[0-9]+)*$ ]] ) || return 64
  _android.cli-artifact >/dev/null || return "$?"
  directory="$(android.sdk.directory)" || return "$?"
  [[ "${directory}" == /* ]] || return 64
  command="$(_android.cli-command)" ||
    { android.cli.install || return "$?"; command="$(_android.cli-command)" || return "$?"; }
  mkdir -p -- "${directory}" || return 74
  specification="${package}${revision:+@${revision}}"
  if [[ -n "${revision}" ]]; then
    "${command}" --no-metrics "--sdk=${directory}" sdk install --force "${specification}" < <(yes) ||
      return "$?"
  else
    "${command}" --no-metrics "--sdk=${directory}" sdk install "${specification}" < <(yes) ||
      return "$?"
  fi
  env.set-variable ANDROID_HOME "${directory}"
}

# @description Install the Android SDK, its tools, the Emulator, and the newest stable SDK Platform, each as a setup step.
#
# The SDK Platform is the newest stable one, such as 37.2; see
# android.sdk-platform.latest-version.
# @internal
# @arg $1 string Optional --without-emulator to leave the Emulator out.
_android.setup-sdk() {
  [[ "$#" -eq 0 || ( "$#" -eq 1 && "$1" == '--without-emulator' ) ]] || return 64
  local version=''
  _shell.command.run-step android.sdk.install || return "$?"
  _shell.command.run-step android.platform-tools.install || return "$?"
  _shell.command.run-step android.build-tools.install || return "$?"
  _shell.command.run-step android.command-line-tools.install || return "$?"
  if [[ "$#" -eq 0 ]]; then
    _shell.command.run-step android.emulator.install || return "$?"
  fi
  version="$(android.sdk-platform.latest-version)" || return "$?"
  _shell.command.run-step android.sdk-platform.install "${version}"
}

# @description Install Android Platform Tools and add adb and fastboot to PATH.
#
# The SDK license is accepted automatically.
#
# @arg $1 string Optional package revision, such as 36.0.0. Defaults to the latest stable one.
# @exitcode 0 adb and fastboot are installed and on PATH.
# @exitcode 64 The revision is malformed.
# @exitcode 69 The Android CLI is unavailable, or adb or fastboot is missing after installation.
# @exitcode other The status of the Android CLI.
# @example
#   android.platform-tools.install
#   adb devices
android.platform-tools.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _android.sdk-install platform-tools "${1:-}" || return "$?"
  local directory=''
  directory="$(android.sdk.directory)" || return "$?"
  [[ -x "${directory}/platform-tools/adb" && -x "${directory}/platform-tools/fastboot" ]] ||
    return 69
  env.add-path "${directory}/platform-tools"
}

# @description Install an Android SDK Platform and verify its android.jar file.
#
# Since Android 16 QPR2, SDK Platforms have minor versions, such as 36.1 and
# 37.2, besides the API levels such as 36; both name the package.
#
# @arg $1 string SDK Platform version: an API level such as 35, or a minor version such as 37.2.
# @arg $2 string Optional package revision. Defaults to the latest stable one.
# @exitcode 0 The platform is installed.
# @exitcode 64 The API level or revision is malformed.
# @exitcode 69 The Android CLI is unavailable, or android.jar is missing after installation.
# @exitcode other The status of the Android CLI.
# @example
#   android.sdk-platform.install 35
android.sdk-platform.install() {
  ( [[ "$#" -ge 1 && "$#" -le 2 && "$1" =~ ^[0-9]+(\.[0-9]+)?$ ]] ) || { _arg.invalid; return 64; }
  _android.sdk-install "platforms/android-$1" "${2:-}" || return "$?"
  local directory=''
  directory="$(android.sdk.directory)" || return "$?"
  [[ -s "${directory}/platforms/android-$1/android.jar" ]] || return 69
}

# @description Install one stable Build Tools version and add its executables to PATH.
#
# @arg $1 string Optional Build Tools version, such as 35.0.0. Defaults to the latest stable one.
# @arg $2 string Optional package revision. Defaults to the version's latest revision.
# @exitcode 0 Build Tools are installed and on PATH.
# @exitcode 64 The version or revision is malformed.
# @exitcode 69 The Android CLI is unavailable, or aapt2 is missing after installation.
# @exitcode other The status of the Android CLI.
# @example
#   android.build-tools.install 35.0.0
#   aapt2 version
android.build-tools.install() {
  [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }
  local version="${1:-}" directory=''
  ( [[ -z "${version}" || "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  [[ -n "${version}" ]] || version="$(android.build-tools.latest-version)" || return "$?"
  _android.sdk-install "build-tools/${version}" "${2:-}" || return "$?"
  directory="$(android.sdk.directory)" || return "$?"
  [[ -x "${directory}/build-tools/${version}/aapt2" ]] || return 69
  env.add-path "${directory}/build-tools/${version}"
}

# @description Install the Android Emulator into the selected SDK.
#
# On Linux, the system libraries that the emulator and its bundled libraries
# load, including libX11-xcb that it opens at run time, are installed first.
# Current emulators need glibc 2.30 or later, so Ubuntu 18.04 returns 69.
#
# @arg $1 string Optional package revision. Defaults to the latest stable one.
# @stderr A message when the installed emulator does not start.
# @exitcode 0 The emulator is installed and starts.
# @exitcode 64 The revision is malformed.
# @exitcode 69 The Android SDK tools do not run on this OS and CPU, such as arm64 Linux, or the emulator does not start.
# @exitcode other The status of the package manager or the Android CLI.
# @example
#   android.emulator.install
android.emulator.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local platform='' directory=''
  _android.cli-artifact >/dev/null || return "$?"
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    ubuntu)
      _package.install libpulse0 libnss3 libpng16-16 libx11-6 libx11-xcb1 libxext6 libxi6 libice6 libsm6 \
        libxcb1 libxkbfile1 libbsd0 libdbus-1-3 libdrm2 libgbm1 libexpat1 libuuid1 zlib1g || return "$?"
      ;;
    fedora)
      _package.install pulseaudio-libs nss nspr libpng libX11 libX11-xcb libXext libXi libICE libSM \
        libxcb libxkbfile libbsd dbus-libs libdrm mesa-libgbm expat libuuid zlib || return "$?"
      ;;
  esac
  _android.sdk-install emulator "${1:-}" || return "$?"
  directory="$(android.sdk.directory)" || return "$?"
  [[ -x "${directory}/emulator/emulator" ]] || return 69
  if ! "${directory}/emulator/emulator" -version >/dev/null; then
    _console.write-error 'The Android Emulator does not start on this system.'
    return 69
  fi
}

# @description Install SDK Command-line Tools and verify sdkmanager and avdmanager.
#
# sdkmanager and avdmanager run on Java, so a JDK is installed with jdk.install
# when neither JAVA_HOME nor PATH provides java.
#
# @arg $1 string Optional package revision. Defaults to the latest stable one.
# @exitcode 0 sdkmanager and avdmanager are installed and on PATH.
# @exitcode 64 The revision is malformed.
# @exitcode 69 The Android CLI is unavailable, or a tool is missing after installation.
# @exitcode other The status of the Android CLI or jdk.install.
# @example
#   android.command-line-tools.install
#   avdmanager list device -c
android.command-line-tools.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _android.sdk-install cmdline-tools/latest "${1:-}" || return "$?"
  local directory=''
  directory="$(android.sdk.directory)" || return "$?"
  [[ -x "${directory}/cmdline-tools/latest/bin/sdkmanager" &&
    -x "${directory}/cmdline-tools/latest/bin/avdmanager" ]] || return 69
  if [[ ! -x "${JAVA_HOME:-/nonexistent}/bin/java" ]] && ! shell.command.exists java; then
    jdk.install || return "$?"
  fi
  env.add-path "${directory}/cmdline-tools/latest/bin"
}

# @description List AVD names in the selected Android SDK environment.
#
# @noargs
# @stdout One AVD name per line.
# @exitcode 0 The names were written.
# @exitcode 64 An argument was given, or the SDK settings conflict.
# @exitcode 69 The emulator is not installed.
# @exitcode other The status of emulator -list-avds.
# @example
#   android.avd.list | grep -Fqx pixel_api35 || android.avd.create pixel_api35 35
android.avd.list() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local directory=''
  directory="$(android.sdk.directory)" || return "$?"
  [[ -x "${directory}/emulator/emulator" ]] || return 69
  "${directory}/emulator/emulator" -list-avds
}

# @description List hardware profiles available to avdmanager.
#
# @noargs
# @stdout One profile ID per line, such as medium_phone or pixel_8.
# @exitcode 0 The profiles were written.
# @exitcode 64 An argument was given, or the SDK settings conflict.
# @exitcode 69 Command-line Tools are not installed.
# @exitcode other The status of avdmanager.
# @example
#   android.avd.profiles | grep pixel
android.avd.profiles() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local directory=''
  directory="$(android.sdk.directory)" || return "$?"
  [[ -x "${directory}/cmdline-tools/latest/bin/avdmanager" ]] || return 69
  "${directory}/cmdline-tools/latest/bin/avdmanager" list device -c
}

# @description List stable system images as API, tag, ABI, and revision values.
#
# @arg $1 string Optional API level to keep, such as 35.
# @arg $2 string Optional tag to keep, such as google_apis.
# @arg $3 string Optional ABI to keep, such as arm64-v8a.
# @stdout Lines of API, tag, ABI, and revision separated by spaces.
# @exitcode 0 The images were written.
# @exitcode 64 A filter is malformed, or the SDK settings conflict.
# @exitcode 69 The Android CLI is unavailable.
# @exitcode other The status of the Android CLI.
# @example
#   android.system-images.versions 35 google_apis x86_64
#   # 35 google_apis x86_64 9
android.system-images.versions() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local api="${1:-}" tag="${2:-}" abi="${3:-}" directory='' command='' listing=''
  ( [[ -z "${api}" || "${api}" =~ ^[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  ( [[ -z "${tag}" || "${tag}" =~ ^[a-z0-9_]+$ ]] ) || { _arg.invalid; return 64; }
  ( [[ -z "${abi}" || "${abi}" =~ ^[A-Za-z0-9_-]+$ ]] ) || { _arg.invalid; return 64; }
  directory="$(android.sdk.directory)" || return "$?"
  command="$(_android.cli-command)" || return "$?"
  listing="$("${command}" --no-metrics "--sdk=${directory}" sdk list 'system-images/*' \
    --all --all-versions)" || return "$?"
  printf '%s\n' "${listing}" | awk -v wanted_api="${api}" -v wanted_tag="${tag}" \
    -v wanted_abi="${abi}" '
    $1 ~ /^system-images\/android-[0-9]+\/[a-z0-9_]+\/[A-Za-z0-9_-]+$/ &&
    $2 ~ /^[0-9]+(\.[0-9]+)*$/ {
      split($1, parts, "/");
      number = parts[2]; sub(/^android-/, "", number);
      if ((wanted_api == "" || number == wanted_api) &&
          (wanted_tag == "" || parts[3] == wanted_tag) &&
          (wanted_abi == "" || parts[4] == wanted_abi))
        print number, parts[3], parts[4], $2;
    }' | sort -u
}

# @description Write the ABI matching the host CPU.
# @internal
_android.avd.abi() {
  [[ "$#" -eq 0 ]] || return 64
  case "$(uname -m)" in
    x86_64 | amd64) printf 'x86_64\n' ;;
    aarch64 | arm64) printf 'arm64-v8a\n' ;;
    *) return 69 ;;
  esac
}

# @description Write the directory containing Android Virtual Device definitions.
# @internal
_android.avd.directory() {
  [[ "$#" -eq 0 ]] || return 64
  if [[ -n "${ANDROID_AVD_HOME:-}" ]]; then
    printf '%s\n' "${ANDROID_AVD_HOME}"
  else
    printf '%s/avd\n' "${ANDROID_USER_HOME:-${HOME}/.android}"
  fi
}

# @description Compare SDK revision values while ignoring zero-only trailing components.
# @internal
_android.avd.same-revision() {
  [[ "$#" -eq 2 ]] || return 64
  local first="$1" second="$2"
  ( [[ "${first}" =~ ^[0-9]+(\.[0-9]+)*$ &&
    "${second}" =~ ^[0-9]+(\.[0-9]+)*$ ]] ) || return 64
  while [[ "${first}" == *.0 ]]; do first="${first%.0}"; done
  while [[ "${second}" == *.0 ]]; do second="${second%.0}"; done
  [[ "${first}" == "${second}" ]]
}

# @description Create one AVD from a stable Google APIs image without starting it.
#
# The system image is installed first unless it is already installed. An
# existing AVD with the same name is kept unless --replace is given, and then
# it is backed up until the new one exists.
#
# @arg $1 string New AVD name: letters, digits, ., _, and -.
# @arg $2 integer Optional Android API level. Defaults to the newest available one.
# @arg $3 string Optional avdmanager profile. Defaults to medium_phone.
# @arg $4 string Optional image tag. Defaults to google_apis.
# @arg $5 string Optional image ABI. Defaults to the host CPU's ABI.
# @arg $6 string Optional image revision. Defaults to the installed one, or to the newest one when the image is not installed. An installed image is never changed, because other AVDs may use it.
# @option --replace Replace an existing AVD after keeping a recoverable backup; give it last.
# @exitcode 0 The AVD was created.
# @exitcode 64 An argument is malformed.
# @exitcode 69 Command-line Tools or the emulator is missing, no image matches, or the installed image has a different revision than the requested one.
# @exitcode 73 The AVD exists and --replace was not given, or avdmanager could not create it.
# @exitcode 74 The existing AVD could not be backed up or restored.
# @exitcode other The status of the Android CLI or avdmanager.
# @example
#   android.avd.create pixel_api35 35 pixel_8
#   android.avd.create pixel_api35 35 pixel_8 google_apis arm64-v8a '' --replace
android.avd.create() {
  [[ "$#" -ge 1 && "$#" -le 7 ]] || { _arg.invalid; return 64; }
  local replace='' count=0
  if [[ "$#" -gt 1 && "${!#}" == --replace ]]; then
    replace='--replace'
    count=$(($#-1))
    set -- "${@:1:count}"
  fi
  ( [[ "$#" -le 6 && "$1" =~ ^[A-Za-z0-9._-]+$ ]] ) || { _arg.invalid; return 64; }
  local name="$1" api="${2:-}" profile="${3:-medium_phone}" tag="${4:-google_apis}"
  local abi="${5:-}" revision="${6:-}" directory='' root=''
  local candidates='' selected='' package='' installed='' command='' backup='' status=0
  ( [[ -z "${api}" || "${api}" =~ ^[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  ( [[ "${profile}" =~ ^[A-Za-z0-9._-]+$ && "${tag}" =~ ^[a-z0-9_]+$ ]] ) || { _arg.invalid; return 64; }
  ( [[ -z "${revision}" || "${revision}" =~ ^[0-9]+(\.[0-9]+)*$ ]] ) || { _arg.invalid; return 64; }
  [[ -z "${replace}" || "${replace}" == --replace ]] || { _arg.invalid; return 64; }
  [[ -n "${abi}" ]] || abi="$(_android.avd.abi)" || return "$?"
  ( [[ "${abi}" =~ ^[A-Za-z0-9_-]+$ ]] ) || { _arg.invalid; return 64; }
  directory="$(android.sdk.directory)" || return "$?"
  root="$(_android.avd.directory)" || return "$?"
  [[ -x "${directory}/cmdline-tools/latest/bin/avdmanager" &&
    -x "${directory}/emulator/emulator" ]] || return 69
  android.avd.profiles | grep -Fqx -- "${profile}" || return 69
  if [[ "${replace}" != --replace ]] &&
    android.avd.list | grep -Fqx -- "${name}"; then
    return 73
  fi
  candidates="$(android.system-images.versions "${api}" "${tag}" "${abi}")" || return "$?"
  [[ -n "${candidates}" ]] || return 69
  if [[ -z "${api}" ]]; then
    api="$(printf '%s\n' "${candidates}" | awk '{print $1}' |
      _package.sort-versions | tail -n 1)" || return "$?"
  fi
  package="system-images/android-${api}/${tag}/${abi}"
  if [[ -f "${directory}/${package}/source.properties" ]]; then
    installed="$(awk -F= '$1 == "Pkg.Revision" {gsub(/[[:space:]]/, "", $2); print $2; exit}' \
      "${directory}/${package}/source.properties")"
  fi
  if [[ -n "${installed}" ]]; then
    # Other AVDs may use the installed image, so its revision is never changed.
    if [[ -z "${revision}" ]]; then
      revision="${installed}"
    elif ! _android.avd.same-revision "${installed}" "${revision}"; then
      _console.write-error "System image ${package} ${installed} is installed and is not changed to ${revision}."
      return 69
    fi
  else
    if [[ -z "${revision}" ]]; then
      revision="$(printf '%s\n' "${candidates}" | awk -v api="${api}" '$1 == api {print $4}' |
        _package.sort-versions | tail -n 1)" || return "$?"
    fi
    selected="${api} ${tag} ${abi} ${revision}"
    grep -Fqx -- "${selected}" <<<"${candidates}" || return 69
    command="$(_android.cli-command)" || return "$?"
    "${command}" --no-metrics "--sdk=${directory}" sdk install "${package}@${revision}" < <(yes) ||
      return "$?"
    [[ -f "${directory}/${package}/source.properties" ]] || return 69
    installed="$(awk -F= '$1 == "Pkg.Revision" {gsub(/[[:space:]]/, "", $2); print $2; exit}' \
      "${directory}/${package}/source.properties")"
    _android.avd.same-revision "${installed}" "${revision}" || return 69
  fi

  mkdir -p -- "${root}" || return 74
  if android.avd.list | grep -Fqx -- "${name}"; then
    [[ -f "${root}/${name}.ini" && -d "${root}/${name}.avd" ]] || return 69
    backup="$(_package.temporary-directory)" || return "$?"
    mv -- "${root}/${name}.ini" "${backup}/" ||
      { rm -rf -- "${backup}"; return 74; }
    mv -- "${root}/${name}.avd" "${backup}/" ||
      { mv -- "${backup}/${name}.ini" "${root}/"; rm -rf -- "${backup}"; return 74; }
  fi
  printf 'no\n' | "${directory}/cmdline-tools/latest/bin/avdmanager" create avd \
    -n "${name}" -k "${package//\//;}" -d "${profile}" -g "${tag}" -b "${abi}" ||
    status="$?"
  if [[ "${status}" -ne 0 ]]; then
    if [[ -n "${backup}" ]]; then
      rm -rf -- "${root}/${name}.ini" "${root}/${name}.avd"
      mv -- "${backup}/${name}.ini" "${backup}/${name}.avd" "${root}/" || return 74
    fi
    return "${status}"
  fi
  [[ -z "${backup}" ]] || rm -rf -- "${backup}"
  android.avd.list | grep -Fqx -- "${name}"
}

# @description Report whether an even emulator console port and its ADB port are both free.
#
# @arg $1 integer Even console port from 5554 to 5682; the ADB port is the next number.
# @exitcode 0 Both ports are free.
# @exitcode 1 One of the ports is in use.
# @exitcode 64 The port is odd or out of range.
# @exitcode 69 Neither lsof nor ss is available.
# @exitcode 74 ss failed.
# @example
#   android.avd.port.available 5556 && android.avd.start pixel_api35 5556
android.avd.port.available() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  local port="$1" occupied=''
  (( port >= 5554 && port <= 5682 && port % 2 == 0 )) || { _arg.invalid; return 64; }
  if command -v lsof >/dev/null 2>&1; then
    lsof -nP -iTCP:"${port}" -iTCP:"$((port+1))" 2>/dev/null | grep -q . && return 1
  elif command -v ss >/dev/null 2>&1; then
    occupied="$(ss -H -ltn)" || return 74
    printf '%s\n' "${occupied}" | awk -v first=":${port}" -v second=":$((port+1))" '
      $4 ~ first "$" || $4 ~ second "$" {found=1} END {exit !found}' && return 1
  else
    return 69
  fi
  return 0
}

# @description Write the first free emulator console port.
#
# @noargs
# @stdout An even port from 5554 to 5682.
# @exitcode 0 A free port was written.
# @exitcode 64 An argument was given.
# @exitcode 69 Neither lsof nor ss is available.
# @exitcode 75 Every emulator port is in use.
# @example
#   port="$(android.avd.port.first)"
android.avd.port.first() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local port=0 status=0
  for ((port=5554; port<=5682; port+=2)); do
    android.avd.port.available "${port}" && { printf '%s\n' "${port}"; return 0; }
    status="$?"
    [[ "${status}" -eq 1 ]] || return "${status}"
  done
  return 75
}

# @description Succeed while a process runs; a zombie that its parent has not reaped counts as ended.
#
# android.avd.start waits in a subshell, and its parent shell reaps the
# emulator only after the subshell ends, so kill -0 alone would still find an
# emulator that has already exited.
# @internal
# @arg $1 integer Process ID.
_android.avd.process-running() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[0-9]+$ ]] ) || return 64
  local state='' stat=''
  if [[ -d /proc/self ]]; then
    # Linux reports the state after the command name, which may contain spaces.
    [[ -r "/proc/$1/stat" ]] || return 1
    stat="$(<"/proc/$1/stat")" || return 1
    stat="${stat##*) }"
    state="${stat%% *}"
  else
    state="$(ps -o stat= -p "$1" 2>/dev/null)" || return 1
    state="${state//[[:space:]]/}"
  fi
  [[ -n "${state}" && "${state}" != Z* ]]
}

# @description Stop an emulator that android.avd.start launched, leaving other emulators and the ADB server alone.
#
# The emulator is asked to stop through its console first, then sent TERM,
# and finally KILL if it is still running.
# @internal
# @arg $1 integer Process ID of the emulator.
# @arg $2 string adb command.
# @arg $3 string ADB serial of the emulator.
_android.avd.stop-started() {
  [[ "$#" -eq 3 ]] || return 64
  local process_id="$1" adb="$2" serial="$3" signal='' waited=0
  local signals=(TERM KILL)
  _android.avd.process-running "${process_id}" || return 0
  # Waiting for the console's answer only makes sense when the console took the command.
  if "${adb}" -s "${serial}" emu kill >/dev/null 2>&1; then
    signals=('' TERM KILL)
  fi
  for signal in "${signals[@]}"; do
    [[ -z "${signal}" ]] || kill "-${signal}" "${process_id}" 2>/dev/null || true
    waited=0
    while _android.avd.process-running "${process_id}" && (( waited < 10 )); do
      sleep 1
      waited=$((waited + 1))
    done
    _android.avd.process-running "${process_id}" || return 0
  done
  return 75
}

# @description Start one AVD and wait for Android to finish booting.
#
# The function returns when sys.boot_completed is 1. The emulator keeps
# running in the background after the function returns. When the boot times
# out or the wait is interrupted, only the emulator that this call started is
# stopped; the ADB server and other emulators keep running.
#
# @arg $1 string Optional AVD name. Defaults to the only AVD.
# @arg $2 integer Optional console port. Defaults to the first free one.
# @arg $3 integer Optional boot timeout in seconds. Defaults to 180.
# @arg $4 string Optional --headless to run without a window and audio.
# @stdout The ADB serial, such as emulator-5554.
# @stderr The emulator log when it exits or the boot times out.
# @exitcode 0 Android finished booting.
# @exitcode 1 The port is in use.
# @exitcode 64 An argument is invalid, or no name was given and there is not exactly one AVD.
# @exitcode 66 No AVD has that name.
# @exitcode 69 The emulator or Platform Tools are not installed.
# @exitcode 74 A temporary log could not be created.
# @exitcode 75 The emulator exited or Android did not boot before the timeout.
# @exitcode 130 The wait was interrupted, and the started emulator was stopped.
# @example
#   serial="$(android.avd.start pixel_api35 '' 300 --headless)"
#   adb -s "${serial}" install app.apk
android.avd.start() {
  [[ "$#" -le 4 ]] || { _arg.invalid; return 64; }
  local name="${1:-}" port="${2:-}" timeout="${3:-180}" headless="${4:-}"
  local directory='' avds='' serial=''
  local started='' process_id='' state='' completed='' log=''
  ( [[ "${timeout}" =~ ^[1-9][0-9]*$ ]] ) || { _arg.invalid; return 64; }
  [[ -z "${headless}" || "${headless}" == --headless ]] || { _arg.invalid; return 64; }
  directory="$(android.sdk.directory)" || return "$?"
  [[ -x "${directory}/emulator/emulator" && -x "${directory}/platform-tools/adb" ]] || return 69
  avds="$(android.avd.list)" || return "$?"
  if [[ -z "${name}" ]]; then
    [[ -n "${avds}" && "${avds}" != *$'\n'* ]] || { _arg.invalid; return 64; }
    name="${avds}"
  fi
  grep -Fqx -- "${name}" <<<"${avds}" || return 66
  [[ -n "${port}" ]] || port="$(android.avd.port.first)" || return "$?"
  android.avd.port.available "${port}" || return "$?"
  serial="emulator-${port}"
  local emulator_options=()
  [[ -z "${headless}" ]] || emulator_options=(-no-window -no-audio)
  log="$(mktemp)" || return 74
  nohup "${directory}/emulator/emulator" -avd "${name}" -port "${port}" \
    "${emulator_options[@]}" \
    >"${log}" 2>&1 </dev/null &
  process_id="$!"
  local adb="${directory}/platform-tools/adb" status=0
  # The wait runs in a subshell so that its traps stop only this emulator and
  # leave the caller's traps as they were.
  (
    trap '_android.avd.stop-started "${process_id}" "${adb}" "${serial}"; exit 130' INT TERM HUP
    started="$(date +%s)" || exit 74
    while (( $(date +%s) - started < timeout )); do
      _android.avd.process-running "${process_id}" || { cat -- "${log}" >&2; exit 75; }
      state="$("${adb}" -s "${serial}" get-state 2>/dev/null)" || state=''
      if [[ "${state}" == device ]]; then
        completed="$("${adb}" -s "${serial}" shell getprop sys.boot_completed 2>/dev/null)" || completed=''
        if [[ "${completed}" == 1 ]]; then
          printf '%s\n' "${serial}"
          exit 0
        fi
      fi
      sleep 1 || exit 74
    done
    cat -- "${log}" >&2
    _android.avd.stop-started "${process_id}" "${adb}" "${serial}"
    exit 75
  ) || status="$?"
  rm -f -- "${log}"
  if [[ "${status}" -ne 0 ]]; then
    # A timeout or an interruption before the subshell started its trap still stops this emulator.
    _android.avd.stop-started "${process_id}" "${adb}" "${serial}" || true
  fi
  return "${status}"
}

# @description Stop the named AVD, or the only running AVD when no name is given.
#
# Only the emulator that reports the AVD name is stopped; the ADB server and
# other emulators keep running.
#
# @arg $1 string Optional AVD name. Defaults to the only running AVD.
# @exitcode 0 The emulator stopped.
# @exitcode 64 The name is malformed, or several AVDs match.
# @exitcode 66 No running emulator matches.
# @exitcode 69 Platform Tools are not installed.
# @exitcode 74 The clock could not be read.
# @exitcode 75 The emulator refused to stop or did not stop within 60 seconds.
# @example
#   android.avd.stop pixel_api35
android.avd.stop() {
  ( [[ "$#" -le 1 && ( "$#" -eq 0 || "$1" =~ ^[A-Za-z0-9._-]+$ ) ]] ) || { _arg.invalid; return 64; }
  local directory='' name="${1:-}" serial='' state='' identity='' listing='' selected=''
  local started='' response=''
  directory="$(android.sdk.directory)" || return "$?"
  [[ -x "${directory}/platform-tools/adb" ]] || return 69
  listing="$("${directory}/platform-tools/adb" devices)" || return "$?"
  while read -r serial state; do
    ( [[ "${serial}" =~ ^emulator-[0-9]+$ && "${state}" == device ]] ) || continue
    identity="$("${directory}/platform-tools/adb" -s "${serial}" emu avd name)" || return "$?"
    identity="${identity%%$'\n'*}"
    identity="${identity%$'\r'}"
    [[ -z "${name}" || "${identity}" == "${name}" ]] || continue
    [[ -z "${selected}" ]] || { _arg.invalid; return 64; }
    selected="${serial}"
  done <<<"${listing}"
  [[ -n "${selected}" ]] || return 66
  response="$("${directory}/platform-tools/adb" -s "${selected}" emu kill)" || return "$?"
  [[ "${response}" == OK* ]] || return 75
  started="$(date +%s)" || return 74
  while (( $(date +%s) - started < 60 )); do
    listing="$("${directory}/platform-tools/adb" devices)" || return "$?"
    [[ "${listing}" != *"${selected}"* ]] && return 0
    sleep 1 || return 74
  done
  return 75
}

# @description Delete one named AVD without changing other AVDs.
#
# @arg $1 string AVD name.
# @exitcode 0 The AVD was deleted.
# @exitcode 64 The name is malformed, or the argument count is not one.
# @exitcode 66 No AVD has that name.
# @exitcode 69 Command-line Tools are not installed.
# @exitcode other The status of avdmanager.
# @example
#   android.avd.delete pixel_api35
android.avd.delete() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[A-Za-z0-9._-]+$ ]] ) || { _arg.invalid; return 64; }
  local directory='' avds=''
  directory="$(android.sdk.directory)" || return "$?"
  [[ -x "${directory}/cmdline-tools/latest/bin/avdmanager" ]] || return 69
  avds="$(android.avd.list)" || return "$?"
  grep -Fqx -- "$1" <<<"${avds}" || return 66
  "${directory}/cmdline-tools/latest/bin/avdmanager" delete avd -n "$1"
}

# @description Write available stable Android Build Tools versions in ascending order.
#
# Use Android CLI when available, otherwise use sdkmanager.
#
# @noargs
# @stdout One version per line, oldest first.
# @exitcode 0 The versions were written.
# @exitcode 1 No stable version was found.
# @exitcode 64 An argument was given.
# @exitcode 69 Python 3, or both android and sdkmanager, are unavailable.
# @exitcode other The status of the SDK command that failed.
# @example
#   android.build-tools.versions | tail -n 3
android.build-tools.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local listing='' versions=''
  listing="$(_android.sdk-list build-tools)" || return "$?"
  versions="$(printf '%s\n' "${listing}" | python.run -c '
import re
import sys
for line in sys.stdin:
    match = re.match(r"^\s*build-tools;([0-9]+\.[0-9]+\.[0-9]+)\s*\|", line)
    if not match:
        match = re.match(r"^\s*build-tools/([0-9]+\.[0-9]+\.[0-9]+)\s+[0-9]+\.[0-9]+\.[0-9]+(?=\s|$)", line)
    if match:
        print(match.group(1))
' | _package.sort-versions)" || return "$?"
  [[ -n "${versions}" ]] || return 1
  printf '%s\n' "${versions}"
}

# @description List the SDK packages of one kind with the Android CLI, or every stable package with sdkmanager.
# @internal
#
# @arg $1 string Package kind, such as build-tools or platforms.
_android.sdk-list() {
  [[ "$#" -eq 1 ]] || return 64
  local arguments=(--no-metrics)
  if command -v android >/dev/null 2>&1; then
    [[ -z "${ANDROID_HOME:-}" ]] || arguments+=("--sdk=${ANDROID_HOME}")
    android "${arguments[@]}" sdk list "$1/*" --all --all-versions
  else
    shell.command.require sdkmanager || return "$?"
    sdkmanager --list --channel=0
  fi
}

# @description List the available stable Android SDK Platform versions.
#
# Uses the Android CLI when it is on PATH, otherwise sdkmanager. Previews,
# such as 38.0-beta1, extension platforms, such as 37.2-ext25, and code names
# are left out. The versions are API levels, such as 36, or the minor
# versions of newer platforms, such as 37.2.
#
# @noargs
# @stdout One version per line, oldest first.
# @exitcode 0 The versions were written.
# @exitcode 1 No stable version was found.
# @exitcode 64 An argument was given.
# @exitcode 69 Python 3, or both android and sdkmanager, are unavailable.
# @exitcode other The status of the SDK command that failed.
# @example
#   android.sdk-platform.versions | tail -n 3
android.sdk-platform.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local listing='' versions=''
  listing="$(_android.sdk-list platforms)" || return "$?"
  versions="$(printf '%s\n' "${listing}" | python.run -c '
import re
import sys
for line in sys.stdin:
    match = re.match(r"^\s*platforms;android-([0-9]+(?:\.[0-9]+)?)\s*\|", line)
    if not match:
        match = re.match(r"^\s*platforms/android-([0-9]+(?:\.[0-9]+)?)\s+[0-9]", line)
    if match:
        print(match.group(1))
' | _package.sort-versions)" || return "$?"
  [[ -n "${versions}" ]] || return 1
  printf '%s\n' "${versions}"
}

# @description Write the newest available stable Android SDK Platform version.
#
# @noargs
# @stdout The newest version, such as 37.2.
# @exitcode 0 The version was written.
# @exitcode 1 No stable version was found.
# @exitcode 64 An argument was given.
# @exitcode other The status of android.sdk-platform.versions.
# @example
#   android.sdk-platform.install "$(android.sdk-platform.latest-version)"
android.sdk-platform.latest-version() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local versions=''
  versions="$(android.sdk-platform.versions)" || return "$?"
  printf '%s\n' "${versions##*$'\n'}"
}

# @description Write the newest available stable Android Build Tools version.
#
# @noargs
# @stdout The newest version, such as 35.0.0.
# @exitcode 0 The version was written.
# @exitcode 1 No stable version was found.
# @exitcode 64 An argument was given.
# @exitcode other The status of android.build-tools.versions.
# @example
#   sdkmanager "build-tools;$(android.build-tools.latest-version)"
android.build-tools.latest-version() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local versions=''
  versions="$(android.build-tools.versions)" || return "$?"
  printf '%s\n' "${versions##*$'\n'}"
}

# @description Run an ADB command with an optional serial number.
# @internal
_android.adb-run() {
  [[ "$#" -ge 1 ]] || return 64
  local serial='' seen_serial=0
  local args=()
  while [[ "$#" -gt 0 ]]; do
    if [[ "$1" == '--serial' ]]; then
      [[ "$#" -ge 2 && -n "$2" && "$seen_serial" -eq 0 ]] || return 64
      serial="$2"
      seen_serial=1
      shift 2
    else
      args+=("$1")
      shift
    fi
  done
  [[ "$seen_serial" -eq 0 ]] || args=(-s "$serial" "${args[@]}")
  _docker.run-command adb "${args[@]}"
}

# @description List --serial and, after it, the serials of the connected devices for Tab completion.
# @internal
_android.complete-serial() {
  case "${1-}" in
    --serial) android.device.list 2>/dev/null || true ;;
    '') printf '%s\n' --serial ;;
  esac
}

# @description List the named arguments and value candidates of android.device.wait.
# @internal
_android.device.wait-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.pull.
# @internal
_android.device.pull-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.push.
# @internal
_android.device.push-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.logcat.clear.
# @internal
_android.logcat.clear-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.logcat.once.
# @internal
_android.logcat.once-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.logcat.continuous.
# @internal
_android.logcat.continuous-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.reboot.
# @internal
_android.device.reboot-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.wait-for-path.
# @internal
_android.device.wait-for-path-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.screen.capture-once.
# @internal
_android.device.screen.capture-once-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.bootloader.enter.
# @internal
_android.device.bootloader.enter-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.bootloader.unlock.
# @internal
_android.device.bootloader.unlock-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.verity.disable.
# @internal
_android.device.verity.disable-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.partition.remount.
# @internal
_android.device.partition.remount-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.build.fingerprint.
# @internal
_android.device.build.fingerprint-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.build.date.
# @internal
_android.device.build.date-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.slot.suffix.
# @internal
_android.device.slot.suffix-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.build.kernel-version.
# @internal
_android.device.build.kernel-version-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.screen.capture-continuous.
# @internal
_android.device.screen.capture-continuous-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.partition.sha256.
# @internal
_android.device.partition.sha256-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.wake.lock.
# @internal
_android.wake.lock-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.wake.unlock.
# @internal
_android.wake.unlock-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.wake.list.
# @internal
_android.wake.list-args() { _android.complete-serial "$@"; }

# @description List the named arguments and value candidates of android.device.select-and-pull.
# @internal
_android.device.select-and-pull-args() {
  case "${1-}" in
    --serial) android.device.list 2>/dev/null || true ;;
    '') printf '%s\n' --output-directory --serial ;;
  esac
}

# @description Wait for an ADB device to connect, optionally selected with --serial.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The device is connected.
# @exitcode 64 --serial is repeated or has no value.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb wait-for-device.
# @example
#   android.device.wait --serial emulator-5554
android.device.wait() { _android.adb-run wait-for-device "$@"; }

# @description Copy files from an ADB device to the host.
#
# @arg $@ string Device paths followed by an optional host destination.
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The files were copied.
# @exitcode 64 No path was given.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb pull.
# @example
#   android.device.pull /sdcard/DCIM/Camera ./camera --serial emulator-5554
android.device.pull() { [[ "$#" -ge 1 ]] || { _arg.invalid; return 64; }; _android.adb-run pull "$@"; }

# @description Copy files from the host to an ADB device.
#
# @arg $@ string Host paths followed by the device destination.
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The files were copied.
# @exitcode 64 No path was given.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb push.
# @example
#   android.device.push app-debug.apk /data/local/tmp/
android.device.push() { [[ "$#" -ge 1 ]] || { _arg.invalid; return 64; }; _android.adb-run push "$@"; }

# @description Clear the selected device log buffers.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The log buffers were cleared.
# @exitcode 64 --serial is repeated or has no value.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb logcat.
# @example
#   android.logcat.clear --serial emulator-5554
android.logcat.clear() { _android.adb-run logcat -c "$@"; }

# @description Write the selected device log buffers once.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @stdout The current log buffers.
# @exitcode 0 The log was written.
# @exitcode 64 --serial is repeated or has no value.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb logcat.
# @example
#   android.logcat.once > device.log
android.logcat.once() { _android.adb-run logcat -d "$@"; }

# @description Stream logs from the selected device.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @stdout The device log, streamed until interrupted.
# @exitcode 0 adb logcat ended successfully.
# @exitcode 64 --serial is repeated or has no value.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb logcat.
# @example
#   android.logcat.continuous | grep -i crash
android.logcat.continuous() { _android.adb-run logcat "$@"; }

# @description Reboot the selected device.
#
# The function returns after the device has disconnected and connected again.
#
# @arg $1 integer Optional seconds to wait for the device to come back. Defaults to 60.
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The device rebooted and reconnected.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 adb is unavailable.
# @exitcode 74 The clock or sleep failed.
# @exitcode 75 The device did not reconnect in time.
# @exitcode other The status of adb reboot.
# @example
#   android.device.reboot 120 --serial emulator-5554
android.device.reboot() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local timeout=60 serial='' start='' state='' disconnected=0
  local serial_args=()
  if [[ "$#" -ge 1 && "$1" != '--serial' ]]; then timeout="$1"; shift; fi
  ( [[ "$timeout" =~ ^[1-9][0-9]*$ ]] ) || { _arg.invalid; return 64; }
  if [[ "$#" -gt 0 ]]; then
    [[ "$#" -eq 2 && "$1" == '--serial' && -n "$2" ]] || { _arg.invalid; return 64; }
    serial="$2"
    serial_args=(--serial "$serial")
  fi
  _android.adb-run reboot "${serial_args[@]}" || return "$?"
  start="$(date +%s)" || return 74
  while (( $(date +%s) - start < timeout )); do
    state="$(_android.adb-run get-state "${serial_args[@]}" 2>/dev/null)" || state=''
    if [[ "$state" == device ]]; then
      [[ "$disconnected" -eq 0 ]] || return 0
    else
      disconnected=1
    fi
    sleep 1 || return 74
  done
  return 75
}

# @description Write the first connected ADB device serial.
#
# @noargs
# @stdout The serial of the first connected device.
# @exitcode 0 The serial was written.
# @exitcode 1 No device is connected.
# @exitcode 64 An argument was given.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb devices.
# @example
#   serial="$(android.device.first)"
android.device.first() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local devices=''
  devices="$(android.device.list)" || return "$?"
  [[ -n "$devices" ]] || return 1
  printf '%s\n' "${devices%%$'\n'*}"
}

# @description List connected ADB device serials.
#
# @noargs
# @stdout One serial per line for devices in the device state.
# @exitcode 0 The serials were written; there may be none.
# @exitcode 64 An argument was given.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb devices.
# @example
#   android.device.list
android.device.list() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local devices=''
  devices="$(_android.adb-run devices)" || return "$?"
  printf '%s\n' "$devices" | awk 'NR>1 && $2=="device" {print $1}'
}

# @description Wait up to TIMEOUT_SECONDS for a path on the device; return 75 on timeout.
#
# @arg $1 string Path on the device.
# @arg $2 integer Optional seconds to wait. Defaults to 30.
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The path exists.
# @exitcode 64 The arguments are invalid.
# @exitcode 74 The clock or sleep failed.
# @exitcode 75 The path did not appear in time.
# @example
#   android.device.wait-for-path /sdcard/Download/report.json 60
android.device.wait-for-path() {
  [[ "$#" -ge 1 && "$#" -le 4 && -n "$1" ]] || { _arg.invalid; return 64; }
  local path="$1" timeout=30 start='' quoted=''
  local serial_args=()
  shift
  if [[ "$#" -gt 0 && "$1" != '--serial' ]]; then timeout="$1"; shift; fi
  ( [[ "$timeout" =~ ^[1-9][0-9]*$ ]] ) || { _arg.invalid; return 64; }
  if [[ "$#" -gt 0 ]]; then
    [[ "$#" -eq 2 && "$1" == '--serial' && -n "$2" ]] || { _arg.invalid; return 64; }
    serial_args=(--serial "$2")
  fi
  [[ "$path" != *$'\n'* && "$path" != *$'\r'* ]] || { _arg.invalid; return 64; }
  printf -v quoted '%q' "$path"
  start="$(date +%s)" || return 74
  while (( $(date +%s) - start < timeout )); do
    _android.adb-run shell "test -e $quoted" "${serial_args[@]}" >/dev/null 2>&1 && return 0
    sleep 1 || return 74
  done
  return 75
}

# @description Save one screenshot atomically and print its path.
#
# @arg $1 string Optional output PNG file. Defaults to ${WORK_DIR:-.}/STAMP/STAMP-adb-image.png.
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @stdout The path of the saved screenshot.
# @exitcode 0 The screenshot was saved.
# @exitcode 64 The arguments are invalid.
# @exitcode 74 The file could not be written.
# @exitcode 75 The device returned no image.
# @example
#   android.device.screen.capture-once ./screen.png --serial emulator-5554
android.device.screen.capture-once() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local output='' stamp='' directory='' temporary=''
  local serial_args=()
  if [[ "$#" -gt 0 && "$1" != '--serial' ]]; then output="$1"; shift; fi
  if [[ "$#" -gt 0 ]]; then
    [[ "$#" -eq 2 && "$1" == '--serial' && -n "$2" ]] || { _arg.invalid; return 64; }
    serial_args=(--serial "$2")
  fi
  if [[ -z "$output" ]]; then
    stamp="$(date +%Y%m%dT%H%M%S)" || return 74
    output="${WORK_DIR:-.}/$stamp/$stamp-adb-image.png"
  fi
  directory="$(dirname -- "$output")" || return 74
  mkdir -p -- "$directory" || return 74
  temporary="$(mktemp "$directory/.bashstock-image.XXXXXX")" || return 74
  if ! _android.adb-run exec-out screencap -p "${serial_args[@]}" >"$temporary" || [[ ! -s "$temporary" ]]; then
    rm -f -- "$temporary"
    return 75
  fi
  mv -f -- "$temporary" "$output" || { rm -f -- "$temporary"; return 74; }
  printf '%s\n' "$output"
}

# @description Select one requested device path and pull it to the host.
#
# @arg $@ string Device paths to choose from.
# @option --output-directory <DIRECTORY> Host directory to copy to. Defaults to the current directory.
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The selected path was copied.
# @exitcode 64 No path was given or an option has no value.
# @exitcode 74 The output directory could not be created.
# @exitcode other The status of the prompt or of adb pull.
# @example
#   android.device.select-and-pull /sdcard/Download /sdcard/DCIM --output-directory ./device
android.device.select-and-pull() {
  [[ "$#" -ge 1 ]] || { _arg.invalid; return 64; }
  local output='.' serial='' selected=''
  local paths=() serial_args=()
  while [[ "$#" -gt 0 ]]; do
    case "$1" in
      --output-directory) [[ "$#" -ge 2 && -n "$2" ]] || { _arg.invalid; return 64; }; output="$2"; shift 2 ;;
      --serial) [[ "$#" -ge 2 && -n "$2" && -z "$serial" ]] || { _arg.invalid; return 64; }; serial="$2"; shift 2 ;;
      --) shift; paths+=("$@"); break ;;
      *) paths+=("$1"); shift ;;
    esac
  done
  [[ "${#paths[@]}" -gt 0 ]] || { _arg.invalid; return 64; }
  [[ -z "$serial" ]] || serial_args=(--serial "$serial")
  selected="$(shell.choose-one 'Select a device path' "${paths[@]}")" || return "$?"
  mkdir -p -- "$output" || return 74
  _android.adb-run pull "$selected" "$output" "${serial_args[@]}"
}

# @description Reboot the selected device into its bootloader.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The device is rebooting into its bootloader.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb reboot.
# @example
#   android.device.bootloader.enter --serial 0123456789ABCDEF
# shellcheck disable=SC2329
android.device.bootloader.enter() {
  [[ "$#" -eq 0 || ( "$#" -eq 2 && "$1" == '--serial' && -n "$2" ) ]] || { _arg.invalid; return 64; }
  _android.adb-run reboot bootloader "$@"
}

# @description Request bootloader unlocking and wait for the device to reconnect.
#
# The unlock must be confirmed on the device. Unlocking erases user data. A
# device that stays in fastboot afterwards is rebooted.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The bootloader was unlocked and ADB reconnected.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 fastboot or adb is unavailable.
# @exitcode 74 The clock or sleep failed.
# @exitcode 75 The device did not reach fastboot or ADB in time.
# @exitcode other The status of the adb or fastboot command that failed.
# @example
#   android.device.bootloader.unlock --serial 0123456789ABCDEF
android.device.bootloader.unlock() {
  [[ "$#" -eq 0 || ( "$#" -eq 2 && "$1" == '--serial' && -n "$2" ) ]] || { _arg.invalid; return 64; }
  command -v fastboot >/dev/null 2>&1 || return 69
  local start='' ready=0
  local fastboot_args=()
  [[ "$#" -eq 0 ]] || fastboot_args=(-s "$2")
  android.device.bootloader.enter "$@" || return "$?"
  start="$(date +%s)" || return 74
  while (( $(date +%s) - start < 30 )); do
    if fastboot ${fastboot_args[@]+"${fastboot_args[@]}"} getvar version >/dev/null 2>&1; then
      ready=1
      break
    fi
    sleep 0.25 || return 74
  done
  [[ "$ready" -eq 1 ]] || return 75
  fastboot ${fastboot_args[@]+"${fastboot_args[@]}"} flashing unlock || return "$?"
  # Some bootloaders stay in fastboot after the unlock. fastboot reboot waits
  # forever for a missing device, so it is sent only while the device is listed.
  if _android.fastboot-listed "$@"; then
    fastboot ${fastboot_args[@]+"${fastboot_args[@]}"} reboot || return "$?"
  fi
  _android.wait-device 60 "$@"
}

# @description Succeed when fastboot lists the selected device, or any device without --serial.
# @internal
_android.fastboot-listed() {
  [[ "$#" -eq 0 || ( "$#" -eq 2 && "$1" == '--serial' && -n "$2" ) ]] || return 64
  local devices=''
  devices="$(fastboot devices 2>/dev/null)" || return 1
  if [[ "$#" -eq 0 ]]; then
    [[ -n "${devices}" ]]
  else
    awk -v serial="$2" '$1 == serial { found = 1 } END { exit !found }' <<<"${devices}"
  fi
}

# @description Wait for the selected device to return to the connected state.
# @internal
_android.wait-device() {
  [[ "$#" -eq 1 || ( "$#" -eq 3 && "$2" == '--serial' && -n "$3" ) ]] || return 64
  local timeout="$1" start='' state=''
  ( [[ "$timeout" =~ ^[1-9][0-9]*$ ]] ) || return 64
  shift
  start="$(date +%s)" || return 74
  while (( $(date +%s) - start < timeout )); do
    state="$(_android.adb-run get-state "$@" 2>/dev/null)" || state=''
    [[ "$state" != device ]] || return 0
    sleep 1 || return 74
  done
  return 75
}

# @description Disable dm-verity on a rooted device, reboot it, and wait until ADB reconnects.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 dm-verity is disabled and ADB reconnected.
# @exitcode 64 The arguments are invalid.
# @exitcode 74 sleep failed.
# @exitcode 75 The device did not reconnect in time.
# @exitcode other The status of the adb command that failed.
# @example
#   android.device.verity.disable && android.device.partition.remount
android.device.verity.disable() {
  [[ "$#" -eq 0 || ( "$#" -eq 2 && "$1" == '--serial' && -n "$2" ) ]] || { _arg.invalid; return 64; }
  _android.adb-run root "$@" || return "$?"
  _android.wait-device 60 "$@" || return "$?"
  _android.adb-run disable-verity "$@" || return "$?"
  _android.adb-run reboot "$@" || return "$?"
  sleep 5 || return 74
  _android.wait-device 180 "$@"
}

# @description Make the system partitions of a rooted device writable.
#
# adb root and adb remount run first, and the root file system is then
# remounted read-write.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The partitions are writable.
# @exitcode 64 The arguments are invalid.
# @exitcode 75 The device did not reconnect in time.
# @exitcode other The status of the adb command that failed.
# @example
#   android.device.partition.remount --serial emulator-5554
android.device.partition.remount() {
  [[ "$#" -eq 0 || ( "$#" -eq 2 && "$1" == '--serial' && -n "$2" ) ]] || { _arg.invalid; return 64; }
  _android.adb-run root "$@" || return "$?"
  _android.wait-device 60 "$@" || return "$?"
  _android.adb-run remount "$@" || return "$?"
  _android.adb-run shell 'mount -o rw,remount /' "$@"
}

# @description Write the selected device build fingerprint.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @stdout The value of ro.build.fingerprint.
# @exitcode 0 The value was written.
# @exitcode 64 --serial is repeated or has no value.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb shell.
# @example
#   android.device.build.fingerprint
android.device.build.fingerprint() { _android.adb-run shell getprop ro.build.fingerprint "$@"; }

# @description Write the selected device build timestamp as Unix seconds.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @stdout The value of ro.build.date.utc.
# @exitcode 0 The value was written.
# @exitcode 64 --serial is repeated or has no value.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb shell.
# @example
#   date -d "@$(android.device.build.date)"
android.device.build.date() { _android.adb-run shell getprop ro.build.date.utc "$@"; }

# @description Write the selected device active slot suffix.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @stdout The value of ro.boot.slot_suffix, such as _a; empty on devices without slots.
# @exitcode 0 The value was written.
# @exitcode 64 --serial is repeated or has no value.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb shell.
# @example
#   android.device.slot.suffix
android.device.slot.suffix() { _android.adb-run shell getprop ro.boot.slot_suffix "$@"; }

# @description Write the selected device kernel release.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @stdout The output of uname -r on the device.
# @exitcode 0 The value was written.
# @exitcode 64 --serial is repeated or has no value.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb shell.
# @example
#   android.device.build.kernel-version
android.device.build.kernel-version() { _android.adb-run shell uname -r "$@"; }

# @description Save repeated screenshots; MAX_COUNT of zero runs until interrupted.
#
# @arg $1 string Optional output directory. Defaults to ./screencap-loop.
# @arg $2 number Optional seconds between screenshots. Defaults to 1.
# @arg $3 integer Optional number of screenshots; 0 runs until interrupted. Defaults to 0.
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @stdout The path of each saved screenshot.
# @exitcode 0 The requested screenshots were saved.
# @exitcode 64 The arguments are invalid.
# @exitcode 74 The directory could not be created or sleep failed.
# @exitcode other The status of android.device.screen.capture-once.
# @example
#   android.device.screen.capture-continuous ./frames 0.5 20
android.device.screen.capture-continuous() {
  [[ "$#" -le 5 ]] || { _arg.invalid; return 64; }
  local directory='./screencap-loop' interval=1 max=0 index=0
  local serial_args=()
  if [[ "$#" -gt 0 && "$1" != '--serial' ]]; then directory="$1"; shift; fi
  if [[ "$#" -gt 0 && "$1" != '--serial' ]]; then interval="$1"; shift; fi
  if [[ "$#" -gt 0 && "$1" != '--serial' ]]; then max="$1"; shift; fi
  ( [[ "$interval" =~ ^[0-9]+([.][0-9]+)?$ && "$interval" =~ [1-9] ]] ) || { _arg.invalid; return 64; }
  ( [[ "$max" =~ ^[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  if [[ "$#" -gt 0 ]]; then
    [[ "$#" -eq 2 && "$1" == '--serial' && -n "$2" ]] || { _arg.invalid; return 64; }
    serial_args=(--serial "$2")
  fi
  mkdir -p -- "$directory" || return 74
  while [[ "$max" -eq 0 || "$index" -lt "$max" ]]; do
    android.device.screen.capture-once "$directory/screen-${index}.png" "${serial_args[@]}" || return "$?"
    index=$((index+1))
    [[ "$max" -ne 0 && "$index" -ge "$max" ]] && break
    sleep "$interval" || return 74
  done
}

# @description Write a device partition SHA-256 checksum.
#
# @arg $1 string Partition path below /dev/block.
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @stdout The output of sha256sum on the device.
# @exitcode 0 The checksum was written.
# @exitcode 64 The path or options are invalid.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb shell.
# @example
#   android.device.partition.sha256 /dev/block/by-name/boot_a
android.device.partition.sha256() {
  [[ "$#" -eq 1 || "$#" -eq 3 ]] || { _arg.invalid; return 64; }
  local path="$1"
  ( [[ "$path" =~ ^/dev/block/[A-Za-z0-9._/-]+$ && "$path" != *'..'* ]] ) || { _arg.invalid; return 64; }
  shift
  if [[ "$#" -gt 0 ]]; then
    [[ "$1" == '--serial' && -n "$2" ]] || { _arg.invalid; return 64; }
  fi
  _android.adb-run shell sha256sum "$path" "$@"
}

# @description Require a rooted ADB device for sysfs wake lock operations.
# @internal
_android.wake.require-root() {
  _android.adb-run root "$@" || return "$?"
  _android.wait-device 30 "$@" || return "$?"
  local user_id=''
  user_id="$(_android.adb-run shell id -u "$@")" || return "$?"
  [[ "$user_id" == 0 ]] || return 69
}

# @description Hold a kernel wake lock using a tag, defaulting to debug.
#
# The device must allow adb root.
#
# @arg $1 string Optional wake lock tag. Defaults to debug.
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The wake lock is held.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 adb root is unavailable or /sys/power/wake_lock is not writable.
# @exitcode other The status of the adb command that failed.
# @example
#   android.wake.lock benchmark
android.wake.lock() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local tag=debug
  if [[ "$#" -gt 0 && "$1" != '--serial' ]]; then tag="$1"; shift; fi
  ( [[ "$tag" =~ ^[A-Za-z0-9_.-]+$ ]] ) || { _arg.invalid; return 64; }
  [[ "$#" -eq 0 || ( "$#" -eq 2 && "$1" == '--serial' && -n "$2" ) ]] || { _arg.invalid; return 64; }
  _android.wake.require-root "$@" || return "$?"
  _android.adb-run shell "test -w /sys/power/wake_lock" "$@" || return 69
  _android.adb-run shell "printf '%s' '$tag' > /sys/power/wake_lock" "$@"
}

# @description Release a kernel wake lock using the same tag.
#
# The device must allow adb root.
#
# @arg $1 string Optional wake lock tag. Defaults to debug.
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @exitcode 0 The wake lock was released.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 adb root is unavailable or /sys/power/wake_unlock is not writable.
# @exitcode other The status of the adb command that failed.
# @example
#   android.wake.unlock benchmark
android.wake.unlock() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local tag=debug
  if [[ "$#" -gt 0 && "$1" != '--serial' ]]; then tag="$1"; shift; fi
  ( [[ "$tag" =~ ^[A-Za-z0-9_.-]+$ ]] ) || { _arg.invalid; return 64; }
  [[ "$#" -eq 0 || ( "$#" -eq 2 && "$1" == '--serial' && -n "$2" ) ]] || { _arg.invalid; return 64; }
  _android.wake.require-root "$@" || return "$?"
  _android.adb-run shell "test -w /sys/power/wake_unlock" "$@" || return 69
  _android.adb-run shell "printf '%s' '$tag' > /sys/power/wake_unlock" "$@"
}

# @description Print active kernel wake locks.
#
# @option --serial <SERIAL> Device serial. ADB chooses the device when omitted.
# @stdout The active wake lock tags.
# @exitcode 0 The tags were written.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 adb root is unavailable or /sys/power/wake_lock is not readable.
# @exitcode other The status of the adb command that failed.
# @example
#   android.wake.list
android.wake.list() {
  [[ "$#" -eq 0 || ( "$#" -eq 2 && "$1" == '--serial' && -n "$2" ) ]] || { _arg.invalid; return 64; }
  _android.wake.require-root "$@" || return "$?"
  _android.adb-run shell "test -r /sys/power/wake_lock" "$@" || return 69
  _android.adb-run shell "cat /sys/power/wake_lock" "$@"
}

# @description Set the default ADB device for later calls in the current shell by exporting ANDROID_SERIAL.
#
# @arg $1 string Device serial.
# @set ANDROID_SERIAL is exported in the current shell.
# @exitcode 0 The variable was set.
# @exitcode 64 The argument is not one valid serial.
# @example
#   android.device.set-default "$(android.device.first)"
android.device.set-default() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[A-Za-z0-9._:-]+$ ]] ) || { _arg.invalid; return 64; }
  export ANDROID_SERIAL="$1"
}

# @description Start the host ADB server.
#
# @noargs
# @exitcode 0 The server is running.
# @exitcode 64 An argument was given.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb start-server.
# @example
#   android.adb-server.start
android.adb-server.start() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command adb start-server; }

# @description Stop the host ADB server.
#
# @noargs
# @exitcode 0 The server stopped.
# @exitcode 64 An argument was given.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb kill-server.
# @example
#   android.adb-server.stop
android.adb-server.stop() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command adb kill-server; }

# @description Stop and then start the host ADB server.
#
# @noargs
# @exitcode 0 The server was restarted.
# @exitcode 64 An argument was given.
# @exitcode 69 adb is unavailable.
# @exitcode other The status of adb.
# @example
#   android.adb-server.restart
android.adb-server.restart() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; android.adb-server.stop || return "$?"; android.adb-server.start; }

# @description Install Android Studio with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 Android Studio is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   android.studio.install
android.studio.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask android-studio "${1:-}"
}
