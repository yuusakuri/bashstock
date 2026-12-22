#!/usr/bin/env bash
# shellcheck disable=SC1091

set -euo pipefail

# Install VS Code, Google Chrome, and Microsoft Edge in a disposable Ubuntu or
# Fedora container, check the VS Code version and package repository, and open
# a window of each application on a virtual X display. The container runs as
# root, so every application starts without its sandbox.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require container os=linux root
integration.prepare-apt
integration.load-library
source /etc/os-release

# @description Install the latest VS Code twice and check its version and package repository.
check_vscode_package() (
latest="$(_vscode.versions | tail -n 1)"
[[ -n "$latest" ]]
printf 'VS Code version: %s\n' "$latest"
if [[ "$ID" == ubuntu && "$VERSION_ID" == 18.04 ]]; then
  # VS Code 1.86 and later need glibc 2.28; Ubuntu 18.04 has 2.27.
  [[ "$latest" == 1.85.* ]]
fi

vscode.install
vscode.install "$latest"
if [[ "$ID" == ubuntu ]]; then
  installed="$(dpkg-query -W -f='${Version}' code)"
else
  installed="$(rpm -q --qf '%{EVR}' code)"
fi
[[ "$installed" == "$latest" ]]
if [[ "$ID" == ubuntu ]]; then
  # The package must not add a second definition of the repository.
  if grep -E '^[[:space:]]*deb[[:space:]]' /etc/apt/sources.list.d/vscode.list; then exit 1; fi
  [[ ! -e /etc/apt/trusted.gpg.d/microsoft.gpg ]]
  apt-get update 2>&1 | tee /tmp/bashstock-vscode-apt-update.log
  if grep -E '^(E|W):' /tmp/bashstock-vscode-apt-update.log; then exit 1; fi
fi

# VS Code refuses to start as root without its own sandbox and data directory.
data_directory="$(mktemp -d)"
[[ "$(code --no-sandbox --user-data-dir "$data_directory" --version | head -n 1)" == "${latest%%-*}" ]]
)

printf '== VS Code package\n'
check_vscode_package

architecture="$(uname -m)"
work="$(mktemp -d)"

if [[ "$ID" == ubuntu ]]; then
  apt-get update >/dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y xvfb xdotool >/dev/null
else
  dnf install -y xorg-x11-server-Xvfb xdotool >/dev/null
fi
Xvfb :99 -screen 0 1280x800x24 >/dev/null 2>&1 &
export DISPLAY=:99
for _ in $(seq 1 30); do
  xdotool getdisplaygeometry >/dev/null 2>&1 && break
  sleep 1
done

# @description Start an application in the background and wait for a visible window of CLASS.
expect_window() {
  local class="$1"
  shift
  "$@" >"$work/$class.log" 2>&1 &
  local pid="$!"
  # A search fails with BadWindow when a short-lived window closes while it is
  # read, so the search is repeated instead of waiting inside xdotool.
  local found=1
  for _ in $(seq 1 90); do
    if xdotool search --onlyvisible --class "$class" 2>/dev/null | grep . >/dev/null; then
      found=0
      break
    fi
    sleep 1
  done
  if [[ "$found" -ne 0 ]]; then
    tail -n 40 "$work/$class.log"
    return 1
  fi
  printf 'Window of %s is visible.\n' "$class"
  kill "$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
}

# @description Require 69 from an installer when the vendor publishes nothing for this system.
expect_unavailable() {
  local status=0
  "$@" || status="$?"
  [[ "$status" -eq 69 ]]
}

printf '== VS Code\n'
vscode.install
expect_window code code --no-sandbox --disable-gpu --user-data-dir "$work/code" --new-window

printf '== Google Chrome\n'
[[ -n "$(_chrome.versions)" ]]
chrome.install
google-chrome --version
google-chrome --headless --no-sandbox --disable-gpu --dump-dom 'data:text/html,<p>bashstock</p>' |
  grep -F '<p>bashstock</p>'
expect_window google-chrome google-chrome --no-sandbox --disable-gpu --no-first-run \
  --user-data-dir="$work/chrome" about:blank

printf '== Microsoft Edge\n'
edge_versions="$(_microsoft-edge.versions)"
if [[ "$architecture" != x86_64 ]]; then
  # Microsoft builds Edge for Linux on amd64 only.
  [[ -z "$edge_versions" ]]
  expect_unavailable microsoft-edge.install
else
  [[ -n "$edge_versions" ]]
  microsoft-edge.install
  microsoft-edge --version
  expect_window microsoft-edge microsoft-edge --no-sandbox --disable-gpu --no-first-run \
    --user-data-dir="$work/edge" about:blank
fi
