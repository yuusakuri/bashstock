#!/usr/bin/env bash
# shellcheck disable=SC1091

set -euo pipefail

# Run inside a disposable Ubuntu or Fedora container.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require container os=linux root
integration.prepare-apt
if [[ -f /etc/fedora-release ]]; then
  integration.use-fedora-34-archive
  dnf install -y git curl ca-certificates python3 which xorg-x11-server-Xvfb
else
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y git curl ca-certificates python3 xvfb xauth
fi

integration.load-library
versions="$(flutter.versions)"
latest="$(printf '%s\n' "$versions" | tail -n 1)"
previous="$(printf '%s\n' "$versions" | tail -n 2 | head -n 1)"
printf 'Flutter versions: %s, %s\n' "$previous" "$latest"

# The arm64 Dart SDK of current Flutter releases needs glibc 2.34, which
# Ubuntu 18.04 and 20.04 and Fedora 34 do not provide. The amd64 SDK still
# runs there.
glibc="$(getconf GNU_LIBC_VERSION | awk '{print $2}')"
if [[ "$(uname -m)" == aarch64 ]] && [[ "$(printf '%s\n' "$glibc" 2.34 | sort -t. -k1,1n -k2,2n | head -n 1)" != 2.34 ]]; then
  status=0
  flutter.install 2>"$HOME/flutter-install.err" || status="$?"
  cat "$HOME/flutter-install.err" >&2
  [[ "$status" -eq 69 ]]
  grep -F "needs glibc" "$HOME/flutter-install.err"
  # The broken SDK is not added to PATH.
  if grep -Fq '.local/flutter/bin' "$HOME/.bashrc" 2>/dev/null; then
    exit 1
  fi
  printf 'Flutter %s needs a newer glibc than %s on arm64; the installer refused it.\n' "$latest" "$glibc"
  exit 0
fi

flutter.install
flutter.install
# A new shell finds the SDK through the startup file the installer wrote.
sdk="$(bash -c 'source "$HOME/.bashrc"; command -v flutter')"
[[ "$sdk" == "$HOME/.local/flutter/bin/flutter" ]]
# @description Write the framework version that the installed Flutter SDK reports.
#
# The first run after a switch downloads the matching Dart SDK and prints
# its progress to standard output, so only the version field is read.
flutter_version() {
  "$sdk" --version --machine 2>/dev/null | sed -n 's/.*"frameworkVersion": *"\([^"]*\)".*/\1/p'
}
[[ "$(flutter_version)" == "$latest" ]]
"$HOME/.local/flutter/bin/dart" --version

flutter.use-version "$previous"
[[ "$(flutter_version)" == "$previous" ]]
flutter.install
[[ "$(flutter_version)" == "$latest" ]]

app="$(mktemp -d)/bashstock_app"
"$sdk" create --platforms=linux "$app"
cd "$app"
"$sdk" test
source /etc/os-release
if [[ "$ID" == ubuntu && "$VERSION_ID" == 18.04 ]]; then
  # Flutter supports Linux desktop builds on Ubuntu 20.04 and later only.
  exit 0
fi
"$sdk" build linux --release
case "$(uname -m)" in
  x86_64) flutter_architecture=x64 ;;
  *) flutter_architecture=arm64 ;;
esac
bundle="$app/build/linux/$flutter_architecture/release/bundle/bashstock_app"
[[ -x "$bundle" ]]
# The application keeps running on a virtual display until the timeout stops it.
status=0
timeout 15 xvfb-run -a "$bundle" || status="$?"
[[ "$status" -eq 124 ]]
