#!/usr/bin/env bats

load test_helper
bats_require_minimum_version 1.5.0

# These tests replace only external boundaries: external commands, the
# platform provider, administrator execution, and system file writes.

# @description Select the operating-system provider and release seen by the library.
use_platform() {
  PLATFORM="$1"
  OS_VERSION="${2:-}"
  OS_CODENAME="${3:-}"
  # shellcheck disable=SC2317
  _platform.identifier() { printf '%s\n' "${PLATFORM}"; }
  # shellcheck disable=SC2317
  _platform.os-release-value() {
    case "$1" in
      VERSION_ID) [[ -n "${OS_VERSION}" ]] && printf '%s\n' "${OS_VERSION}" ;;
      UBUNTU_CODENAME | VERSION_CODENAME) [[ -n "${OS_CODENAME}" ]] && printf '%s\n' "${OS_CODENAME}" ;;
      *) return 1 ;;
    esac
  }
  # shellcheck disable=SC2317
  system.operating-system() {
    if [[ "${PLATFORM}" == 'darwin' ]]; then printf 'darwin\n'; else printf 'linux\n'; fi
  }
}

# @description Record administrator commands instead of running them.
record_root_commands() {
  ROOT_LOG="${BATS_TEST_TMPDIR}/root.log"
  : >"${ROOT_LOG}"
  # shellcheck disable=SC2317
  shell.command.run-as-root() { printf '%s\n' "$*" >>"${ROOT_LOG}"; }
}

# @description Redirect system file writes below a temporary root directory.
use_fake_root() {
  FAKE_ROOT="${BATS_TEST_TMPDIR}/root"
  mkdir -p "${FAKE_ROOT}"
  # shellcheck disable=SC2317
  file.write-text() {
    mkdir -p "${FAKE_ROOT}$(dirname "$1")"
    printf '%s' "$2" >"${FAKE_ROOT}$1"
  }
}

# @description Serve downloads with curl: -o writes CURL_BODY, and -I succeeds unless the URL contains CURL_MISSING.
use_fake_curl() {
  CURL_BODY="${CURL_BODY:-body}"
  CURL_MISSING="${CURL_MISSING:-}"
  # shellcheck disable=SC2317
  curl() {
    local output='' url='' argument=''
    while [[ "$#" -gt 0 ]]; do
      case "$1" in
        -o) output="$2"; shift 2 ;;
        *) argument="$1"; shift; [[ "${argument}" != https://* ]] || url="${argument}" ;;
      esac
    done
    if [[ -n "${CURL_MISSING}" && "${url}" == *"${CURL_MISSING}"* ]]; then return 22; fi
    if [[ -n "${output}" ]]; then
      if [[ -n "${CURL_FILE:-}" ]]; then cp -- "${CURL_FILE}" "${output}"; else printf '%s' "${CURL_BODY}" >"${output}"; fi
    fi
  }
}

@test "Mozc installers choose the newest version the running release provides" {
  use_platform ubuntu 22.04 jammy
  record_root_commands
  apt-get() { :; }
  apt-cache() {
    [[ "$1" == 'madison' ]] || return 1
    printf ' %s | 2.26.4220.100+dfsg-5.2 | http://archive.ubuntu.com jammy/universe amd64 Packages\n' "$2"
    printf ' %s | 2.28.4715.102+dfsg-2.2~bpo22.04.1 | http://archive.ubuntu.com jammy-backports/universe amd64 Packages\n' "$2"
    printf ' %s | 2.26.4220.100+dfsg-5.2 | http://archive.ubuntu.com jammy/universe Sources\n' "$2"
  }
  run keyboard.mozc.server.install
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'env DEBIAN_FRONTEND=noninteractive apt-get install -y --allow-downgrades mozc-server=2.28.4715.102+dfsg-2.2~bpo22.04.1' ]

  : >"${ROOT_LOG}"
  run keyboard.mozc.ibus.install 2.26.4220.100+dfsg-5.2
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'env DEBIAN_FRONTEND=noninteractive apt-get install -y --allow-downgrades ibus-mozc=2.26.4220.100+dfsg-5.2 mozc-server=2.26.4220.100+dfsg-5.2' ]
}

@test "APT installation refreshes the package lists and installs once more after a failure" {
  use_platform ubuntu 24.04 noble
  ROOT_LOG="${BATS_TEST_TMPDIR}/root.log"
  INSTALL_FAILURES="${BATS_TEST_TMPDIR}/install-failures"
  apt-get() { :; }
  shell.command.run-as-root() {
    printf '%s\n' "$*" >>"${ROOT_LOG}"
    if [[ "$*" == *'apt-get install'* && -s "${INSTALL_FAILURES}" ]]; then
      sed -i.bak 1d "${INSTALL_FAILURES}"
      return 100
    fi
  }

  # A stale list fails once; the refreshed one succeeds.
  printf 'fail\n' >"${INSTALL_FAILURES}"
  run --separate-stderr _package.install libsndfile1
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'env DEBIAN_FRONTEND=noninteractive apt-get install -y libsndfile1
apt-get update
env DEBIAN_FRONTEND=noninteractive apt-get install -y libsndfile1' ]
  [[ "${stderr}" == *'Refreshing the APT package lists'* ]]

  # A current list installs without a refresh.
  : >"${ROOT_LOG}"
  run _package.install libsndfile1
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'env DEBIAN_FRONTEND=noninteractive apt-get install -y libsndfile1' ]

  # A second failure returns its status without a third attempt.
  : >"${ROOT_LOG}"
  printf 'fail\nfail\n' >"${INSTALL_FAILURES}"
  run _package.install libsndfile1
  [ "${status}" -eq 100 ]
  [ "$(grep -c 'apt-get install' "${ROOT_LOG}")" -eq 2 ]
}

@test "package installers use the package manager of each platform" {
  use_platform fedora 44
  record_root_commands
  dnf() { :; }
  run security.pass.install 1.7.4
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'dnf install -y pass-1.7.4' ]

  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  brew() { printf '%s\n' "$*" >>"${BREW_LOG}"; }
  run security.pass.install
  [ "${status}" -eq 0 ]
  [ "$(<"${BREW_LOG}")" = 'install pass' ]
}

@test "Debian packages install with dependencies only when the architecture matches" {
  use_platform ubuntu 24.04 noble
  record_root_commands
  apt-get() { :; }
  use_fake_curl
  dpkg() { [[ "$1" == '--print-architecture' ]] && printf 'amd64\n'; }
  dpkg-deb() { printf '%s\n' "${DEB_ARCHITECTURE}"; }

  DEB_ARCHITECTURE='arm64'
  run --separate-stderr linux.apt.deb.install-from-url https://example.invalid/tool.deb
  [ "${status}" -eq 65 ]
  [ ! -s "${ROOT_LOG}" ]

  DEB_ARCHITECTURE='amd64'
  run linux.apt.deb.install-from-url https://example.invalid/tool.deb
  [ "${status}" -eq 0 ]
  [ "$(sed -n 1p "${ROOT_LOG}")" = 'apt-get update' ]
  local install='' package=''
  install="$(sed -n 2p "${ROOT_LOG}")"
  [[ "${install}" == 'env DEBIAN_FRONTEND=noninteractive apt-get install -y /'*'/package.deb' ]]
  package="${install##* }"
  [ ! -e "${package}" ]

  : >"${ROOT_LOG}"
  DEB_ARCHITECTURE='all'
  run linux.apt.deb.install-from-url https://example.invalid/tool.deb
  [ "${status}" -eq 0 ]

  use_platform fedora 44
  run --separate-stderr linux.apt.deb.install-from-url https://example.invalid/tool.deb
  [ "${status}" -eq 69 ]
}

@test "Docker on Ubuntu registers the official repository and starts the service" {
  use_platform ubuntu 24.04 noble
  record_root_commands
  apt-get() { :; }
  systemctl() { :; }
  usermod() { :; }
  use_fake_root
  use_fake_curl
  dpkg() { [[ "$1" == '--print-architecture' ]] && printf 'arm64\n'; }
  apt-cache() { :; }
  dpkg-query() { return 1; }
  run docker.install '5:29.8.1-1~ubuntu.24.04~noble'
  [ "${status}" -eq 0 ]
  [ "$(<"${FAKE_ROOT}/etc/apt/sources.list.d/docker.sources")" = "$(printf '%s\n' \
    'Types: deb' \
    'URIs: https://download.docker.com/linux/ubuntu' \
    'Suites: noble' \
    'Components: stable' \
    'Architectures: arm64' \
    'Signed-By: /etc/apt/keyrings/docker.asc')" ]
  grep -Fqx 'env DEBIAN_FRONTEND=noninteractive apt-get install -y --allow-downgrades docker-ce=5:29.8.1-1~ubuntu.24.04~noble docker-ce-cli=5:29.8.1-1~ubuntu.24.04~noble containerd.io docker-buildx-plugin docker-compose-plugin' "${ROOT_LOG}"
  grep -Eq '^install -m 0644 .*/docker\.asc /etc/apt/keyrings/docker\.asc$' "${ROOT_LOG}"
  grep -Fqx 'systemctl enable --now docker' "${ROOT_LOG}"
  grep -Fqx "usermod -a -G docker $(id -un)" "${ROOT_LOG}"
}

@test "Docker on Ubuntu keeps docker.io until the replacement can be installed" {
  use_platform ubuntu 24.04 noble
  record_root_commands
  apt-get() { :; }
  use_fake_root
  use_fake_curl
  dpkg() { [[ "$1" == '--print-architecture' ]] && printf 'arm64\n'; }
  dpkg-query() { [[ "${*: -1}" == docker.io ]] && printf 'install ok installed'; }

  # The requested version is missing, so nothing is removed.
  apt-cache() { return 100; }
  run --separate-stderr docker.install '5:1.0.0-1~ubuntu.24.04~noble'
  [ "${status}" -eq 69 ]
  ! grep -q 'apt-get remove' "${ROOT_LOG}" || false

  # The installation fails after docker.io was removed, so docker.io returns.
  apt-cache() { :; }
  : >"${ROOT_LOG}"
  shell.command.run-as-root() {
    printf '%s\n' "$*" >>"${ROOT_LOG}"
    [[ "$*" != *'install -y'*docker-ce* ]]
  }
  run docker.install
  [ "${status}" -ne 0 ]
  grep -Fqx 'env DEBIAN_FRONTEND=noninteractive apt-get remove -y docker.io' "${ROOT_LOG}"
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'env DEBIAN_FRONTEND=noninteractive apt-get install -y docker.io' ]
  ! grep -q 'systemctl enable' "${ROOT_LOG}"
}

@test "Docker on Ubuntu changes nothing when the repository lacks the release" {
  use_platform ubuntu 18.04 bionic
  record_root_commands
  use_fake_root
  CURL_MISSING='/dists/bionic/'
  use_fake_curl
  dpkg() { [[ "$1" == '--print-architecture' ]] && printf 'amd64\n'; }
  run --separate-stderr docker.install
  [ "${status}" -eq 69 ]
  [ ! -s "${ROOT_LOG}" ]
  [ ! -e "${FAKE_ROOT}/etc/apt/sources.list.d/docker.sources" ]
}

@test "Docker installation propagates repository write failures before installing Docker" {
  record_root_commands
  use_fake_curl
  apt-get() { :; }
  dnf() { :; }
  file.write-text() { return 77; }
  dpkg() { printf 'arm64\n'; }
  use_platform ubuntu 18.04 bionic
  run docker.install
  [ "${status}" -eq 77 ]
  ! grep -q 'install -y.*docker-ce' "${ROOT_LOG}" || false

  : >"${ROOT_LOG}"
  use_platform fedora 34
  run docker.install
  [ "${status}" -eq 77 ]
  ! grep -q '^dnf install ' "${ROOT_LOG}"
}

@test "Claude Desktop installs from Anthropic's repository only with the published signing key" {
  use_platform ubuntu 24.04 noble
  record_root_commands
  apt-get() { :; }
  use_fake_root
  use_fake_curl
  dpkg() { [[ "$1" == '--print-architecture' ]] && printf 'arm64\n'; }
  gpg() {
    printf 'pub:-:4096:1:BAA929FF1A7ECACE:1774907248:::-:::scESC::::::23::0:\n'
    printf 'fpr:::::::::%s:\n' "${KEY_FINGERPRINT}"
    printf 'sub:-:4096:1:0123456789ABCDEF:1774907248::::::s::::::23:\n'
    printf 'fpr:::::::::0000000000000000000000000123456789ABCDEF:\n'
  }

  KEY_FINGERPRINT='0000000000000000000000000000000000000000'
  run --separate-stderr claude-desktop.install
  [ "${status}" -eq 65 ]
  [ ! -e "${FAKE_ROOT}/etc/apt/sources.list.d/claude-desktop.list" ]
  ! grep -q 'claude-desktop' "${ROOT_LOG}" || false

  : >"${ROOT_LOG}"
  KEY_FINGERPRINT='31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE'
  run claude-desktop.install 2.31226.1
  [ "${status}" -eq 64 ]
  run claude-desktop.install
  [ "${status}" -eq 0 ]
  [ "$(<"${FAKE_ROOT}/etc/apt/sources.list.d/claude-desktop.list")" = 'deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/claude-desktop-archive-keyring.asc] https://downloads.claude.ai/claude-desktop/apt/stable stable main' ]
  grep -Eq '^install -m 0644 .*/key\.asc /usr/share/keyrings/claude-desktop-archive-keyring\.asc$' "${ROOT_LOG}"
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'env DEBIAN_FRONTEND=noninteractive apt-get install -y claude-desktop' ]
}

@test "Claude Desktop changes nothing on unsupported releases and CPUs" {
  record_root_commands
  use_fake_root
  dpkg() { [[ "$1" == '--print-architecture' ]] && printf '%s\n' "${ARCHITECTURE}"; }

  ARCHITECTURE='amd64'
  use_platform ubuntu 20.04 focal
  run --separate-stderr claude-desktop.install
  [ "${status}" -eq 69 ]

  use_platform fedora 44
  run --separate-stderr claude-desktop.install
  [ "${status}" -eq 69 ]

  ARCHITECTURE='armhf'
  use_platform ubuntu 24.04 noble
  run --separate-stderr claude-desktop.install
  [ "${status}" -eq 69 ]

  [ ! -s "${ROOT_LOG}" ]
  [ ! -e "${FAKE_ROOT}/etc/apt/sources.list.d/claude-desktop.list" ]
}

@test "Claude Desktop and the AI command-line and desktop apps use Homebrew casks on macOS" {
  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  brew() { printf '%s\n' "$*" >>"${BREW_LOG}"; }
  run claude-desktop.install
  [ "${status}" -eq 0 ]
  run claude-code.install
  [ "${status}" -eq 0 ]
  run codex.install
  [ "${status}" -eq 0 ]
  run chatgpt.install
  [ "${status}" -eq 0 ]
  [ "$(<"${BREW_LOG}")" = $'install --cask claude\ninstall --cask claude-code\ninstall --cask codex\ninstall --cask chatgpt' ]
}

@test "Claude Code installs from Anthropic's signed repository on Ubuntu and Fedora" {
  use_platform ubuntu 24.04 noble
  record_root_commands
  apt-get() { :; }
  use_fake_root
  use_fake_curl
  dpkg() { [[ "$1" == '--print-architecture' ]] && printf 'arm64\n'; }
  gpg() {
    printf 'pub:-:4096:1:BAA929FF1A7ECACE:1774907248:::-:::scESC::::::23::0:\n'
    printf 'fpr:::::::::%s:\n' "${KEY_FINGERPRINT}"
  }

  KEY_FINGERPRINT='0000000000000000000000000000000000000000'
  run --separate-stderr claude-code.install
  [ "${status}" -eq 65 ]
  [ ! -e "${FAKE_ROOT}/etc/apt/sources.list.d/claude-code.list" ]
  ! grep -q 'claude-code' "${ROOT_LOG}" || false

  : >"${ROOT_LOG}"
  KEY_FINGERPRINT='31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE'
  run claude-code.install 2.1.287-1
  [ "${status}" -eq 64 ]
  run claude-code.install
  [ "${status}" -eq 0 ]
  [ "$(<"${FAKE_ROOT}/etc/apt/sources.list.d/claude-code.list")" = 'deb [signed-by=/etc/apt/keyrings/claude-code.asc] https://downloads.claude.ai/claude-code/apt/stable stable main' ]
  grep -Eq '^install -m 0644 .*/claude-code\.asc /etc/apt/keyrings/claude-code\.asc$' "${ROOT_LOG}"
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'env DEBIAN_FRONTEND=noninteractive apt-get install -y claude-code' ]

  use_platform fedora 44
  : >"${ROOT_LOG}"
  dnf() { :; }
  uname() { [[ "$1" == '-m' ]] && printf 'x86_64\n'; }
  run claude-code.install
  [ "${status}" -eq 0 ]
  grep -Fxq 'gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-claude-code' "${FAKE_ROOT}/etc/yum.repos.d/claude-code.repo"
  grep -Fxq 'baseurl=https://downloads.claude.ai/claude-code/rpm/stable' "${FAKE_ROOT}/etc/yum.repos.d/claude-code.repo"
  grep -Fxq 'gpgcheck=1' "${FAKE_ROOT}/etc/yum.repos.d/claude-code.repo"
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'dnf install -y claude-code' ]

  use_platform ubuntu 18.04 bionic
  : >"${ROOT_LOG}"
  run --separate-stderr claude-code.install
  [ "${status}" -eq 69 ]
  [ ! -s "${ROOT_LOG}" ]
}

@test "Codex on Linux runs OpenAI's installer without prompts" {
  use_platform ubuntu 22.04 jammy
  export HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${HOME}"
  uname() { [[ "$1" == '-m' ]] && printf '%s\n' "${MACHINE}"; }
  CURL_BODY='printf "%s|%s|%s\n" "${CODEX_NON_INTERACTIVE}" "$#" "${PATH}" >"${HOME}/installer.log"
mkdir -p "${HOME}/.local/bin"
printf "#!/bin/sh\necho codex-cli 0.162.1\n" >"${HOME}/.local/bin/codex"
chmod +x "${HOME}/.local/bin/codex"'
  use_fake_curl

  MACHINE='x86_64'
  run codex.install
  [ "${status}" -eq 0 ]
  [ "${lines[${#lines[@]} - 1]}" = 'codex-cli 0.162.1' ]
  IFS='|' read -r interactive count path <"${HOME}/installer.log"
  [ "${interactive}" = 1 ]
  [ "${count}" = 0 ]
  [[ ":${path}:" == *":${HOME}/.local/bin:"* ]]
  grep -Fq "${HOME}/.local/bin" "${HOME}/.bashrc"

  run codex.install 0.162.1
  [ "${status}" -eq 64 ]
  MACHINE='armv7l'
  rm -f "${HOME}/installer.log"
  run --separate-stderr codex.install
  [ "${status}" -eq 69 ]
  [ ! -e "${HOME}/installer.log" ]
}

@test "ChatGPT installs OpenAI's newest package and refuses unsupported releases" {
  record_root_commands
  apt-get() { :; }
  dpkg() { [[ "$1" == '--print-architecture' ]] && printf 'amd64\n'; }
  dpkg-deb() { printf 'amd64\n'; }
  use_fake_curl
  CURL_URLS="${BATS_TEST_TMPDIR}/curl-urls.log"
  eval "original_$(declare -f curl)"
  curl() { printf '%s\n' "${@: -1}" >>"${CURL_URLS}"; original_curl "$@"; }

  use_platform ubuntu 22.04 jammy
  run --separate-stderr chatgpt.install
  [ "${status}" -eq 69 ]
  [ ! -s "${ROOT_LOG}" ]

  use_platform ubuntu 24.04 noble
  run chatgpt.install 26.1007.71326
  [ "${status}" -eq 64 ]
  run chatgpt.install
  [ "${status}" -eq 0 ]
  grep -Fxq 'https://persistent.oaistatic.com/codex-app-prod/linux/deb/latest/chatgpt_amd64.deb' "${CURL_URLS}"
  [[ "$(tail -n 1 "${ROOT_LOG}")" == 'env DEBIAN_FRONTEND=noninteractive apt-get install -y '*'/package.deb' ]]

  use_platform fedora 44
  : >"${ROOT_LOG}"
  uname() { [[ "$1" == '-m' ]] && printf 'x86_64\n'; }
  dnf() { :; }
  run chatgpt.install
  [ "${status}" -eq 0 ]
  [[ "$(<"${ROOT_LOG}")" == 'dnf install -y '*'/chatgpt.x86_64.rpm' ]]
  grep -Fxq 'https://persistent.oaistatic.com/codex-app-prod/linux/rpm/latest/chatgpt.x86_64.rpm' "${CURL_URLS}"

  use_platform fedora 42
  : >"${ROOT_LOG}"
  run --separate-stderr chatgpt.install
  [ "${status}" -eq 69 ]
  [ ! -s "${ROOT_LOG}" ]
}

@test "ChatGPT launchers get native Wayland while keeping their arguments and actions" {
  unset XDG_DATA_HOME XDG_CONFIG_HOME
  local applications="${BATS_TEST_TMPDIR}/applications"
  local user_entry="${HOME}/.local/share/applications/chatgpt.desktop"
  local autostart="${HOME}/.config/autostart/chatgpt.desktop"
  mkdir -p "${applications}" "${HOME}/.config/autostart"
  printf '%s\n' '[Desktop Entry]' 'Name=ChatGPT' 'Exec=/usr/bin/chatgpt %U' '' \
    '[Desktop Action new-chat]' 'Exec=/usr/bin/chatgpt --new-chat' >"${applications}/chatgpt.desktop"
  printf '%s\n' '[Desktop Entry]' 'Exec=chatgpt --hidden' >"${autostart}"

  # Outside a Wayland session nothing is written.
  XDG_SESSION_TYPE=x11 WAYLAND_DISPLAY='' _chatgpt.configure-wayland-launchers "${applications}"
  [ ! -e "${user_entry}" ]

  export XDG_SESSION_TYPE=wayland WAYLAND_DISPLAY=wayland-0
  _chatgpt.configure-wayland-launchers "${applications}"
  [ "$(<"${user_entry}")" = $'[Desktop Entry]\nX-BashStock-Managed=true\nName=ChatGPT\nExec=/usr/bin/chatgpt --ozone-platform=wayland %U\n\n[Desktop Action new-chat]\nExec=/usr/bin/chatgpt --ozone-platform=wayland --new-chat' ]
  [ "$(<"${autostart}")" = $'[Desktop Entry]\nExec=chatgpt --ozone-platform=wayland --hidden' ]

  # A package update reaches BashStock's copy, and a second run adds no second flag.
  printf '%s\n' '[Desktop Entry]' 'Name=ChatGPT 2' 'Exec=/usr/bin/chatgpt %U' '' \
    '[Desktop Action new-chat]' 'Exec=/usr/bin/chatgpt --new-chat' >"${applications}/chatgpt.desktop"
  _chatgpt.configure-wayland-launchers "${applications}"
  grep -Fxq 'Name=ChatGPT 2' "${user_entry}"
  [ "$(grep -c -- '--ozone-platform' "${user_entry}")" -eq 2 ]
  [ "$(<"${autostart}")" = $'[Desktop Entry]\nExec=chatgpt --ozone-platform=wayland --hidden' ]

  # A launcher the user wrote is edited in place, not replaced.
  printf '%s\n' '[Desktop Entry]' 'Name=Mine' 'Exec=/opt/ChatGPT/chatgpt --profile work' >"${user_entry}"
  _chatgpt.configure-wayland-launchers "${applications}"
  [ "$(<"${user_entry}")" = $'[Desktop Entry]\nName=Mine\nExec=/opt/ChatGPT/chatgpt --ozone-platform=wayland --profile work' ]

  # An unrecognized command is reported without failing.
  printf '%s\n' '[Desktop Entry]' 'Exec=env FOO=1 /opt/other %U' >"${user_entry}"
  run --separate-stderr _chatgpt.configure-wayland-launchers "${applications}"
  [ "${status}" -eq 0 ]
  [[ "${stderr}" == *"No ChatGPT Exec= line was found in ${user_entry}"* ]]

  # A package without the expected launcher name is still found, and none at all is only reported.
  rm -f "${user_entry}"
  mv "${applications}/chatgpt.desktop" "${applications}/com.openai.ChatGPT.desktop"
  _chatgpt.configure-wayland-launchers "${applications}"
  grep -Fxq 'Exec=/usr/bin/chatgpt --ozone-platform=wayland %U' "${HOME}/.local/share/applications/com.openai.ChatGPT.desktop"
  rm -f "${applications}/com.openai.ChatGPT.desktop"
  run --separate-stderr _chatgpt.configure-wayland-launchers "${applications}"
  [ "${status}" -eq 0 ]
  [[ "${stderr}" == *'The ChatGPT launcher was not found'* ]]

  # Custom XDG directories hold the launcher and autostart entry the desktop uses.
  printf '%s\n' '[Desktop Entry]' 'Exec=/usr/bin/chatgpt %U' >"${applications}/chatgpt.desktop"
  export XDG_DATA_HOME="${BATS_TEST_TMPDIR}/data" XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/config"
  mkdir -p "${XDG_CONFIG_HOME}/autostart"
  printf '%s\n' '[Desktop Entry]' 'Exec=chatgpt --hidden' >"${XDG_CONFIG_HOME}/autostart/chatgpt.desktop"
  _chatgpt.configure-wayland-launchers "${applications}"
  grep -Fxq 'Exec=/usr/bin/chatgpt --ozone-platform=wayland %U' "${XDG_DATA_HOME}/applications/chatgpt.desktop"
  grep -Fxq 'Exec=chatgpt --ozone-platform=wayland --hidden' "${XDG_CONFIG_HOME}/autostart/chatgpt.desktop"
}

@test "Electron Wayland preference stores only the legacy hint and never the session type" {
  local file="${HOME}/.config/environment.d/90-bashstock-electron-wayland.conf"
  SYSTEMCTL_LOG="${BATS_TEST_TMPDIR}/systemctl.log"
  system.operating-system() { printf 'linux\n'; }
  systemctl() {
    if [[ "$1" == '--version' ]]; then printf 'systemd 255 (255.4)\n'; return 0; fi
    printf '%s\n' "$*" >>"${SYSTEMCTL_LOG}"
  }

  XDG_SESSION_TYPE=x11 WAYLAND_DISPLAY='' electron.wayland.enable
  [ ! -e "${file}" ]

  XDG_SESSION_TYPE=wayland WAYLAND_DISPLAY=wayland-0 electron.wayland.enable 2>/dev/null
  [ "$(<"${file}")" = 'ELECTRON_OZONE_PLATFORM_HINT=wayland' ]
  grep -Fxq -- '--user set-environment ELECTRON_OZONE_PLATFORM_HINT=wayland' "${SYSTEMCTL_LOG}"

  : >"${SYSTEMCTL_LOG}"
  electron.wayland.disable
  [ ! -e "${file}" ]
  grep -Fxq -- '--user unset-environment ELECTRON_OZONE_PLATFORM_HINT' "${SYSTEMCTL_LOG}"
  ! grep -q 'XDG_SESSION_TYPE' "${SYSTEMCTL_LOG}" || false

  # Without systemd nothing is written and the manual step is reported.
  command() {
    if [[ "$1" == '-v' && "$2" == 'systemctl' ]]; then return 1; fi
    builtin command "$@"
  }
  export XDG_SESSION_TYPE=wayland WAYLAND_DISPLAY=wayland-0
  run --separate-stderr electron.wayland.enable
  unset -f command
  [ "${status}" -eq 0 ]
  [[ "${stderr}" == *'systemd is not available'* ]]
  [ ! -e "${file}" ]
}

@test "Docker on Fedora accepts the engine epoch without imposing it on the CLI" {
  use_platform fedora 43
  record_root_commands
  use_fake_root
  CURL_BODY=$'[docker-ce-stable]\nname=Docker CE Stable\n'
  use_fake_curl
  dnf() { :; }
  systemctl() { :; }
  usermod() { :; }
  run docker.install '3:29.8.0-1.fc43'
  [ "${status}" -eq 0 ]
  grep -Fqx 'dnf install -y docker-ce-3:29.8.0-1.fc43 docker-ce-cli-29.8.0-1.fc43 containerd.io docker-buildx-plugin docker-compose-plugin' "${ROOT_LOG}"
  grep -Fqx 'systemctl enable --now docker' "${ROOT_LOG}"
  grep -Fqx "usermod -a -G docker $(id -un)" "${ROOT_LOG}"
}

@test "Docker on Fedora removes only legacy packages installed under their own names" {
  use_platform fedora 43
  record_root_commands
  use_fake_root
  CURL_BODY=$'[docker-ce-stable]\nname=Docker CE Stable\n'
  use_fake_curl
  dnf() { :; }
  systemctl() { :; }
  usermod() { :; }
  # docker-ce provides docker-engine; only the legacy docker package is installed by its name.
  rpm() { [[ "$1" == -q && "$2" == docker ]]; }
  run docker.install
  [ "${status}" -eq 0 ]
  grep -Fqx 'dnf remove -y docker' "${ROOT_LOG}"
  [ "$(grep -c '^dnf remove' "${ROOT_LOG}")" -eq 1 ]
}

@test "Docker on Fedora installs the official Buildx plugin when no RPM is available" {
  use_platform fedora 34
  record_root_commands
  use_fake_root
  use_fake_curl
  dnf() {
    if [[ "$1" == 'list' && "$2" == '--available' ]]; then return 1; fi
  }
  uname() { [[ "$1" == '-m' ]] && printf 'aarch64\n'; }
  systemctl() { :; }
  usermod() { :; }
  run docker.install
  [ "${status}" -eq 0 ]
  grep -Fqx 'dnf install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin' "${ROOT_LOG}"
  grep -Fqx 'dnf upgrade -y docker-ce docker-ce-cli containerd.io docker-compose-plugin' "${ROOT_LOG}"
  grep -Eq '^install -m 0755 .*/docker-buildx /usr/local/lib/docker/cli-plugins/docker-buildx$' "${ROOT_LOG}"
}

@test "VS Code versions on Fedora list only builds for the running CPU" {
  use_platform fedora 44
  uname() { [[ "$1" == '-m' ]] && printf 'aarch64\n'; }
  dnf() {
    [[ " $* " == *' --arch=aarch64,noarch '* ]] || return 1
    printf '1.141.0-1791276900\n'
  }
  run vscode.versions
  [ "${status}" -eq 0 ]
  [ "${output}" = '1.141.0-1791276900' ]
}

@test "Docker versions order epoch releases after legacy releases" {
  use_platform ubuntu 18.04 bionic
  dpkg() { printf 'arm64\n'; }
  CURL_BODY=$'Package: docker-ce\nVersion: 5:24.0.2-1~ubuntu.18.04~bionic\nFilename: newest.deb\n\nPackage: docker-ce\nVersion: 18.06.3~ce~3-0~ubuntu\nFilename: legacy.deb\n\nPackage: docker-ce\nVersion: 5:24.0.1-1~ubuntu.18.04~bionic\nFilename: previous.deb\n'
  use_fake_curl
  run docker.versions
  [ "${status}" -eq 0 ]
  [ "${output}" = $'18.06.3~ce~3-0~ubuntu\n5:24.0.1-1~ubuntu.18.04~bionic\n5:24.0.2-1~ubuntu.18.04~bionic' ]
}

@test "Docker on Fedora upgrades installed packages only when no version is requested" {
  use_platform fedora 43
  record_root_commands
  use_fake_root
  use_fake_curl
  dnf() { :; }
  systemctl() { :; }
  usermod() { :; }
  run docker.install
  [ "${status}" -eq 0 ]
  grep -Fqx 'dnf upgrade -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin' "${ROOT_LOG}"

  : >"${ROOT_LOG}"
  run docker.install '3:29.8.0-1.fc43'
  [ "${status}" -eq 0 ]
  ! grep -q '^dnf upgrade ' "${ROOT_LOG}"
}

@test "Docker on Ubuntu permits downgrades only for explicit versions" {
  use_platform ubuntu 22.04 jammy
  record_root_commands
  use_fake_root
  use_fake_curl
  apt-get() { :; }
  systemctl() { :; }
  usermod() { :; }
  dpkg() { printf 'arm64\n'; }
  apt-cache() { :; }
  dpkg-query() { return 1; }
  run docker.install
  [ "${status}" -eq 0 ]
  grep -Fqx 'env DEBIAN_FRONTEND=noninteractive apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin' "${ROOT_LOG}"
  ! grep -q -- '--allow-downgrades' "${ROOT_LOG}" || false

  : >"${ROOT_LOG}"
  run docker.install '5:29.8.0-1~ubuntu.22.04~jammy'
  [ "${status}" -eq 0 ]
  grep -Fqx 'env DEBIAN_FRONTEND=noninteractive apt-get install -y --allow-downgrades docker-ce=5:29.8.0-1~ubuntu.22.04~jammy docker-ce-cli=5:29.8.0-1~ubuntu.22.04~jammy containerd.io docker-buildx-plugin docker-compose-plugin' "${ROOT_LOG}"
}

@test "Docker on macOS requires Colima or Rancher Desktop to be running" {
  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  brew() { printf '%s\n' "$*" >>"${BREW_LOG}"; }
  colima() { return 1; }
  pgrep() { return 1; }
  run --separate-stderr docker.install
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'Colima or Rancher Desktop'* ]]
  [ ! -e "${BREW_LOG}" ]
}

@test "Colima installation starts Colima only when it is not running" {
  use_platform darwin
  COLIMA_LOG="${BATS_TEST_TMPDIR}/colima.log"
  brew() { :; }
  colima() {
    case "$1" in
      status) return "${COLIMA_STATUS}" ;;
      start) printf 'start\n' >>"${COLIMA_LOG}" ;;
    esac
  }
  COLIMA_STATUS=0
  run docker.colima.install
  [ "${status}" -eq 0 ]
  [ ! -e "${COLIMA_LOG}" ]
  COLIMA_STATUS=1
  sysctl() { printf '1\n'; }
  run docker.colima.install --no-start
  [ "${status}" -eq 0 ]
  [ ! -e "${COLIMA_LOG}" ]
  run docker.colima.install
  [ "${status}" -eq 0 ]
  [ "$(<"${COLIMA_LOG}")" = 'start' ]

  # Without Hypervisor.framework the VM cannot boot, so Colima is not started.
  : >"${COLIMA_LOG}"
  sysctl() { printf '0\n'; }
  run --separate-stderr docker.colima.install
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'Hypervisor.framework'* ]]
  [ ! -s "${COLIMA_LOG}" ]
}

@test "Homebrew casks accept only the current version and start Rancher Desktop" {
  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  OPEN_LOG="${BATS_TEST_TMPDIR}/open.log"
  brew() {
    if [[ "$1" == 'info' ]]; then
      printf '{"casks":[{"version":"1.20.0"}]}'
      return 0
    fi
    printf '%s\n' "$*" >>"${BREW_LOG}"
  }
  open() { printf '%s\n' "$*" >>"${OPEN_LOG}"; }
  run --separate-stderr docker.rancher-desktop.install 1.19.0
  [ "${status}" -eq 69 ]
  [ ! -e "${BREW_LOG}" ]
  run docker.rancher-desktop.install
  [ "${status}" -eq 0 ]
  [ "$(<"${BREW_LOG}")" = 'install --cask rancher' ]
  # open runs in the background, so wait briefly for its record.
  for _ in $(seq 50); do [ -s "${OPEN_LOG}" ] && break; sleep 0.1; done
  # An installed application is opened by its path, otherwise by its name.
  if [[ -d '/Applications/Rancher Desktop.app' ]]; then
    [ "$(<"${OPEN_LOG}")" = '/Applications/Rancher Desktop.app' ]
  else
    [ "$(<"${OPEN_LOG}")" = '-a Rancher Desktop' ]
  fi

  # An open that waits for a first-launch confirmation does not block the install.
  open() { sleep 30; }
  SECONDS=0
  run docker.rancher-desktop.install
  [ "${status}" -eq 0 ]
  [ "${SECONDS}" -lt 10 ]
}

@test "Rancher Desktop refuses Ubuntu and Fedora releases that its packages do not support" {
  use_platform ubuntu 20.04 focal
  record_root_commands
  run --separate-stderr docker.rancher-desktop.install
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'Rancher Desktop requires Ubuntu 22.04 or later.'* ]]
  [ ! -s "${ROOT_LOG}" ]

  # Its rdctl needs glibc 2.34, which Fedora 34 lacks.
  use_platform fedora 34
  run --separate-stderr docker.rancher-desktop.install
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'Rancher Desktop requires Fedora 35 or later.'* ]]
  [ ! -s "${ROOT_LOG}" ]
}

@test "Rancher Desktop on Fedora uses the Fedora build and names the newest version" {
  use_platform fedora 44
  local write_log="${BATS_TEST_TMPDIR}/writes.log"
  _package.dnf-register-repository() { printf '%s\n%s' "$1" "$2" >"${write_log}.repo"; }
  _package.rpm-repository-versions() { printf '%s\n' "$1" >"${write_log}.query"; printf '1.23.1-3.1\n1.24.0-2.1\n'; }
  _package.install-version() { printf '%s\n' "$*" >"${write_log}.install"; }
  _docker.rancher-desktop.start-linux() { :; }
  [[ -w /dev/kvm ]] || user.add-to-group() { :; }

  run docker.rancher-desktop.install
  [ "${status}" -eq 0 ]
  # The rpm repository is built for openSUSE and left Fedora with version 1.2.1.
  grep -Fqx 'baseurl=https://download.opensuse.org/repositories/isv:/Rancher:/stable/fedora/' "${write_log}.repo"
  [ "$(<"${write_log}.query")" = 'https://download.opensuse.org/repositories/isv:/Rancher:/stable/fedora/' ]
  # dnf install keeps an installed older package, so the newest version is named.
  [ "$(<"${write_log}.install")" = 'rancher-desktop 1.24.0-2.1' ]
}

@test "Node.js on Ubuntu lists complete OS versions and rejects unavailable versions" {
  use_platform ubuntu 24.04 noble
  record_root_commands
  apt-cache() {
    printf ' nodejs | 18.19.1+dfsg-6ubuntu5 | http://archive.ubuntu.com noble/universe amd64 Packages\n'
  }
  run node.versions os
  [ "${status}" -eq 0 ]
  [ "${output}" = '18.19.1' ]
  run --separate-stderr node.install 22.0.0 os
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'Node.js 22.0.0 is unavailable from os.'* ]]
  [ ! -s "${ROOT_LOG}" ]
}

@test "Node.js official versions include complete stable releases for the CPU" {
  use_platform ubuntu 18.04 bionic
  CURL_BODY='[{"version":"v16.20.2","files":["linux-arm64"]},{"version":"v18.19.1","files":["linux-x64"]},{"version":"v17.0.0-rc1","files":["linux-arm64"]}]'
  curl() { printf '%s' "$CURL_BODY"; }
  uname() { [[ "$1" == '-m' ]] && printf 'aarch64\n'; }
  run node.versions official
  [ "${status}" -eq 0 ]
  [ "${output}" = '16.20.2' ]
}

@test "Go installs from the Fedora package source and returns to the newest version" {
  use_platform fedora 44
  record_root_commands
  dnf() { :; }
  _package.versions() { printf '1.26.1-1.fc44\n1.26.10-1.fc44\n'; }
  run go.install 1.26.1
  [ "${status}" -eq 0 ]
  # dnf install keeps an installed older golang, so an omitted version names the newest.
  run go.install
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = $'dnf install -y golang-1.26.1\ndnf install -y golang-1.26.10' ]
}

@test "Go on Ubuntu selects a versioned package through /usr/local/bin and removes only its own links" {
  use_platform ubuntu 24.04 noble
  record_root_commands
  go.repository.register() { :; }
  _package.install() { printf 'install %s\n' "$*" >>"${ROOT_LOG}"; }
  readlink() { printf '/usr/lib/go-1.25/bin/%s\n' "${1##*/}"; }

  run go.install 1.25
  [ "${status}" -eq 69 ]
  [[ "${output}" == *'golang-1.25 did not install /usr/lib/go-1.25/bin/go.'* ]]

  : >"${ROOT_LOG}"
  run go.install
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = $'install golang\nrm -f -- /usr/local/bin/go\nrm -f -- /usr/local/bin/gofmt' ]

  : >"${ROOT_LOG}"
  readlink() { printf '/opt/custom/bin/%s\n' "${1##*/}"; }
  run go.install
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'install golang' ]
}

@test "Microsoft Edge on Ubuntu installs the newest package the C library can run" {
  use_platform ubuntu 24.04 noble
  CURL_FILE="${BATS_TEST_TMPDIR}/Packages.gz"
  printf '%s\n' \
    'Package: microsoft-edge-stable' 'Version: 153.0.1-1' 'Depends: libc6 (>= 2.17)' 'Filename: pool/main/m/edge_153.0.1-1_amd64.deb' '' \
    'Package: microsoft-edge-stable' 'Version: 154.0.2-1' 'Depends: libc6 (>= 2.17)' 'Filename: pool/main/m/edge_154.0.2-1_amd64.deb' '' \
    'Package: microsoft-edge-stable' 'Version: 155.0.1-1' 'Depends: libc6 (>= 2.42)' 'Filename: pool/main/m/edge_155.0.1-1_amd64.deb' '' \
    'Package: microsoft-edge-beta' 'Version: 156.0.1-1' 'Filename: pool/main/m/beta_156.0.1-1_amd64.deb' |
    gzip -c >"${CURL_FILE}"
  use_fake_curl
  dpkg() {
    case "$1" in
      --print-architecture) printf 'amd64\n' ;;
      --compare-versions) [[ "$(printf '%s\n%s\n' "$2" "$4" | sort -V | tail -n 1)" == "$2" ]] ;;
    esac
  }
  dpkg-query() { printf '2.39-0ubuntu8'; }
  linux.apt.deb.install-from-url() { printf '%s\n' "$*"; }
  run microsoft-edge.versions
  [ "${output}" = $'153.0.1-1\n154.0.2-1' ]
  run microsoft-edge.install
  [ "${status}" -eq 0 ]
  [ "${output}" = 'https://packages.microsoft.com/repos/edge/pool/main/m/edge_154.0.2-1_amd64.deb' ]
  run microsoft-edge.install 153.0.1-1
  [ "${output}" = 'https://packages.microsoft.com/repos/edge/pool/main/m/edge_153.0.1-1_amd64.deb' ]
  run --separate-stderr microsoft-edge.install 155.0.1-1
  [ "${status}" -eq 69 ]
}

@test "Microsoft Edge refuses a CPU without published Linux packages" {
  use_platform fedora 44
  record_root_commands
  uname() { [[ "$1" == '-m' ]] && printf 'aarch64\n'; }
  dnf() { :; }
  run --separate-stderr microsoft-edge.install
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'No Microsoft Edge version can run on this system.'* ]]
  [ ! -s "${ROOT_LOG}" ]
}

@test "APT package search selects the package with the newest version suffix" {
  use_platform ubuntu 24.04 noble
  apt-cache() {
    case "$1" in
      pkgnames) printf '%s\n' openjdk-21-jdk openjdk-8-jdk openjdk-17-jdk openjdk-lts ;;
      policy)
        shift
        local name=''
        for name in "$@"; do printf '%s:\n  Installed: (none)\n  Candidate: 1.0-%s\n' "${name}" "${name}"; done
        ;;
    esac
  }
  run linux.apt.package.latest openjdk-
  [ "${status}" -eq 0 ]
  [ "${output}" = 'openjdk-21-jdk' ]
}

@test "LANG1 and LANG2 become henkan and muhenkan for selected USB keyboards" {
  use_platform ubuntu 24.04 noble
  record_root_commands
  use_fake_root
  systemd-hwdb() { :; }
  udevadm() { :; }
  local hwdb="${BATS_TEST_TMPDIR}/root/etc/udev/hwdb.d/90-bashstock-ime-keys.hwdb"

  run linux.keyboard.map-lang-to-henkan-muhenkan
  [ "${status}" -eq 0 ]
  [ "$(sed -n 2p "${hwdb}")" = 'evdev:input:b0003v*p*' ]
  # The kernel already reads Convert and Nonconvert as henkan and muhenkan.
  grep -Fqx ' KEYBOARD_KEY_70090=henkan' "${hwdb}"
  grep -Fqx ' KEYBOARD_KEY_70091=muhenkan' "${hwdb}"
  [ "$(grep -c '^ KEYBOARD_KEY_' "${hwdb}")" -eq 2 ]
  # udev reloads the new hwdb before connected keyboards are triggered.
  [ "$(<"${ROOT_LOG}")" = $'systemd-hwdb update\nudevadm control --reload\nudevadm trigger --subsystem-match=input --action=change' ]

  run linux.keyboard.map-lang-to-henkan-muhenkan 046d c52b
  [ "${status}" -eq 0 ]
  [ "$(sed -n 2p "${hwdb}")" = 'evdev:input:b0003v046DpC52B*' ]
  [ "$(grep -c '^ KEYBOARD_KEY_' "${hwdb}")" -eq 2 ]

  run linux.keyboard.map-lang-to-henkan-muhenkan 46d c52b
  [ "${status}" -eq 64 ]
  run linux.keyboard.map-lang-to-henkan-muhenkan 046d0 c52b
  [ "${status}" -eq 64 ]
  run linux.keyboard.map-lang-to-henkan-muhenkan 046d
  [ "${status}" -eq 64 ]
}

# @description Keep GSettings values in files below GSETTINGS_STORE.
use_fake_gsettings() {
  GSETTINGS_STORE="${BATS_TEST_TMPDIR}/gsettings"
  mkdir -p "${GSETTINGS_STORE}"
  # shellcheck disable=SC2317
  gsettings() {
    local file="${GSETTINGS_STORE}/$(printf '%s %s' "$2" "$3" | tr '/: ' '___')"
    case "$1" in
      range) printf 'type as\n' ;;
      get) if [[ -f "${file}" ]]; then cat "${file}"; printf '\n'; else printf "''\n"; fi ;;
      set) printf '%s' "$4" >"${file}" ;;
    esac
  }
}

# @description Write one stored GSettings value.
gsettings_value() {
  gsettings get "$1" "$2"
}

@test "custom shortcuts replace conflicting shortcuts and keep the others" {
  use_fake_gsettings
  local schema='org.gnome.settings-daemon.plugins.media-keys'
  local item="${schema}.custom-keybinding"
  local base='/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings'
  gsettings set "${schema}" custom-keybindings "['${base}/old/', '${base}/terminal/']"
  gsettings set "${item}:${base}/old/" name "'Enable IME (Mozc)'"
  gsettings set "${item}:${base}/terminal/" name "'Terminal'"
  gsettings set "${item}:${base}/terminal/" command "'gnome-terminal'"
  gsettings set "${item}:${base}/terminal/" binding "'<Ctrl><Alt>t'"

  run linux.gnome.keybinding.set-custom custom101 'Enable IME (Mozc)' "ibus engine 'mozc-jp'" '<Alt>a'
  [ "${status}" -eq 0 ]
  [ "$(gsettings_value "${schema}" custom-keybindings)" = "['${base}/terminal/', '${base}/custom101/']" ]
  [ "$(gsettings_value "${item}:${base}/custom101/" command)" = "'ibus engine \\'mozc-jp\\''" ]
  [ "$(gsettings_value "${item}:${base}/custom101/" binding)" = "'<Alt>a'" ]

  run linux.gnome.keybinding.set-custom custom101 'Enable IME (Mozc)' "ibus engine 'mozc-jp'" '<Alt>a'
  [ "$(gsettings_value "${schema}" custom-keybindings)" = "['${base}/terminal/', '${base}/custom101/']" ]
}

@test "GNOME IME keys select US and Mozc without replacing Alt shortcuts and can be set twice" {
  use_platform ubuntu 24.04 noble
  use_fake_gsettings
  ibus() { :; }
  local schema='org.gnome.settings-daemon.plugins.media-keys'
  local item="${schema}.custom-keybinding"
  local base='/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings'
  gsettings set "${schema}" custom-keybindings "['${base}/terminal/']"
  gsettings set "${item}:${base}/terminal/" name "'Terminal'"
  gsettings set "${item}:${base}/terminal/" command "'gnome-terminal'"
  gsettings set "${item}:${base}/terminal/" binding "'<Ctrl><Alt>t'"
  run linux.gnome.input-source.set-shortcuts
  [ "${status}" -eq 0 ]
  local expected="['${base}/terminal/', '${base}/custom100/', '${base}/custom101/', '${base}/bashstock-ime-off/', '${base}/bashstock-ime-on/']"

  local platform=''
  for platform in ubuntu fedora; do
    use_platform "${platform}"
    run linux.gnome.input-source.set-henkan-mozc-muhenkan-us
    [ "${status}" -eq 0 ]
    [ "$(gsettings_value "${schema}" custom-keybindings)" = "${expected}" ]
    [ "$(gsettings_value "${item}:${base}/bashstock-ime-off/" binding)" = "'Muhenkan'" ]
    [ "$(gsettings_value "${item}:${base}/bashstock-ime-off/" command)" = "'ibus engine \\'xkb:us::eng\\''" ]
    [ "$(gsettings_value "${item}:${base}/bashstock-ime-on/" binding)" = "'Henkan_Mode'" ]
    [ "$(gsettings_value "${item}:${base}/bashstock-ime-on/" command)" = "'ibus engine \\'mozc-jp\\''" ]
    [ "$(gsettings_value "${item}:${base}/terminal/" binding)" = "'<Ctrl><Alt>t'" ]
    [ "$(gsettings_value "${item}:${base}/custom100/" binding)" = "'<Alt>semicolon'" ]
    [ "$(gsettings_value "${item}:${base}/custom101/" binding)" = "'<Alt>a'" ]
  done
}

@test "GNOME IME keys reject arguments and missing prerequisites before writing settings" {
  use_platform ubuntu 24.04 noble
  use_fake_gsettings
  ibus() { :; }
  run linux.gnome.input-source.set-henkan-mozc-muhenkan-us unexpected
  [ "${status}" -eq 64 ]

  use_platform darwin
  run linux.gnome.input-source.set-henkan-mozc-muhenkan-us
  [ "${status}" -eq 69 ]

  use_platform ubuntu
  local missing=''
  shell.command.require() { [[ "$1" != "${missing}" ]] || return 69; }
  for missing in gsettings ibus; do
    run linux.gnome.input-source.set-henkan-mozc-muhenkan-us
    [ "${status}" -eq 69 ]
  done
  [ -z "$(find "${GSETTINGS_STORE}" -type f -print)" ]
}

@test "GNOME IME keys report a failed settings write" {
  use_platform ubuntu 24.04 noble
  use_fake_gsettings
  ibus() { :; }
  gsettings() {
    case "$1" in
      range) printf 'type as\n' ;;
      get) printf '@as []\n' ;;
      set) return 1 ;;
    esac
  }
  run linux.gnome.input-source.set-henkan-mozc-muhenkan-us
  [ "${status}" -eq 74 ]
}

@test "Mozc becomes the first input source while the keyboard layout is kept" {
  use_fake_gsettings
  gsettings set org.gnome.desktop.input-sources sources "[('xkb', 'jp'), ('ibus', 'mozc-jp')]"
  run linux.gnome.input-source.set-mozc-first
  [ "${status}" -eq 0 ]
  [ "$(gsettings_value org.gnome.desktop.input-sources sources)" = "[('ibus', 'mozc-jp'), ('xkb', 'jp')]" ]

  gsettings set org.gnome.desktop.input-sources sources "[('ibus', 'mozc-jp')]"
  run linux.gnome.input-source.set-mozc-first
  [ "${status}" -eq 1 ]
  [ "$(gsettings_value org.gnome.desktop.input-sources sources)" = "[('ibus', 'mozc-jp')]" ]
}

@test "automatic screen lock is disabled for Linux GNOME and macOS users" {
  local operating_system='linux'
  system.operating-system() { printf '%s\n' "${operating_system}"; }
  use_fake_gsettings

  run system.disable-auto-lock
  [ "${status}" -eq 0 ]
  [ "$(gsettings_value org.gnome.desktop.screensaver lock-enabled)" = 'false' ]

  local sysadminctl_log="${BATS_TEST_TMPDIR}/sysadminctl.log" fake_lock_status=''
  sysadminctl() {
    printf '%s\n' "$*" >>"${sysadminctl_log}"
    if [[ "$2" == status ]]; then
      printf '2026-11-01 12:00:00.000 sysadminctl[1:1] %s\n' "${fake_lock_status}" >&2
    fi
  }
  shell.command.require() { [[ "$1" == gsettings || "$1" == sysadminctl ]]; }
  operating_system='darwin'
  fake_lock_status='screenLock is off'
  run system.disable-auto-lock
  [ "${status}" -eq 0 ]
  [ "$(<"${sysadminctl_log}")" = $'-screenLock off -password -\n-screenLock status' ]

  # A refused password leaves the delay in place even when sysadminctl exits 0.
  fake_lock_status=''
  run system.disable-auto-lock
  [ "${status}" -eq 74 ]
  fake_lock_status='Error: unrecognized option'
  run system.disable-auto-lock
  [ "${status}" -eq 74 ]

  operating_system='fedora'
  run system.disable-auto-lock
  [ "${status}" -eq 69 ]
  run system.disable-auto-lock unexpected
  [ "${status}" -eq 64 ]
}

@test "automatic screen lock is enabled with a delay for Linux GNOME and macOS users" {
  local operating_system='linux'
  system.operating-system() { printf '%s\n' "${operating_system}"; }
  use_fake_gsettings

  run system.enable-auto-lock
  [ "${status}" -eq 0 ]
  [ "$(gsettings_value org.gnome.desktop.screensaver lock-enabled)" = 'true' ]
  [ "$(gsettings_value org.gnome.desktop.screensaver lock-delay)" = '0' ]
  run system.enable-auto-lock 060
  [ "${status}" -eq 0 ]
  [ "$(gsettings_value org.gnome.desktop.screensaver lock-delay)" = '60' ]

  local sysadminctl_log="${BATS_TEST_TMPDIR}/sysadminctl.log" fake_lock_status=''
  sysadminctl() {
    printf '%s\n' "$*" >>"${sysadminctl_log}"
    if [[ "$2" == status ]]; then
      printf '2026-11-01 12:00:00.000 sysadminctl[1:1] %s\n' "${fake_lock_status}" >&2
    fi
  }
  shell.command.require() { [[ "$1" == gsettings || "$1" == sysadminctl ]]; }
  operating_system='darwin'
  fake_lock_status='screenLock delay is immediate'
  run system.enable-auto-lock
  [ "${status}" -eq 0 ]
  fake_lock_status='screenLock delay is 300 seconds'
  run system.enable-auto-lock 300
  [ "${status}" -eq 0 ]
  [ "$(<"${sysadminctl_log}")" = $'-screenLock immediate -password -\n-screenLock status\n-screenLock 300 -password -\n-screenLock status' ]

  # A refused password leaves the previous setting even when sysadminctl exits 0.
  fake_lock_status='screenLock is off'
  run system.enable-auto-lock
  [ "${status}" -eq 74 ]
  fake_lock_status='screenLock delay is 300 seconds'
  run system.enable-auto-lock 60
  [ "${status}" -eq 74 ]

  run system.enable-auto-lock -1
  [ "${status}" -eq 64 ]
  run system.enable-auto-lock 5s
  [ "${status}" -eq 64 ]
  run system.enable-auto-lock 1 2
  [ "${status}" -eq 64 ]
  operating_system='fedora'
  run system.enable-auto-lock
  [ "${status}" -eq 69 ]
}

@test "Flutter installation preserves existing SDK changes in a retrievable stash" {
  use_platform darwin
  flutter.dependencies.install() { :; }
  export HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${HOME}"
  local directory="${BATS_TEST_TMPDIR}/flutter"
  mkdir -p "${directory}"
  printf 'keep' >"${directory}/notes.txt"
  run --separate-stderr flutter.install 3.35.0 "${directory}"
  [ "${status}" -eq 73 ]
  [ "$(<"${directory}/notes.txt")" = 'keep' ]

  rm -rf "${directory}"
  git init -q "${directory}"
  git -C "${directory}" config user.name test
  git -C "${directory}" config user.email test@example.invalid
  mkdir -p "${directory}/bin"
  printf '#!/bin/sh\n' >"${directory}/bin/flutter"
  chmod +x "${directory}/bin/flutter"
  git -C "${directory}" add bin/flutter
  git -C "${directory}" commit -qm initial
  git -C "${directory}" tag 3.35.0
  git clone -q --bare "${directory}" "${BATS_TEST_TMPDIR}/remote.git"
  git -C "${directory}" remote add origin "${BATS_TEST_TMPDIR}/remote.git"
  printf 'change\n' >>"${directory}/bin/flutter"
  printf 'untracked\n' >"${directory}/untracked.txt"
  run flutter.install 3.35.0 "${directory}"
  [ "${status}" -eq 0 ]
  [ -x "${directory}/bin/flutter" ]
  [ ! -e "${directory}/untracked.txt" ]
  [ -n "$(git -C "${directory}" stash list)" ]
}

@test "Flutter dependencies select the C++ development package provided by Ubuntu" {
  use_platform ubuntu 18.04 bionic
  record_root_commands
  apt-get() { :; }
  apt-cache() {
    [[ "$1" == pkgnames ]] || return 1
    printf 'libstdc++-7-dev\nlibstdc++-6-dev\n'
  }
  run flutter.dependencies.install
  [ "${status}" -eq 0 ]
  grep -Fq 'libstdc++-7-dev' "${ROOT_LOG}"
  ! grep -Fq 'libstdc++-12-dev' "${ROOT_LOG}"
}

@test "JDK latest ignores unrelated package names with pipefail enabled" {
  _platform.identifier() { printf 'ubuntu\n'; }
  apt-cache() {
    [[ "$*" == 'pkgnames openjdk-' ]] || return 64
    printf 'openjdk-17-jdk\nopenjdk-21-jdk\nopenjdk-21-source\n'
  }
  set -o pipefail
  run jdk.version.latest
  [ "$status" -eq 0 ]
  [ "$output" = 21 ]
}

@test "Selecting an installed JDK switches Java, JAVA_HOME, and the startup PATH together" {
  _platform.identifier() { printf 'ubuntu\n'; }
  record_root_commands
  export HOME="${BATS_TEST_TMPDIR}/home"
  local jdk17="${BATS_TEST_TMPDIR}/jdk17" jdk21="${BATS_TEST_TMPDIR}/jdk21"
  mkdir -p "${HOME}" "${jdk17}/bin" "${jdk21}/bin"
  touch "${jdk17}/bin/"{java,javac} "${jdk21}/bin/"{java,javac}
  chmod +x "${jdk17}/bin/"{java,javac} "${jdk21}/bin/"{java,javac}
  _jdk.home() { printf '%s/jdk%s\n' "${BATS_TEST_TMPDIR}" "$1"; }
  update-alternatives() { return 0; }

  local original_path="${PATH}"
  unset JAVA_HOME
  jdk.select 17
  [ "${JAVA_HOME}" = "${jdk17}" ]
  [ "$(command -v java)" = "${jdk17}/bin/java" ]
  jdk.select 21
  jdk.select 21
  [ "${JAVA_HOME}" = "${jdk21}" ]
  [ "${PATH}" = "${jdk21}/bin:${original_path}" ]
  [ "$(command -v javac)" = "${jdk21}/bin/javac" ]
  grep -Fqx "update-alternatives --set java ${jdk21}/bin/java" "${ROOT_LOG}"
  grep -Fqx "update-alternatives --set javac ${jdk21}/bin/javac" "${ROOT_LOG}"

  local startup=''
  for startup in "${HOME}/.bashrc" "${HOME}/.zshrc"; do
    [ "$(grep -c ' # BashStock JDK PATH$' "${startup}")" -eq 1 ]
    (
      export PATH="${original_path}" JAVA_HOME="${jdk17}"
      . "${startup}"
      . "${startup}"
      [ "${JAVA_HOME}" = "${jdk21}" ]
      [ "${PATH}" = "${jdk21}/bin:${original_path}" ]
    )
  done
}

@test "GPG key generation keeps passphrases out of arguments and rejects invalid options" {
  PARAMETERS="${BATS_TEST_TMPDIR}/parameters"
  gpg() {
    local argument='' last=''
    for argument in "$@"; do last="${argument}"; done
    cp -- "${last}" "${PARAMETERS}"
    printf '%s\n' "$*" >"${PARAMETERS}.args"
  }
  run security.gpg.key.generate --user-id 'Test User <test@example.invalid>' --expires 1y
  [ "${status}" -eq 0 ]
  grep -Fqx 'Key-Type: eddsa' "${PARAMETERS}"
  grep -Fqx 'Subkey-Curve: cv25519' "${PARAMETERS}"
  grep -Fqx 'Name-Real: Test User' "${PARAMETERS}"
  grep -Fqx 'Name-Email: test@example.invalid' "${PARAMETERS}"
  grep -Fqx 'Expire-Date: 1y' "${PARAMETERS}"
  grep -Fqx '%no-protection' "${PARAMETERS}"

  run security.gpg.key.generate --user-id 'Test User <test@example.invalid>' --passphrase-fd 3
  [ "${status}" -eq 0 ]
  ! grep -Fq '%no-protection' "${PARAMETERS}" || false
  [[ "$(<"${PARAMETERS}.args")" == '--batch --pinentry-mode loopback --passphrase-fd 3 --generate-key '* ]]

  run security.gpg.key.generate --algorithm dsa --user-id 'Test <test@example.invalid>'
  [ "${status}" -eq 64 ]
  run security.gpg.key.generate --pinentry --passphrase-fd 3 --user-id 'Test <test@example.invalid>'
  [ "${status}" -eq 64 ]
  run security.gpg.key.generate --user-id 'no email'
  [ "${status}" -eq 64 ]
  # A newline would add a directive such as %no-protection to the parameters.
  rm -f "${PARAMETERS}"
  run security.gpg.key.generate --user-id $'Test\n%no-protection <test@example.invalid>' --passphrase-fd 3
  [ "${status}" -eq 64 ]
  [ ! -e "${PARAMETERS}" ]
}

@test "Mozc Space becomes half-width by rewriting only its field in config1.db" {
  HOME="${BATS_TEST_TMPDIR}/home"
  unset XDG_CONFIG_HOME
  local file="${HOME}/.config/mozc/config1.db"
  PKILL_LOG="${BATS_TEST_TMPDIR}/pkill.log"
  pkill() { printf '%s\n' "$*" >>"${PKILL_LOG}"; return 1; }
  hex() { od -An -tx1 "$1" | tr -d ' \n'; }

  # A missing file gets only field 47 (space_character_form) set to 2 (half-width).
  run keyboard.mozc.config.set-half-width-space
  [ "${status}" -eq 0 ]
  [ "$(hex "${file}")" = f80202 ]
  [ "$(<"${PKILL_LOG}")" = '-x mozc_server' ]

  # Other fields stay byte for byte, an earlier value is dropped, and a rerun changes nothing.
  # 0x08 0x01 is field 1 = 1, 0xf8 0x02 0x01 is field 47 = 1, 0x12 0x02 "ab" is field 2 = "ab".
  printf '\x08\x01\xf8\x02\x01\x12\x02ab' >"${file}"
  run keyboard.mozc.config.set-half-width-space
  [ "${status}" -eq 0 ]
  [ "$(hex "${file}")" = 080112026162f80202 ]
  run keyboard.mozc.config.set-half-width-space
  [ "$(hex "${file}")" = 080112026162f80202 ]

  # A file that is not a protocol buffer is left alone.
  printf '\x12\x09ab' >"${file}"
  run keyboard.mozc.config.set-half-width-space
  [ "${status}" -eq 65 ]
  [ "$(hex "${file}")" = 12096162 ]

  run keyboard.mozc.config.set-half-width-space extra
  [ "${status}" -eq 64 ]
}

@test "Mozc settings go to the directory that the installed Mozc reads" {
  HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${HOME}"
  unset XDG_CONFIG_HOME
  shell.command.exists() { [[ "$1" == dpkg-query && -n "${MOZC_VERSION:-}" ]]; }
  dpkg-query() { printf '%s' "${MOZC_VERSION}"; }
  dpkg() { [[ "$1 $3 $4" == '--compare-versions lt 2.26' ]] && [[ "$2" == 2.2[0-5].* ]]; }

  run _keyboard.mozc.profile-directory
  [ "${output}" = "${HOME}/.config/mozc" ]
  XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/xdg" run _keyboard.mozc.profile-directory
  [ "${output}" = "${BATS_TEST_TMPDIR}/xdg/mozc" ]
  XDG_CONFIG_HOME='' run _keyboard.mozc.profile-directory
  [ "${output}" = "${HOME}/.config/mozc" ]
  MOZC_VERSION=2.28.4715.102+dfsg-2.2~bpo22.04.1 run _keyboard.mozc.profile-directory
  [ "${output}" = "${HOME}/.config/mozc" ]

  # Mozc before 2.26 always uses ~/.mozc, and later Mozc keeps using it when it exists.
  MOZC_VERSION=2.23.2815.102+dfsg-8ubuntu1 run _keyboard.mozc.profile-directory
  [ "${output}" = "${HOME}/.mozc" ]
  mkdir "${HOME}/.mozc"
  XDG_CONFIG_HOME="${BATS_TEST_TMPDIR}/xdg" run _keyboard.mozc.profile-directory
  [ "${output}" = "${HOME}/.mozc" ]
  run _keyboard.mozc.config-file
  [ "${output}" = "${HOME}/.mozc/config1.db" ]

  pkill() { :; }
  run keyboard.mozc.config.set-half-width-space
  [ "${status}" -eq 0 ]
  [ -f "${HOME}/.mozc/config1.db" ]
  [ ! -e "${HOME}/.config/mozc" ]
}

@test "Mozc IME keys become custom key settings with Henkan on and Muhenkan off" {
  HOME="${BATS_TEST_TMPDIR}/home"
  unset XDG_CONFIG_HOME
  local file="${HOME}/.config/mozc/config1.db"
  PKILL_LOG="${BATS_TEST_TMPDIR}/pkill.log"
  pkill() { printf '%s\n' "$*" >>"${PKILL_LOG}"; return 1; }
  hex() { od -An -tx1 "$1" | tr -d ' \n'; }

  # The table is Mozc's MS-IME key map, with Henkan turning Mozc on and Muhenkan
  # turning it off in the states of Mozc's own overlay for these keys.
  run _keyboard.mozc.config.ime-keymap
  [ "${status}" -eq 0 ]
  [ "${lines[0]}" = $'status\tkey\tcommand' ]
  [ "${#lines[@]}" -eq 159 ]
  [ "$(grep -E $'\t(Henkan|Muhenkan)\t' <<<"${output}")" = $'Composition\tHenkan\tIMEOn\nComposition\tMuhenkan\tIMEOff\nConversion\tHenkan\tIMEOn\nConversion\tMuhenkan\tIMEOff\nDirectInput\tHenkan\tIMEOn\nPrecomposition\tHenkan\tIMEOn\nPrecomposition\tMuhenkan\tIMEOff' ]
  grep -Fqx $'DirectInput\tHankaku/Zenkaku\tIMEOn' <<<"${output}"
  grep -Fqx $'Composition\tSpace\tConvert' <<<"${output}"

  # Field 41 (session_keymap) becomes 0 (CUSTOM), and field 42 holds the table with a final newline.
  # The earlier field 41 = 2 (MSIME) is dropped, and field 47 = 2 (half-width Space) is kept.
  mkdir -p "${file%/*}"
  printf '\xf8\x02\x02\xc8\x02\x02' >"${file}"
  run keyboard.mozc.config.ime.set-henkan-on-muhenkan-off
  [ "${status}" -eq 0 ]
  [ "$(<"${PKILL_LOG}")" = '-x mozc_server' ]
  local table='' length=''
  table="$(_keyboard.mozc.config.ime-keymap)"$'\n'
  length="$(printf '%s' "${table}" | wc -c | tr -d ' ')"
  # 0xf8 0x02 0x02 is field 47 = 2, kept; 0xc8 0x02 0x00 is field 41 = 0; 0xd2 0x02 starts field 42.
  [ "$(hex "${file}" | cut -c1-18)" = f80202c80200d202"$(printf '%02x' $((length % 128 + 128)))" ]
  [ "$(tail -c "${length}" "${file}")" = "${table%$'\n'}" ]
  [ "$(wc -c <"${file}" | tr -d ' ')" -eq $((3 + 3 + 2 + 2 + length)) ]
  local first=''
  first="$(hex "${file}")"
  run keyboard.mozc.config.ime.set-henkan-on-muhenkan-off
  [ "${status}" -eq 0 ]
  [ "$(hex "${file}")" = "${first}" ]

  run keyboard.mozc.config.ime.set-henkan-on-muhenkan-off extra
  [ "${status}" -eq 64 ]
}

@test "Mozc field writer takes integer and text fields and rejects malformed pairs" {
  local file="${BATS_TEST_TMPDIR}/config1.db"
  hex() { od -An -tx1 "$1" | tr -d ' \n'; }

  run _keyboard.mozc.config.set-fields "${file}" 47=2 '42:a=b:c'
  [ "${status}" -eq 0 ]
  # Fields are written in field-number order: 42 is text "a=b:c", 47 is 2.
  [ "$(hex "${file}")" = d20205613d623a63f80202 ]

  run _keyboard.mozc.config.set-fields "${file}" 42:
  [ "${status}" -eq 0 ]
  [ "$(hex "${file}")" = f80202d20200 ]

  run _keyboard.mozc.config.set-fields "${file}" 42=x
  [ "${status}" -eq 64 ]
  run _keyboard.mozc.config.set-fields "${file}" 0:x
  [ "${status}" -eq 64 ]
  run _keyboard.mozc.config.set-fields "${file}" x:42
  [ "${status}" -eq 64 ]
}

@test "Google Japanese Input installs the google-japanese-ime cask on macOS" {
  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  brew() { printf '%s\n' "$*" >>"${BREW_LOG}"; }
  shell.command.require() { :; }

  run keyboard.google-japanese-input.install
  [ "${status}" -eq 0 ]
  [ "$(<"${BREW_LOG}")" = 'install --cask google-japanese-ime' ]

  run keyboard.google-japanese-input.install 1 2
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run keyboard.google-japanese-input.install
  [ "${status}" -eq 69 ]
}

@test "Google Japanese Input settings rewrite only their fields and restart the converter" {
  use_platform darwin
  HOME="${BATS_TEST_TMPDIR}/home"
  local file="${HOME}/Library/Application Support/Google/JapaneseInput/config1.db"
  KILLALL_LOG="${BATS_TEST_TMPDIR}/killall.log"
  killall() { printf '%s\n' "$*" >>"${KILLALL_LOG}"; return 1; }
  hex() { od -An -tx1 "$1" | tr -d ' \n'; }

  # Field 47 (space_character_form) = 2 (half-width), then field 41 (session_keymap) = 2 (MSIME).
  run keyboard.google-japanese-input.set-half-width-space
  [ "${status}" -eq 0 ]
  [ "$(hex "${file}")" = f80202 ]
  run keyboard.google-japanese-input.use-windows-keys
  [ "${status}" -eq 0 ]
  [ "$(hex "${file}")" = f80202c80202 ]
  # A rerun changes nothing but the order of the rewritten field.
  run keyboard.google-japanese-input.use-windows-keys
  [ "$(hex "${file}")" = f80202c80202 ]
  [ "$(<"${KILLALL_LOG}")" = 'GoogleJapaneseInputConverter
GoogleJapaneseInputConverter
GoogleJapaneseInputConverter' ]

  run keyboard.google-japanese-input.set-half-width-space extra
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run keyboard.google-japanese-input.use-windows-keys
  [ "${status}" -eq 69 ]
}

@test "Google Japanese Input is added to the enabled third-party input sources once" {
  use_platform darwin
  APP="${BATS_TEST_TMPDIR}/GoogleJapaneseInput.app"
  STORE="${BATS_TEST_TMPDIR}/inputsources.plist"
  KILLALL_LOG="${BATS_TEST_TMPDIR}/killall.log"
  _keyboard.google-japanese-input.app-path() { printf '%s\n' "${APP}"; }
  killall() { printf '%s\n' "$*" >>"${KILLALL_LOG}"; }
  # The mock keeps the domain in a file; a missing file is a missing domain.
  defaults() {
    case "$1 $2 $3" in
      'export com.apple.inputsources -') [ -f "${STORE}" ] && cat "${STORE}" ;;
      'import com.apple.inputsources -') cat >"${STORE}" ;;
      *) return 99 ;;
    esac
  }
  count() { python3 -c 'import plistlib,sys; d=plistlib.load(open(sys.argv[1],"rb")); print(len(d["AppleEnabledThirdPartyInputSources"]))' "${STORE}"; }

  # Not installed: nothing is written.
  run --separate-stderr keyboard.google-japanese-input.enable
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'keyboard.google-japanese-input.install'* ]]
  [ ! -e "${STORE}" ]

  # A missing domain gets the input method and its Hiragana mode.
  mkdir -p "${APP}"
  run --separate-stderr keyboard.google-japanese-input.enable
  [ "${status}" -eq 0 ]
  [ "$(count)" -eq 2 ]
  grep -q '<string>Keyboard Input Method</string>' "${STORE}"
  grep -q '<string>com.apple.inputmethod.Japanese</string>' "${STORE}"
  [ "$(<"${KILLALL_LOG}")" = TextInputMenuAgent ]
  [[ "${stderr}" == *'log out and in again.' ]]

  # A rerun adds nothing, and other input methods and settings stay.
  python3 -c '
import plistlib, sys
path = sys.argv[1]
d = plistlib.load(open(path, "rb"))
d["AppleEnabledThirdPartyInputSources"].insert(0, {"Bundle ID": "com.example.other", "InputSourceKind": "Keyboard Input Method"})
d["Other"] = 1
plistlib.dump(d, open(path, "wb"))' "${STORE}"
  run keyboard.google-japanese-input.enable
  [ "${status}" -eq 0 ]
  [ "$(count)" -eq 3 ]
  grep -q com.example.other "${STORE}"
  grep -q '<key>Other</key>' "${STORE}"

  # A setting that is not a property list is left alone.
  printf 'broken' >"${STORE}"
  run keyboard.google-japanese-input.enable
  [ "${status}" -eq 74 ]
  [ "$(<"${STORE}")" = broken ]

  run keyboard.google-japanese-input.enable extra
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run keyboard.google-japanese-input.enable
  [ "${status}" -eq 69 ]
}

@test "Mozc starts in Hiragana mode by updating the IBus textproto setting" {
  HOME="${BATS_TEST_TMPDIR}/home"
  unset XDG_CONFIG_HOME
  local file="${HOME}/.config/mozc/ibus_config.textproto"
  mkdir -p "$(dirname "${file}")"
  printf 'engines {\n  name : "mozc-jp"\n}\nactive_on_launch: False\nother: 1\n' >"${file}"
  IBUS_LOG="${BATS_TEST_TMPDIR}/ibus.log"
  ibus-daemon() { printf 'ibus-daemon %s\n' "$*" >>"${IBUS_LOG}"; }
  ibus() { printf 'ibus %s\n' "$*" >>"${IBUS_LOG}"; }
  run keyboard.mozc.ibus.set-hiragana-as-default
  [ "${status}" -eq 0 ]
  # IBus reads the engine list again only after its cache is rewritten.
  [ "$(<"${IBUS_LOG}")" = $'ibus write-cache\nibus-daemon -rd' ]
  [ "$(<"${file}")" = $'engines {\n  name : "mozc-jp"\n}\nactive_on_launch: True\nother: 1' ]

  # The text format also writes the block as engines: { or engines < >, which is kept as written.
  local form=''
  for form in 'engines: {' 'engines <' 'engines: <'; do
    printf '%s\n  layout : "custom"\n%s\nactive_on_launch: False\n' "${form}" "$([[ "${form}" == *'<' ]] && printf '>' || printf '}')" >"${file}"
    run keyboard.mozc.ibus.set-hiragana-as-default
    [ "${status}" -eq 0 ]
    grep -Fqx '  layout : "custom"' "${file}"
    grep -Fqx 'active_on_launch: True' "${file}"
  done

  # Without an engines block IBus offers no Mozc engine, so a missing file and
  # one that an earlier version reduced to active_on_launch get Mozc's defaults.
  local content=''
  for content in '' 'active_on_launch: True'; do
    rm -f "${file}"
    [[ -z "${content}" ]] || printf '%s\n' "${content}" >"${file}"
    run keyboard.mozc.ibus.set-hiragana-as-default
    [ "${status}" -eq 0 ]
    grep -Fqx '  name : "mozc-jp"' "${file}"
    [ "$(grep -c '^active_on_launch:' "${file}")" -eq 1 ]
    grep -Fqx 'active_on_launch: True' "${file}"
  done
}

@test "Mozc engine defaults come from Mozc only when its IBus component lists engines by a command" {
  HOME="${BATS_TEST_TMPDIR}/home"
  unset XDG_CONFIG_HOME
  local file="${HOME}/.config/mozc/ibus_config.textproto" component="${BATS_TEST_TMPDIR}/mozc.xml"
  local engine="${BATS_TEST_TMPDIR}/ibus-engine-mozc"
  mkdir -p "$(dirname "${file}")"
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" >"%s.args"\nprintf "engines {\\n  name : \\"from-mozc\\"\\n}\\n" >"%s"\n' \
    "${engine}" "${file}" >"${engine}"
  chmod +x "${engine}"

  printf '<component><engines exec="%s --xml" /></component>\n' "${engine}" >"${component}"
  run _keyboard.mozc.ibus.ensure-engines "${file}" "${component}"
  [ "${status}" -eq 0 ]
  [ "$(<"${engine}.args")" = --xml ]
  grep -Fqx '  name : "from-mozc"' "${file}"

  # Mozc 2.25 on Fedora 34 fixes its engines in the component and would wait if run with --xml.
  rm -f "${file}" "${engine}.args"
  printf '<component><engines><engine><name>mozc-jp</name></engine></engines></component>\n' >"${component}"
  run _keyboard.mozc.ibus.ensure-engines "${file}" "${component}"
  [ "${status}" -eq 0 ]
  [ ! -e "${engine}.args" ]
  grep -Fqx '  name : "mozc-jp"' "${file}"
}

@test "AWS VPN Client log functions select and remove log files" {
  local directory="${BATS_TEST_TMPDIR}/logs"
  mkdir -p "${directory}/nested"
  : >"${directory}/aws_vpn_client_1.log"
  : >"${directory}/nested/aws_vpn_client_2.log"
  : >"${directory}/ovpn_aws_vpn_client_3.log"
  aws.vpn-client.log.files "${directory}" >"${BATS_TEST_TMPDIR}/files"
  [ "$(tr '\0' '\n' <"${BATS_TEST_TMPDIR}/files" | sort)" = "$(printf '%s\n%s' "${directory}/aws_vpn_client_1.log" "${directory}/nested/aws_vpn_client_2.log")" ]
  run aws.vpn-client.log.clear "${directory}"
  [ "${status}" -eq 0 ]
  [ -d "${directory}/nested" ]
  [ -z "$(find "${directory}" -type f)" ]
  run aws.vpn-client.log.files "${BATS_TEST_TMPDIR}/missing"
  [ "${status}" -eq 66 ]
}

@test "Chrome user data export copies each matching profile" {
  CHROME_PROFILE="${BATS_TEST_TMPDIR}/Chrome/Profile 1"
  local destination="${BATS_TEST_TMPDIR}/out"
  mkdir -p "${CHROME_PROFILE}"
  printf '{}' >"${CHROME_PROFILE}/Preferences"
  printf '{"roots":{}}' >"${CHROME_PROFILE}/Bookmarks"
  chrome.profile.find-by-email() { printf '%s\n' "${CHROME_PROFILE}"; }
  run chrome.profile.export-user-data-by-email user@example.invalid "${destination}"
  [ "${status}" -eq 0 ]
  [ "$(<"${destination}/Profile 1_preferences.json")" = '{}' ]
  [ "$(<"${destination}/Profile 1_bookmarks.json")" = '{"roots":{}}' ]
  chrome.profile.find-by-email() { :; }
  run chrome.profile.export-user-data-by-email user@example.invalid "${destination}"
  [ "${status}" -eq 1 ]
}

@test "Command Line Tools installation uses Software Update and asks to update an outdated macOS" {
  use_platform darwin
  record_root_commands
  MARKER="${BATS_TEST_TMPDIR}/marker"
  INSTALLED="${BATS_TEST_TMPDIR}/installed"
  OPEN_LOG="${BATS_TEST_TMPDIR}/open.log"
  _xcode.command-line-tools.marker() { printf '%s\n' "${MARKER}"; }
  xcode-select() { [ -e "${INSTALLED}" ]; }
  open() { printf '%s\n' "$*" >>"${OPEN_LOG}"; }
  sw_vers() { printf '26.0.1\n'; }
  # A Mac without the tools has no working Python, so the lookup must not need it.
  python.run() { return 127; }
  python3() { return 127; }
  # softwareupdate lists the tools only while the marker exists.
  softwareupdate() {
    if [ -e "${MARKER}" ]; then
      printf '%s\n' '* Label: Command Line Tools for Xcode 26.6-26.6' \
        '* Label: Command Line Tools for Xcode 26.10-26.10' \
        '* Label: Command Line Tools for Xcode 9.4-9.4'
    else
      printf 'No new software available.\n'
    fi
  }

  # Installed tools are left alone.
  touch "${INSTALLED}"
  run xcode.command-line-tools.install
  [ "${status}" -eq 0 ]
  [ ! -s "${ROOT_LOG}" ] && [ ! -e "${MARKER}" ]

  # Missing tools are installed with the offered label, and the marker is removed.
  rm -f "${INSTALLED}"
  shell.command.run-as-root() { printf '%s\n' "$*" >>"${ROOT_LOG}"; touch "${INSTALLED}"; }
  run xcode.command-line-tools.install
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'softwareupdate --install Command Line Tools for Xcode 26.10-26.10' ]
  [ ! -e "${MARKER}" ]

  # Without an offer, nothing is installed, and the Software Update pane opens.
  rm -f "${INSTALLED}"
  : >"${ROOT_LOG}"
  softwareupdate() { printf 'No new software available.\n'; }
  run --separate-stderr xcode.command-line-tools.install
  [ "${status}" -eq 69 ]
  [ ! -s "${ROOT_LOG}" ] && [ ! -e "${MARKER}" ]
  [[ "${stderr}" == *'no Command Line Tools for macOS 26.0.1'*'update macOS in System Settings'* ]]
  [ "$(<"${OPEN_LOG}")" = 'x-apple.systempreferences:com.apple.Software-Update-Settings.extension' ]

  # A marker made by someone else stays.
  touch "${MARKER}"
  run --separate-stderr xcode.command-line-tools.install
  [ -e "${MARKER}" ]
  rm -f "${MARKER}"

  # A catalog that cannot be read is an error, not an outdated macOS.
  : >"${OPEN_LOG}"
  softwareupdate() { printf 'Cannot reach the catalog.\n'; return 1; }
  run --separate-stderr xcode.command-line-tools.install
  [ "${status}" -eq 74 ]
  [ ! -s "${OPEN_LOG}" ]

  # A failed installation keeps its status.
  softwareupdate() { [ -e "${MARKER}" ] && printf '%s\n' '* Label: Command Line Tools for Xcode 26.6-26.6'; }
  shell.command.run-as-root() { return 75; }
  run --separate-stderr xcode.command-line-tools.install
  [ "${status}" -eq 75 ]
  [ ! -e "${MARKER}" ]

  run xcode.command-line-tools.install now
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run xcode.command-line-tools.install
  [ "${status}" -eq 69 ]
}

@test "Command Line Tools upgrade installs the newest offered label" {
  use_platform darwin
  record_root_commands
  softwareupdate() {
    printf '%s\n' 'Software Update Tool' \
      '* Label: Command Line Tools for Xcode-16.2' \
      '* Label: Command Line Tools for Xcode-16.10'
  }
  xcode-select() { :; }
  pkgutil() { :; }
  run xcode.command-line-tools.upgrade
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'softwareupdate --install Command Line Tools for Xcode-16.10' ]

  softwareupdate() { printf 'No new software available.\n'; }
  : >"${ROOT_LOG}"
  run --separate-stderr xcode.command-line-tools.upgrade
  [ "${status}" -eq 0 ]
  [ ! -s "${ROOT_LOG}" ]
  # A catalog that cannot be read is an error, not "no update".
  softwareupdate() { printf 'Cannot reach the catalog.\n'; return 1; }
  run --separate-stderr xcode.command-line-tools.upgrade
  [ "${status}" -eq 74 ]
  [ ! -s "${ROOT_LOG}" ]
}

@test "Ubuntu setup stops at the first failed step" {
  use_platform ubuntu 24.04 noble
  HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${HOME}"
  security.sudo.passwordless.enable() { :; }
  # The test machine may lack curl, Git, or Python 3; installing them is not under test.
  _linux.setup-prerequisites() { :; }
  env.dotenv.register() { :; }
  shell.editor.set-default() { return 74; }
  shell.completion.enable-ignore-case() { printf 'unexpected\n'; }
  run --separate-stderr ubuntu.setup
  [ "${status}" -eq 74 ]
  [ -f "${HOME}/.env" ]
  # ~/.env holds secrets, so a new one is private whatever the umask is.
  case "$(uname -s)" in
    Darwin) [ "$(stat -f '%Lp' "${HOME}/.env")" = 600 ] ;;
    *) [ "$(stat -c '%a' "${HOME}/.env")" = 600 ] ;;
  esac
  [ -z "${output}" ]
  [[ "${stderr}" == *'shell.editor.set-default'* ]]
}

@test "Linux setup stops before installing anything when passwordless sudo fails" {
  use_platform ubuntu 24.04 noble
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  security.sudo.passwordless.enable() { return 77; }
  _linux.setup-prerequisites() { printf 'unexpected\n' >>"${STEP_LOG}"; }
  run --separate-stderr ubuntu.setup
  [ "${status}" -eq 77 ]
  [[ "${stderr}" == *'security.sudo.passwordless.enable'* ]]
  [ ! -e "${STEP_LOG}" ]
  use_platform fedora 44
  run --separate-stderr fedora.setup
  [ "${status}" -eq 77 ]
  [ ! -e "${STEP_LOG}" ]
}

@test "Ubuntu desktop setup shows the HHKB layer keys only after every step succeeds" {
  use_platform ubuntu 24.04 noble
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  ubuntu.setup() { :; }
  _shell.command.run-step() {
    printf '%s\n' "$*" >>"${STEP_LOG}"
    [[ "$1" != "${FAILED_STEP:-}" ]]
  }
  run --separate-stderr ubuntu.setup-desktop
  [ "${status}" -eq 0 ]
  # Space becomes half-width before Mozc restarts in Hiragana mode.
  grep -A1 -x keyboard.mozc.config.set-half-width-space "${STEP_LOG}" | tail -n 1 | grep -qx keyboard.mozc.ibus.set-hiragana-as-default
  # Convert and Nonconvert select the input sources with GNOME shortcuts, not Mozc key settings.
  grep -A1 -x keyboard.mozc.ibus.set-hiragana-as-default "${STEP_LOG}" | tail -n 1 | grep -qx linux.gnome.input-source.set-henkan-mozc-muhenkan-us
  ! grep -qx keyboard.mozc.config.ime.set-henkan-on-muhenkan-off "${STEP_LOG}"
  [ "$(tail -n 2 "${STEP_LOG}")" = 'linux.gnome.window.set-button-layout
linux.gnome.animation.set' ]
  [[ "${stderr}" == *'press Fn + W for the Windows/Linux layer, or Fn + E for the macOS layer.' ]]

  FAILED_STEP=linux.gnome.animation.set
  run --separate-stderr ubuntu.setup-desktop
  [ "${status}" -eq 1 ]
  [[ "${stderr}" != *'Fn + W'* ]]
}

@test "Ubuntu setup leaves external tools for the optional follow-up function" {
  use_platform ubuntu 24.04 noble
  HOME="${BATS_TEST_TMPDIR}/home"
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  local installed=''
  mkdir -p "${HOME}"
  _security.certificate.bundle.is-available() { return 1; }
  shell.command.exists() { [[ " ${installed} " == *" $1 "* ]]; }
  _shell.command.run-step() {
    printf '%s\n' "$*" >>"${STEP_LOG}"
    case "$1" in
      _package.install | security.certificate.bundle.install | net.curl.install | net.wget.install | git.install | python.install | security.gpg.install) "$@" ;;
    esac
  }
  _package.install() {
    printf '_package.install %s\n' "$*" >>"${STEP_LOG}"
    local package=''
    for package in "$@"; do installed+=" ${package}"; done
  }
  gh.install() {
    printf 'gh.install\n' >>"${STEP_LOG}"
    installed+=' gh'
  }
  git.credential-manager.install() { installed+=' git-credential-manager'; }

  run ubuntu.setup
  [ "${status}" -eq 0 ]
  [ "$(sed -n '1p' "${STEP_LOG}")" = 'security.sudo.passwordless.enable' ]
  [ "$(sed -n '2,11p' "${STEP_LOG}")" = 'security.certificate.bundle.install
_package.install ca-certificates
net.curl.install
_package.install curl
net.wget.install
_package.install wget
git.install
_package.install git
python.install
_package.install python3' ]
  # The host name is set right before Git.
  [ "$(grep -A1 -Fx 'system.set-host-name' "${STEP_LOG}" | tail -n 1)" = git.config.setup ]
  ! grep -Fq '_package.install gnupg' "${STEP_LOG}" || false
  ! grep -Fq 'gh.install' "${STEP_LOG}" || false
  ! grep -Fq 'git.credential-manager.install' "${STEP_LOG}" || false
  ! grep -Fq 'git.config.use-credential-manager' "${STEP_LOG}" || false
  ! grep -Fq 'chromium.install' "${STEP_LOG}" || false

  # Every tool is supported here, so none is skipped.
  _android.cli-artifact() { printf 'linux_x86_64\n'; }
  android.sdk-platform.latest-version() { printf '37.2\n'; }
  _claude-code.require-system() { :; }
  _claude-desktop.require-release() { :; }
  _claude-desktop.require-architecture() { :; }
  _chatgpt.architecture() { printf 'amd64\n'; }
  _linux.glibc-at-least() { :; }
  run --separate-stderr ubuntu.setup-external
  [ "${status}" -eq 0 ]
  grep -Fqx '_package.install gnupg' "${STEP_LOG}"
  grep -Fqx 'gh.install' "${STEP_LOG}"
  # The SDK Platform is the newest stable one.
  [ "$(sed -n '/^git.config.use-credential-manager$/,$p' "${STEP_LOG}")" = 'git.config.use-credential-manager
wireshark.install
samba.client.install
chromium.install
net.ssh.server.install
go.install
rust.install
graphviz.install
plantuml.install
android.sdk.install
android.platform-tools.install
android.build-tools.install
android.command-line-tools.install
android.emulator.install
android.sdk-platform.install 37.2
flutter.install
codex.install
claude-code.install
claude-desktop.install
chatgpt.install' ]
  [[ "${stderr}" != *Skipped* ]]

  # With glibc older than 2.30 on x86_64, such as Ubuntu 18.04, only the Android Emulator is left out.
  : >"${STEP_LOG}"
  _linux.glibc-at-least() { return 1; }
  uname() { [ "${1:-}" = -m ] && printf 'x86_64\n' || command uname "$@"; }
  run --separate-stderr ubuntu.setup-external
  [ "${status}" -eq 0 ]
  [ "$(sed -n '/^android.sdk.install$/,/^flutter.install$/p' "${STEP_LOG}")" = 'android.sdk.install
android.platform-tools.install
android.build-tools.install
android.command-line-tools.install
android.sdk-platform.install 37.2
flutter.install' ]
  [ "${stderr}" = 'bashstock: Skipped the Android Emulator: it needs glibc 2.30 or later.' ]
}

@test "the host name comes from the argument, HOST_NAME, or the terminal, and stays without them" {
  use_platform darwin
  ROOT_LOG="${BATS_TEST_TMPDIR}/host.log"
  _bashstock.run-as-root() { printf '%s\n' "$*" >>"${ROOT_LOG}"; }
  unset HOST_NAME
  system.host-name() { printf 'old-name\n'; }
  terminal.is-available() { return 1; }

  HOST_NAME=Desk-02 run system.set-host-name Workstation-01
  [ "${status}" -eq 0 ]
  HOST_NAME=Desk-02 run system.set-host-name
  [ "${status}" -eq 0 ]
  # Unattended without a name: the current name stays.
  run system.set-host-name
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'set-host-name Workstation-01
set-host-name Desk-02' ]

  # From the terminal: a typed name is set, and Enter keeps the current one.
  : >"${ROOT_LOG}"
  terminal.is-available() { return 0; }
  _system.read-host-name() { [ "$1" = old-name ] || return 99; printf '%s\n' "${TYPED-}"; }
  TYPED=Laptop-03 run system.set-host-name
  [ "${status}" -eq 0 ]
  TYPED='' run system.set-host-name
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'set-host-name Laptop-03' ]

  # An unreadable terminal and an invalid name stop before calling the root helper.
  _system.read-host-name() { return 74; }
  run system.set-host-name
  [ "${status}" -eq 74 ]
  run system.set-host-name 'bad name'
  [ "${status}" -eq 64 ]
  run system.set-host-name a b
  [ "${status}" -eq 64 ]
  [ "$(<"${ROOT_LOG}")" = 'set-host-name Laptop-03' ]
}

@test "Fedora setup leaves external tools for the optional follow-up function" {
  use_platform fedora 34
  HOME="${BATS_TEST_TMPDIR}/home"
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  local installed='curl wget git python3'
  _security.certificate.bundle.is-available() { [ "$1" = fedora ]; }
  mkdir -p "${HOME}"
  shell.command.exists() { [[ " ${installed} " == *" $1 "* ]]; }
  _shell.command.run-step() { printf '%s\n' "$*" >>"${STEP_LOG}"; }
  gh.install() { printf 'gh.install\n' >>"${STEP_LOG}"; }

  run fedora.setup
  [ "${status}" -eq 0 ]
  [ "$(sed -n '1p' "${STEP_LOG}")" = 'security.sudo.passwordless.enable' ]
  ! grep -Fq '_package.install python3' "${STEP_LOG}" || false
  # The host name is set right before Git.
  [ "$(grep -A1 -Fx 'system.set-host-name' "${STEP_LOG}" | tail -n 1)" = git.config.setup ]
  ! grep -Fq 'git.config.use-credential-manager' "${STEP_LOG}" || false
  ! grep -Fq '_package.install gnupg2' "${STEP_LOG}" || false
  ! grep -Fq 'git.credential-manager.install' "${STEP_LOG}" || false
  case "$(uname -s)" in
    Darwin) [ "$(stat -f '%Lp' "${HOME}/.env")" = 600 ] ;;
    *) [ "$(stat -c '%a' "${HOME}/.env")" = 600 ] ;;
  esac

  # On arm64 Fedora 34, the Android SDK, Claude Desktop, and the ChatGPT app are skipped with notes.
  _android.cli-artifact() { printf 'unsupported\n' >&2; return 69; }
  android.sdk-platform.latest-version() { return 99; }
  _claude-code.require-system() { :; }
  _claude-desktop.require-release() { printf 'unsupported\n' >&2; return 69; }
  _chatgpt.architecture() { printf 'unsupported\n' >&2; return 69; }
  _linux.glibc-at-least() { [ "$1" = 2.30 ]; }
  uname() { [ "${1:-}" = -m ] && printf 'aarch64\n' || command uname "$@"; }
  run --separate-stderr fedora.setup-external
  [ "${status}" -eq 0 ]
  grep -Fqx 'security.gpg.install' "${STEP_LOG}"
  [ "$(sed -n '/^git.config.use-credential-manager$/,$p' "${STEP_LOG}")" = 'git.config.use-credential-manager
wireshark.install
samba.client.install
chromium.install
net.ssh.server.install
go.install
rust.install
graphviz.install
plantuml.install
codex.install
claude-code.install' ]
  # Only the notes reach the error output, not the messages of the checks.
  [ "${stderr}" = 'bashstock: Skipped the Android SDK: its tools run only on x86_64 Linux.
bashstock: Skipped Flutter: its Dart SDK needs glibc 2.34 or later on arm64.
bashstock: Skipped Claude Desktop: it needs Ubuntu 22.04 or later on x86_64 or arm64.
bashstock: Skipped the ChatGPT app: it needs Ubuntu 24.04 or later or Fedora 43 or later on x86_64 or arm64.' ]
  # A failed step stops the setup.
  : >"${STEP_LOG}"
  _shell.command.run-step() { printf '%s\n' "$*" >>"${STEP_LOG}"; [[ "$1" != wireshark.install ]] || return 75; }
  run fedora.setup-external
  [ "${status}" -eq 75 ]
  [ "$(tail -n 1 "${STEP_LOG}")" = wireshark.install ]

  use_platform ubuntu 24.04 noble
  run --separate-stderr fedora.setup
  [ "${status}" -eq 69 ]
  run --separate-stderr fedora.setup-external
  [ "${status}" -eq 69 ]
}

@test "IBus Mozc upgrade installs only a missing or older version on Ubuntu" {
  use_platform ubuntu 24.04 noble
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  keyboard.mozc.ibus.install() { printf 'keyboard.mozc.ibus.install %s\n' "$*" >>"${STEP_LOG}"; }
  keyboard.mozc.ibus.versions() { printf '%s\n' '2.26.4220.100+dfsg-5.2' '2.28.5160.102+dfsg-0ubuntu0.22.04.1'; }

  dpkg-query() { return 1; }
  run keyboard.mozc.ibus.upgrade
  [ "${status}" -eq 0 ]
  [ "$(<"${STEP_LOG}")" = 'keyboard.mozc.ibus.install 2.28.5160.102+dfsg-0ubuntu0.22.04.1' ]

  : >"${STEP_LOG}"
  dpkg-query() { printf 'install ok installed\t2.26.4220.100+dfsg-5.2'; }
  dpkg() {
    [[ "$1" == '--compare-versions' && "$2" == '2.28.5160.102+dfsg-0ubuntu0.22.04.1' &&
      "$3" == ge && "$4" == '2.28.5160.102+dfsg-0ubuntu0.22.04.1' ]]
  }
  run keyboard.mozc.ibus.upgrade
  [ "${status}" -eq 0 ]
  [ "$(<"${STEP_LOG}")" = 'keyboard.mozc.ibus.install 2.28.5160.102+dfsg-0ubuntu0.22.04.1' ]

  : >"${STEP_LOG}"
  dpkg-query() { printf 'install ok installed\t2.28.5160.102+dfsg-0ubuntu0.22.04.1'; }
  run keyboard.mozc.ibus.upgrade
  [ "${status}" -eq 0 ]
  [ ! -s "${STEP_LOG}" ]

  keyboard.mozc.ibus.versions() { :; }
  run --separate-stderr keyboard.mozc.ibus.upgrade
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'no IBus Mozc version'* ]]
  [ ! -s "${STEP_LOG}" ]

  run keyboard.mozc.ibus.upgrade extra
  [ "${status}" -eq 64 ]

  use_platform fedora 40
  run --separate-stderr keyboard.mozc.ibus.upgrade
  [ "${status}" -eq 69 ]
  [ ! -s "${STEP_LOG}" ]
}

@test "Ubuntu setup installs Python 3 when it is missing" {
  use_platform ubuntu 24.04 noble
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  local installed='curl wget git python3'
  _security.certificate.bundle.is-available() { [ "$1" = ubuntu ]; }
  shell.command.exists() { [[ " ${installed} " == *" $1 "* ]]; }
  _shell.command.run-step() { printf '%s\n' "$*" >>"${STEP_LOG}"; }
  _package.install() {
    printf '_package.install %s\n' "$*" >>"${STEP_LOG}"
    installed+=" $*"
  }

  run _linux.setup-prerequisites
  [ "${status}" -eq 0 ]
  [ ! -e "${STEP_LOG}" ]

  installed='curl wget git'
  run _linux.setup-prerequisites
  [ "${status}" -eq 0 ]
  [ "$(<"${STEP_LOG}")" = 'python.install' ]
}

@test "GitHub CLI repository setup checks both published key fingerprints" {
  use_platform ubuntu 24.04 noble
  record_root_commands
  local gpg_fingerprints='' write_log="${BATS_TEST_TMPDIR}/writes.log"
  _package.download() { printf 'keyring' >"$2"; }
  _package.deb-architecture() { printf 'amd64\n'; }
  _package.refresh() { printf 'refresh\n' >>"${write_log}"; }
  _package.install() { printf 'install %s\n' "$*" >>"${write_log}"; }
  file.write-text() { printf '%s\n%s' "$1" "$2" >"${write_log}.source"; }
  gpg() {
    printf 'pub:u:4096:1:old::::::\nfpr:::::::::%s:\npub:u:4096:1:new::::::\nfpr:::::::::%s:\n' \
      "${gpg_fingerprints%% *}" "${gpg_fingerprints##* }"
  }
  shell.command.require() { [[ "$1" == gpg || "$1" == mktemp ]]; }

  gpg_fingerprints='2C6106201985B60E6C7AC87323F3D4EA75716059 7F38BBB59D064DBCB3D84D725612B36462313325'
  run gh.install
  [ "${status}" -eq 0 ]
  grep -Fqx 'install -d -m 0755 /etc/apt/keyrings' "${ROOT_LOG}"
  [ "$(wc -l <"${ROOT_LOG}")" -eq 2 ]
  grep -F '/etc/apt/keyrings/githubcli-archive-keyring.gpg' "${ROOT_LOG}"
  grep -Fqx 'URIs: https://cli.github.com/packages' "${write_log}.source"
  grep -Fqx 'Architectures: amd64' "${write_log}.source"
  [ "$(<"${write_log}")" = $'refresh\ninstall gh' ]

  : >"${ROOT_LOG}"
  gpg_fingerprints='0000000000000000000000000000000000000000 7F38BBB59D064DBCB3D84D725612B36462313325'
  run _gh.register-repository
  [ "${status}" -eq 65 ]
  [ ! -s "${ROOT_LOG}" ]
}

@test "GitHub CLI on Fedora uses the official DNF repository with the checked key" {
  use_platform fedora 44
  record_root_commands
  local write_log="${BATS_TEST_TMPDIR}/writes.log"
  _package.download() { printf '%s\n' "$1" >>"${write_log}.urls"; printf 'key' >"$2"; }
  _package.dnf-register-repository() { printf '%s\n%s' "$1" "$2" >"${write_log}.repo"; }
  _package.install() { printf 'install %s\n' "$*" >>"${write_log}"; }
  gpg() {
    printf 'pub:u:4096:1:old::::::\nfpr:::::::::2C6106201985B60E6C7AC87323F3D4EA75716059:\n'
    printf 'pub:u:4096:1:new::::::\nfpr:::::::::7F38BBB59D064DBCB3D84D725612B36462313325:\n'
  }
  shell.command.require() { [[ "$1" == gpg || "$1" == mktemp ]]; }

  run gh.install
  [ "${status}" -eq 0 ]
  [ "$(<"${write_log}.urls")" = https://cli.github.com/packages/githubcli-archive-keyring.asc ]
  grep -Fqx 'install -d -m 0755 /etc/pki/rpm-gpg' "${ROOT_LOG}"
  grep -Eq '^install -m 0644 .+ /etc/pki/rpm-gpg/RPM-GPG-KEY-gh-cli$' "${ROOT_LOG}"
  [ "$(sed -n 1p "${write_log}.repo")" = gh-cli ]
  grep -Fqx 'baseurl=https://cli.github.com/packages/rpm' "${write_log}.repo"
  grep -Fqx 'gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-gh-cli' "${write_log}.repo"
  [ "$(<"${write_log}")" = 'install gh' ]
}

@test "VS Code and IINA defaults pass every type to Launch Services without duti" {
  use_platform darwin
  LS_LOG="${BATS_TEST_TMPDIR}/launch-services.log"
  killall() { :; }
  duti() { return 99; }
  # Stands in for the osascript call: one line per skipped or refused type.
  _mac.app.default.launch-services() {
    printf '%s\n' "$*" >>"${LS_LOG}"
    local type=''
    for type in "${@:3}"; do
      case "${type}" in
        .gitignore | public.javascript | mkv) printf 'skipped\t%s\n' "${type}" ;;
        "${LS_REFUSED:-}") printf 'failed\t%s\t-54\n' "${type}"; return 0 ;;
      esac
    done
  }

  # One call carries every declared text and source type, and nothing is skipped.
  run --separate-stderr vscode.set-default-app
  [ "${status}" -eq 0 ]
  [ -z "${stderr}" ]
  [ "$(wc -l <"${LS_LOG}" | tr -d ' ')" -eq 1 ]
  [[ "$(<"${LS_LOG}")" == 'set com.microsoft.VSCode public.plain-text net.daringfireball.markdown '*' public.source-code public.mpeg-2-transport-stream' ]]
  # Web pages stay with the browser and Unix executables with Terminal, so macOS asks nothing.
  [[ "$(<"${LS_LOG}")" != *public.html* && "$(<"${LS_LOG}")" != *public.unix-executable* ]]

  : >"${LS_LOG}"
  run --separate-stderr iina.set-default-app
  [ "${status}" -eq 0 ]
  [[ "${stderr}" == *'Skipped mkv'* ]]
  [ "$(<"${LS_LOG}")" = 'set com.colliderli.iina mp4 mkv mov avi wmv flv webm m4v mpg mpeg 3gp m2ts mts ogv vob asf f4v rmvb divx' ]

  LS_REFUSED=public.json
  run --separate-stderr vscode.set-default-app
  [ "${status}" -eq 1 ]
  [[ "${stderr}" == *'Cannot make com.microsoft.VSCode the default for public.json: Launch Services error -54.'* ]]

  use_platform ubuntu 24.04 noble
  : >"${LS_LOG}"
  run vscode.set-default-app
  [ "${status}" -eq 69 ]
  run iina.set-default-app
  [ "${status}" -eq 69 ]
  [ ! -s "${LS_LOG}" ]
}

@test "PicView and Keka install from Homebrew casks and take over only the types of Preview and archives no other application opens" {
  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  LS_LOG="${BATS_TEST_TMPDIR}/launch-services.log"
  brew() { printf '%s\n' "$*" >>"${BREW_LOG}"; }
  _mac.app.default.launch-services() { printf '%s\n' "$*" >>"${LS_LOG}"; }

  run picview.install
  [ "${status}" -eq 0 ]
  run keka.install
  [ "${status}" -eq 0 ]
  [ "$(<"${BREW_LOG}")" = 'install --cask picview
install --cask keka' ]

  run --separate-stderr picview.set-default-app
  [ "${status}" -eq 0 ]
  # Preview already opens these types, so macOS asks before the change applies.
  [[ "${stderr}" == *'choose PicView.'* ]]
  run --separate-stderr keka.set-default-app
  [ "${status}" -eq 0 ]
  [[ "${stderr}" == *'choose Keka.'* ]]
  [ "$(<"${LS_LOG}")" = 'set com.ruben2776.picview jpg jpeg jpe png gif bmp dib tif tiff ico webp avif heic heif psd hdr exr xbm dds tga jxl jp2 pgm ppm fpx 3fr arw cr2 cr3 crw dcr dng mos mrw nef nrw orf pef raf raw rw2 srf
set com.aone.keka rar 7z lzh lha zipx' ]
  # Documents, editors' files, and types PicView cannot read keep their applications.
  ! grep -Eq ' (pdf|svg|svgz|psb|xcf|erf|icns|pbm)( |$)' "${LS_LOG}" || false
  # ZIP and the compressed tar formats stay with Archive Utility.
  ! grep -Eq ' (zip|tar|gz|tgz|bz2|xz|dmg|iso|exe|cbz)( |$)' "${LS_LOG}" || false

  run picview.install 1 2
  [ "${status}" -eq 64 ]
  run keka.set-default-app now
  [ "${status}" -eq 64 ]

  use_platform ubuntu 24.04 noble
  : >"${LS_LOG}"
  run picview.install
  [ "${status}" -eq 69 ]
  run keka.install
  [ "${status}" -eq 69 ]
  run picview.set-default-app
  [ "${status}" -eq 69 ]
  run keka.set-default-app
  [ "${status}" -eq 69 ]
  [ ! -s "${LS_LOG}" ]
}

@test "default app functions check their arguments and read the Launch Services output" {
  use_platform darwin
  shell.command.require() { [ "$1" = osascript ]; }
  osascript() {
    # The language, the inline script, then the mode and the types.
    [ "$1" = -l ] && [ "$2" = JavaScript ] && [ "$3" = -e ] || return 99
    [[ "$4" == *LSSetDefaultRoleHandlerForContentType* && "$4" == *UTTypeCreatePreferredIdentifierForTag* ]] || return 98
    shift 4
    case "$1" in
      get) [ "$2" = md ] && printf 'com.microsoft.VSCode\n' ;;
      set) printf '%s\n' "$*" >"${BATS_TEST_TMPDIR}/set.log" ;;
    esac
  }
  run mac.app.default.get md
  [ "${status}" -eq 0 ]
  [ "${output}" = com.microsoft.VSCode ]
  run mac.app.default.get unknown
  [ "${status}" -eq 1 ]
  run mac.app.default.set com.example.App .md public.json
  [ "${status}" -eq 0 ]
  [ "$(<"${BATS_TEST_TMPDIR}/set.log")" = 'set com.example.App .md public.json' ]

  rm -f "${BATS_TEST_TMPDIR}/set.log"
  run mac.app.default.set com.example.App
  [ "${status}" -eq 64 ]
  run mac.app.default.set com.example.App ''
  [ "${status}" -eq 64 ]
  run mac.app.default.set '' md
  [ "${status}" -eq 64 ]
  run mac.app.default.get
  [ "${status}" -eq 64 ]
  run mac.app.default.get ''
  [ "${status}" -eq 64 ]
  run mac.app.default.get md txt
  [ "${status}" -eq 64 ]
  [ ! -e "${BATS_TEST_TMPDIR}/set.log" ]

  shell.command.require() { return 69; }
  run mac.app.default.get md
  [ "${status}" -eq 69 ]
  use_platform ubuntu 24.04 noble
  shell.command.require() { return 0; }
  run mac.app.default.set com.example.App md
  [ "${status}" -eq 69 ]
}

@test "default app functions run the real Launch Services script on macOS without changing a handler" {
  [ "$(uname -s)" = Darwin ] || skip 'Launch Services exists only on macOS.'
  # Neither type is declared, so set skips both and nothing changes.
  run --separate-stderr mac.app.default.set com.example.BashStockTest zzbashstocktest public.bashstock-test
  [ "${status}" -eq 0 ]
  [[ "${stderr}" == *'Skipped zzbashstocktest, which this macOS does not declare as a file type.'* ]]
  [[ "${stderr}" == *'Skipped public.bashstock-test, which this macOS does not declare as a file type.'* ]]
  run mac.app.default.get public.bashstock-test
  [ "${status}" -eq 1 ]
  run mac.app.default.get .zzbashstocktest
  [ "${status}" -eq 1 ]
}

@test "Xcode opens in the App Store only when it is missing" {
  use_platform darwin
  OPEN_LOG="${BATS_TEST_TMPDIR}/open.log"
  XCODE="${BATS_TEST_TMPDIR}/Xcode.app"
  open() { printf '%s\n' "$*" >>"${OPEN_LOG}"; }
  _xcode.app-path() { printf '%s\n' "${XCODE}"; }

  run --separate-stderr _xcode.app-store.open
  [ "${status}" -eq 0 ]
  [ "$(<"${OPEN_LOG}")" = 'macappstore://apps.apple.com/app/id497799835' ]
  [[ "${stderr}" == *'Click Get in the App Store to install Xcode.'* ]]

  mkdir -p "${XCODE}"
  : >"${OPEN_LOG}"
  run --separate-stderr _xcode.app-store.open
  [ "${status}" -eq 0 ]
  [ -z "${stderr}" ]
  [ ! -s "${OPEN_LOG}" ]

  rmdir "${XCODE}"
  open() { return 3; }
  run _xcode.app-store.open
  [ "${status}" -eq 3 ]
}

@test "the Full Disk Access hint and the VS Code Extensions view are public steps" {
  use_platform darwin
  run --separate-stderr mac.security.full-disk-access.show-hint
  [ "${status}" -eq 0 ]
  [ "${stderr}" = 'bashstock: Enable Full Disk Access for Visual Studio Code and Terminal in Privacy & Security.' ]
  run mac.security.full-disk-access.show-hint now
  [ "${status}" -eq 64 ]

  shell.command.require() { [ "$1" = code ]; }
  code() { printf '%s\n' "$*" >"${BATS_TEST_TMPDIR}/code.log"; }
  run vscode.show-extensions
  [ "${status}" -eq 0 ]
  [ "$(<"${BATS_TEST_TMPDIR}/code.log")" = '--command workbench.view.extensions' ]
  run vscode.show-extensions now
  [ "${status}" -eq 64 ]
  shell.command.require() { return 69; }
  run vscode.show-extensions
  [ "${status}" -eq 69 ]

  use_platform ubuntu 24.04 noble
  run mac.security.full-disk-access.show-hint
  [ "${status}" -eq 69 ]
}

@test "macOS setup runs every settings step in order and stops at the first failure" {
  use_platform darwin
  HOME="${BATS_TEST_TMPDIR}/home"
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  mkdir -p "${HOME}"
  shell.command.exists() { [[ "$1" != wget || "${WGET_PRESENT:-0}" == 1 ]]; }
  _shell.command.run-step() {
    printf '%s\n' "$*" >>"${STEP_LOG}"
    [[ "$1" != "${FAILED_STEP:-}" ]] || return 75
    if [[ "$1" == dir.ensure ]]; then "$@"; fi
  }
  run --separate-stderr mac.setup
  [ "${status}" -eq 0 ]
  [ -f "${HOME}/.env" ] && [ -d "${HOME}/.local/bin" ]
  # Every step runs once, in this order. The Command Line Tools come first, so
  # an outdated macOS stops the setup before any change, and natural scrolling
  # is only suggested at the end, in both directions.
  [ "$(<"${STEP_LOG}")" = "xcode.command-line-tools.install
security.sudo.passwordless.enable
env.dotenv.register ${HOME}/.env
shell.zsh.enable-interactive-comments
dir.ensure ${HOME}/.local/bin
env.add-path ${HOME}/.local/bin
shell.completion.enable-ignore-case
security.certificate.configure-curl
mac.homebrew.cask.disable-quarantine
mac.homebrew.disable-ask
mac.homebrew.install
mac.homebrew.update
mac.homebrew.upgrade
net.wget.install
python.install
system.set-host-name
git.config.setup
git.config.use-osx-keychain
git.global-ignore.add .DS_Store xcuserdata/ DerivedData/
mac.power.wake-on-lan.enable
mac.power.sleep.disable
mac.system.software-update.disable-automatic-install
mac.keyboard.use-function-keys
mac.keyboard.disable-option-t
mac.keyboard.set-repeat
mac.keyboard.set-globe-key
mac.keyboard.use-windows-keys
mac.dock.set-autohide-instant
mac.pointer.smart-zoom.disable
mac.pointer.tap-to-click.enable
mac.pointer.set-tracking-speed
mac.pointer.set-scrolling-speed
display.set-mode
mac.menu-bar.show-sound
mac.dock.hide-recent-applications
mac.dock.set-minimize-effect
mac.dock.set-position
mac.finder.set-show-hidden-files
mac.finder.set-show-extensions
mac.finder.set-show-path-in-title
mac.finder.set-show-tab-bar
mac.finder.set-show-sidebar-tags
mac.finder.set-show-path-bar
mac.finder.set-show-status-bar
mac.finder.set-folders-first
mac.finder.set-search-scope
mac.finder.set-view-style
mac.finder.set-network-ds-store
mac.finder.set-usb-ds-store
mac.finder.set-extension-change-warning
mac.finder.set-open-shortcut
mac.finder.set-trash-shortcut
mac.finder.set-back-forward-shortcuts
mac.app.terminal.set-show-tab-bar
mac.app.remove-bundled
mac.security.quarantine.remove
mac.security.full-disk-access.show-hint
mac.security.full-disk-access.require
mac.animation.set-window
mac.animation.set-window-resize-time
mac.animation.set-scroll
mac.animation.set-quick-look
mac.animation.set-dock-launch
mac.animation.set-mission-control-duration
mac.animation.set-finder
mac.animation.set-mail
mac.security.gatekeeper.disable
mac.keyboard.add-shortcut" ]
  # The window keys for the HHKB are left to mac.setup-hhkb.
  [[ "${stderr}" == *'run mac.setup-hhkb for the window keys.' ]]
  # The mouse hint comes right before the HHKB hint, the last line.
  [ "$(tail -n 2 <<<"${stderr}" | head -n 1)" = \
    'bashstock: Natural scrolling is unchanged: run mac.pointer.natural-scrolling.disable to turn it off, or mac.pointer.natural-scrolling.enable to turn it on.' ]

  : >"${STEP_LOG}"
  WGET_PRESENT=1 run mac.setup
  [ "${status}" -eq 0 ]
  ! grep -Fxq net.wget.install "${STEP_LOG}" || false

  : >"${STEP_LOG}"
  FAILED_STEP=security.certificate.configure-curl run mac.setup
  [ "${status}" -eq 75 ]
  [ "$(tail -n 1 "${STEP_LOG}")" = security.certificate.configure-curl ]
  ! grep -Fxq mac.homebrew.install "${STEP_LOG}" || false

  # A failed step stops the setup, and the closing hints are not shown.
  : >"${STEP_LOG}"
  FAILED_STEP=mac.keyboard.set-repeat
  run --separate-stderr mac.setup
  [ "${status}" -eq 75 ]
  [ "$(tail -n 1 "${STEP_LOG}")" = mac.keyboard.set-repeat ]
  ! grep -Fq mac.dock.set-autohide-instant "${STEP_LOG}" || false
  [[ "${stderr}" != *'natural-scrolling'* ]]

  run mac.setup now
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run mac.setup
  [ "${status}" -eq 69 ]
}

@test "macOS HHKB setup assigns the window keys and stops at the first failure" {
  use_platform darwin
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  _shell.command.run-step() {
    printf '%s\n' "$*" >>"${STEP_LOG}"
    [[ "$1" != "${FAILED_STEP:-}" ]] || return 75
  }
  run --separate-stderr mac.setup-hhkb
  [ "${status}" -eq 0 ]
  [ "$(<"${STEP_LOG}")" = 'mac.window.set-tiling-shortcuts
mac.window.set-full-screen-shortcut' ]
  [[ "${stderr}" == *'Open the applications again to use the new keys.'* ]]
  [ "$(tail -n 1 <<<"${stderr}")" = \
    'bashstock: HHKB with yuusakuri/qmk_firmware: press Fn + E for the macOS layer, or Fn + W for the Windows/Linux layer.' ]

  # A failed step stops the setup, and the closing hints are not shown.
  : >"${STEP_LOG}"
  FAILED_STEP=mac.window.set-tiling-shortcuts
  run --separate-stderr mac.setup-hhkb
  [ "${status}" -eq 75 ]
  [ "$(<"${STEP_LOG}")" = mac.window.set-tiling-shortcuts ]
  [[ "${stderr}" != *'HHKB'* ]]

  run mac.setup-hhkb now
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run mac.setup-hhkb
  [ "${status}" -eq 69 ]
}

@test "macOS external setup installs each tool as its own step and stops at the first failure" {
  use_platform darwin
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  _shell.command.run-step() {
    printf '%s\n' "$*" >>"${STEP_LOG}"
    [[ "$1" != "${FAILED_STEP:-}" ]] || return 75
  }
  _mac.hypervisor.is-available() { return 0; }
  android.sdk-platform.latest-version() { printf '37.2\n'; }
  run --separate-stderr mac.setup-external
  [ "${status}" -eq 0 ]
  # One step per formula and cask, without duti, and VS Code through its install function.
  [ "$(<"${STEP_LOG}")" = 'security.sudo.passwordless.enable
shell.editor.set-default code --wait bash,zsh
_xcode.app-store.open
sqlite.install
postgresql.install
rust.install
ffmpeg.install
node.pnpm.install
dir.tree.install
file.ripgrep.install
path.fd.install
gh.install
shell.shellcheck.install
shell.shfmt.install
mac.font.udev-gothic.install
python.pipx.install
node.install
jdk.install
ruby.install
go.install
docker.colima.install
docker.install
docker.rancher-desktop.install
chrome.install
chromium.install
brave.install
firefox.install
obs.install
zoom.install
webex.install
vscode.install
android.studio.install
android.sdk.install
android.platform-tools.install
android.build-tools.install
android.command-line-tools.install
android.emulator.install
android.sdk-platform.install 37.2
flutter.install
git.sourcetree.install
thunderbird.install
discord.install
google-drive.install
dropbox.install
megasync.install
onedrive.install
gimp.install
adobe-acrobat-reader.install
iina.install
picview.install
keka.install
keyboard.karabiner-elements.install
keyboard.google-japanese-input.install
keyboard.google-japanese-input.set-half-width-space
keyboard.google-japanese-input.use-windows-keys
keyboard.google-japanese-input.enable
marta.install
antigravity.install
antigravity.ide.install
opencode.install
claude-code.install
codex.install
claude-desktop.install
chatgpt.install
qmk.toolbox.install
qmk.cli.install
supabase.install
graphviz.install
plantuml.install
utm.install
wireshark.install
samba.client.install
mac.security.quarantine.remove
vscode.show-extensions
vscode.set-default-app
iina.set-default-app
picview.set-default-app
keka.set-default-app
xcode.install
ios.simulator.install' ]

  : >"${STEP_LOG}"
  FAILED_STEP=docker.colima.install
  run --separate-stderr mac.setup-external
  [ "${status}" -eq 75 ]
  [ "$(tail -n 1 "${STEP_LOG}")" = docker.colima.install ]

  # Without Hypervisor.framework, Colima and the Docker CLI are only installed,
  # and the setup continues.
  : >"${STEP_LOG}"
  FAILED_STEP=''
  _mac.hypervisor.is-available() { return 1; }
  run --separate-stderr mac.setup-external
  [ "${status}" -eq 0 ]
  [ "$(grep -A 1 -Fx go.install "${STEP_LOG}")" = "go.install
docker.colima.install --no-start" ]
  ! grep -Eq '^(docker\.colima\.install|docker\.install)$' "${STEP_LOG}" || false
  [ "$(tail -n 1 "${STEP_LOG}")" = ios.simulator.install ]
  [[ "${stderr}" == *'Colima and Docker are installed but not started: Hypervisor.framework is unavailable.'* ]]

  run mac.setup-external now
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run mac.setup-external
  [ "${status}" -eq 69 ]
}

@test "Xcode install opens the App Store, waits for the install, then selects Xcode and finishes its first launch once" {
  use_platform darwin
  LOG="${BATS_TEST_TMPDIR}/xcode.log"
  APP="${BATS_TEST_TMPDIR}/Xcode.app"
  : >"${LOG}"
  _xcode.app-path() { printf '%s\n' "${APP}"; }
  open() { printf 'open %s\n' "$*" >>"${LOG}"; }
  shell.command.run-as-root() { printf 'root %s\n' "$*" >>"${LOG}"; }
  SELECTED=/Library/Developer/CommandLineTools
  xcode-select() { [ "$1" = -p ] && printf '%s\n' "${SELECTED}"; }
  xcodebuild() { printf 'check %s\n' "$*" >>"${LOG}"; return "${CHECK_STATUS:-1}"; }
  terminal.is-available() { return 0; }
  shell.pause() { printf 'pause\n' >>"${LOG}"; [[ -z "${INSTALL_DURING_PAUSE:-}" ]] || mkdir -p "${APP}"; }

  # Missing and still missing after Enter: the App Store opened, and the install stops.
  run --separate-stderr xcode.install
  [ "${status}" -eq 69 ]
  [ "$(<"${LOG}")" = 'open macappstore://apps.apple.com/app/id497799835
pause' ]
  [[ "${stderr}" == *'Click Get in the App Store to install Xcode.'*'run this again.'* ]]

  # Installed while the user waited: Xcode is selected, licensed, and launched once.
  : >"${LOG}"
  INSTALL_DURING_PAUSE=1 run xcode.install
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = "open macappstore://apps.apple.com/app/id497799835
pause
root xcode-select -s ${APP}
check -license check
root xcodebuild -license accept
check -checkFirstLaunchStatus
root xcodebuild -runFirstLaunch" ]

  # Done already: nothing opens and nothing runs as root.
  : >"${LOG}"
  SELECTED="${APP}/Contents/Developer"
  CHECK_STATUS=0 run xcode.install
  [ "${status}" -eq 0 ]
  ! grep -q '^root\|^pause\|^open' "${LOG}" || false

  # Without a terminal, a missing Xcode stops after the App Store opens.
  rm -rf "${APP}"
  : >"${LOG}"
  terminal.is-available() { return 1; }
  run xcode.install
  [ "${status}" -eq 69 ]
  [ "$(<"${LOG}")" = 'open macappstore://apps.apple.com/app/id497799835' ]

  # A failed open stops before waiting.
  open() { return 3; }
  terminal.is-available() { return 0; }
  : >"${LOG}"
  run xcode.install
  [ "${status}" -eq 3 ]
  [ ! -s "${LOG}" ]

  run xcode.install now
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run xcode.install
  [ "${status}" -eq 69 ]
}

@test "iOS Simulator runtime downloads only when no iOS runtime is installed" {
  use_platform darwin
  LOG="${BATS_TEST_TMPDIR}/sim.log"
  shell.command.require() { return 0; }
  # Like simctl, the available filter drops the runtimes that cannot be used.
  xcrun() {
    [ "$1 $2 $3 $4" = 'simctl list runtimes available' ] || return 99
    printf '%s\n' "${RUNTIMES:-== Runtimes ==}" | grep -v unavailable
  }
  xcodebuild() { printf '%s\n' "$*" >>"${LOG}"; }
  RUNTIMES=$'== Runtimes ==\niOS 26.2 (26.2 - 23C54) - com.apple.CoreSimulator.SimRuntime.iOS-26-2'
  run ios.simulator.install
  [ "${status}" -eq 0 ]
  [ ! -e "${LOG}" ]
  RUNTIMES=$'== Runtimes ==\nwatchOS 26.2 (26.2 - 23S303) - com.apple.CoreSimulator.SimRuntime.watchOS-26-2'
  run ios.simulator.install
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = '-downloadPlatform iOS' ]
  # An iOS runtime that the selected Xcode cannot use is downloaded again.
  : >"${LOG}"
  RUNTIMES=$'== Runtimes ==\niOS 18.0 (18.0 - 22A3354) - com.apple.CoreSimulator.SimRuntime.iOS-18-0 (unavailable, runtime profile not found)'
  run ios.simulator.install
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = '-downloadPlatform iOS' ]
  run ios.simulator.install extra
  [ "${status}" -eq 64 ]
}

@test "global Git ignore patterns are added once to the ignore file" {
  HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${HOME}"
  unset XDG_CONFIG_HOME GIT_CONFIG_GLOBAL
  run git.global-ignore.add .DS_Store xcuserdata/ DerivedData/
  [ "${status}" -eq 0 ]
  run git.global-ignore.add .DS_Store
  [ "${status}" -eq 0 ]
  [ "$(<"${HOME}/.config/git/ignore")" = '.DS_Store
xcuserdata/
DerivedData/' ]

  # core.excludesfile wins with ~ expanded as Git does, and a last line without a newline is ended first.
  git config --global core.excludesfile '~/custom-ignore'
  printf 'build' >"${HOME}/custom-ignore"
  run git.global-ignore.add xcuserdata/
  [ "${status}" -eq 0 ]
  [ "$(<"${HOME}/custom-ignore")" = 'build
xcuserdata/' ]
  [ ! -e "${PWD}/~" ]
  # ~user/ is the home folder of that user.
  local user=''
  user="$(id -un)"
  git config --global core.excludesfile "~${user}/named-ignore"
  local named_home=''
  named_home="$(eval "printf '%s' ~${user}")"
  if [[ -w "${named_home}" && "${named_home}" == "${HOME}" ]]; then
    run git.global-ignore.add DerivedData/
    [ "${status}" -eq 0 ]
    [ "$(<"${HOME}/named-ignore")" = DerivedData/ ]
  fi

  # A symbolic link is kept, and its target gets the pattern.
  mkdir -p "${HOME}/dotfiles"
  printf 'build\n' >"${HOME}/dotfiles/gitignore"
  ln -s "${HOME}/dotfiles/gitignore" "${HOME}/linked-ignore"
  git config --global core.excludesfile "${HOME}/linked-ignore"
  run git.global-ignore.add .DS_Store
  [ "${status}" -eq 0 ]
  [ -L "${HOME}/linked-ignore" ]
  [ "$(<"${HOME}/dotfiles/gitignore")" = 'build
.DS_Store' ]

  # A setting in an included configuration counts too.
  git config --global --unset core.excludesfile
  printf '[core]\n\texcludesfile = %s\n' "${HOME}/included-ignore" >"${HOME}/extra.gitconfig"
  git config --global include.path "${HOME}/extra.gitconfig"
  run git.global-ignore.add .DS_Store
  [ "${status}" -eq 0 ]
  [ "$(<"${HOME}/included-ignore")" = .DS_Store ]

  run git.global-ignore.add
  [ "${status}" -eq 64 ]
  run git.global-ignore.add ''
  [ "${status}" -eq 64 ]
  run git.global-ignore.add $'a\nb'
  [ "${status}" -eq 64 ]
}

@test "macOS preference functions write the expected defaults and restart the Dock" {
  use_platform darwin
  record_root_commands
  shell.command.require() { [ "$1" = 'pmset' ]; }
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  KILLALL_LOG="${BATS_TEST_TMPDIR}/killall.log"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; }
  killall() { printf '%s\n' "$*" >>"${KILLALL_LOG}"; }
  # The pointer settings apply to the current session through activateSettings.
  ACTIVATE_LOG="${BATS_TEST_TMPDIR}/activate.log"
  ACTIVATE="${BATS_TEST_TMPDIR}/activateSettings"
  _mac.activate-settings.path() { printf '%s\n' "${ACTIVATE}"; }
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" >>"%s"\n' "${ACTIVATE_LOG}" >"${ACTIVATE}"
  chmod +x "${ACTIVATE}"

  run mac.keyboard.use-function-keys
  [ "${status}" -eq 0 ]
  run mac.keyboard.set-repeat
  [ "${status}" -eq 0 ]
  run mac.keyboard.set-repeat 15 2
  [ "${status}" -eq 0 ]
  run mac.keyboard.set-repeat fast
  [ "${status}" -eq 64 ]
  run mac.pointer.set-tracking-speed
  [ "${status}" -eq 0 ]
  run mac.pointer.set-tracking-speed 1.5
  [ "${status}" -eq 0 ]
  run mac.pointer.set-scrolling-speed
  [ "${status}" -eq 0 ]
  run mac.pointer.set-scrolling-speed 0.5
  [ "${status}" -eq 0 ]
  run mac.pointer.set-double-click-speed
  [ "${status}" -eq 0 ]
  run mac.pointer.set-double-click-speed 1.5
  [ "${status}" -eq 0 ]
  run mac.pointer.set-acceleration
  [ "${status}" -eq 0 ]
  run mac.pointer.set-acceleration false
  [ "${status}" -eq 0 ]
  run mac.pointer.set-momentum-scrolling
  [ "${status}" -eq 0 ]
  run mac.pointer.set-momentum-scrolling false
  [ "${status}" -eq 0 ]
  # Every pointer call applied its settings once.
  [ "$(grep -c '^-u$' "${ACTIVATE_LOG}")" -eq 10 ]
  # The scrolling speed goes to the mouse wheel and to the trackpad.
  grep -qx 'write NSGlobalDomain com.apple.scrollwheel.scaling -float 0.5' "${DEFAULTS_LOG}"
  grep -qx 'write NSGlobalDomain com.apple.trackpad.scrolling -float 0.5' "${DEFAULTS_LOG}"
  run mac.pointer.smart-zoom.disable
  [ "${status}" -eq 0 ]
  run mac.pointer.tap-to-click.enable
  [ "${status}" -eq 0 ]
  run mac.pointer.tap-to-click.enable unexpected
  [ "${status}" -eq 64 ]
  run mac.pointer.tap-to-click.disable
  [ "${status}" -eq 0 ]
  run mac.pointer.tap-to-click.disable unexpected
  [ "${status}" -eq 64 ]
  run mac.dock.set-autohide-instant
  [ "${status}" -eq 0 ]
  run mac.dock.hide-recent-applications
  [ "${status}" -eq 0 ]
  run mac.dock.set-minimize-effect
  [ "${status}" -eq 0 ]
  run mac.dock.set-minimize-effect fade
  [ "${status}" -eq 64 ]
  run mac.dock.set-position bottom
  [ "${status}" -eq 0 ]
  run mac.dock.set-position top
  [ "${status}" -eq 64 ]
  run mac.power.wake-on-lan.enable
  [ "${status}" -eq 0 ]
  run mac.power.wake-on-lan.disable
  [ "${status}" -eq 0 ]
  run mac.power.wake-on-lan.disable now
  [ "${status}" -eq 64 ]
  run mac.power.sleep.disable
  [ "${status}" -eq 0 ]
  run mac.power.sleep.enable
  [ "${status}" -eq 0 ]
  run mac.system.software-update.enable-automatic-install
  [ "${status}" -eq 0 ]
  run mac.system.software-update.enable-automatic-install unexpected
  [ "${status}" -eq 64 ]
  run mac.system.software-update.disable-automatic-install
  [ "${status}" -eq 0 ]
  run mac.system.software-update.disable-automatic-install unexpected
  [ "${status}" -eq 64 ]

  [ "$(<"${DEFAULTS_LOG}")" = "write NSGlobalDomain com.apple.keyboard.fnState -bool true
write NSGlobalDomain InitialKeyRepeat -int 30
write NSGlobalDomain KeyRepeat -int 1
write NSGlobalDomain InitialKeyRepeat -int 15
write NSGlobalDomain KeyRepeat -int 2
write NSGlobalDomain com.apple.mouse.scaling -float 1
write NSGlobalDomain com.apple.trackpad.scaling -float 1
write NSGlobalDomain com.apple.mouse.scaling -float 1.5
write NSGlobalDomain com.apple.trackpad.scaling -float 1.5
write NSGlobalDomain com.apple.scrollwheel.scaling -float 0.5
write NSGlobalDomain com.apple.trackpad.scrolling -float 0.5
write NSGlobalDomain com.apple.scrollwheel.scaling -float 0.5
write NSGlobalDomain com.apple.trackpad.scrolling -float 0.5
write NSGlobalDomain com.apple.mouse.doubleClickThreshold -float 0.5
write NSGlobalDomain com.apple.mouse.doubleClickThreshold -float 1.5
write NSGlobalDomain com.apple.mouse.linear -bool false
write NSGlobalDomain com.apple.mouse.linear -bool true
write com.apple.driver.AppleBluetoothMultitouch.mouse MouseMomentumScroll -bool true
write com.apple.AppleMultitouchMouse MouseMomentumScroll -bool true
write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadMomentumScroll -bool true
write com.apple.AppleMultitouchTrackpad TrackpadMomentumScroll -bool true
write com.apple.driver.AppleBluetoothMultitouch.mouse MouseMomentumScroll -bool false
write com.apple.AppleMultitouchMouse MouseMomentumScroll -bool false
write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadMomentumScroll -bool false
write com.apple.AppleMultitouchTrackpad TrackpadMomentumScroll -bool false
write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadTwoFingerDoubleTapGesture -int 0
write com.apple.AppleMultitouchTrackpad TrackpadTwoFingerDoubleTapGesture -int 0
write NSGlobalDomain com.apple.trackpad.twoFingerDoubleTapGesture -int 0
write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
write com.apple.AppleMultitouchTrackpad Clicking -bool true
-currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool false
write com.apple.AppleMultitouchTrackpad Clicking -bool false
-currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 0
write NSGlobalDomain com.apple.mouse.tapBehavior -int 0
write com.apple.dock autohide-time-modifier -float 0
write com.apple.dock autohide-delay -float 0
write com.apple.dock show-recents -bool false
write com.apple.dock mineffect -string scale
write com.apple.dock orientation -string bottom" ]
  [ "$(grep -c '^Dock$' "${KILLALL_LOG}")" -eq 4 ]
  [ "$(<"${ROOT_LOG}")" = 'pmset -a womp 1
pmset -a womp 0
pmset -a sleep 0
pmset -a sleep 10
defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticallyInstallMacOSUpdates -bool true
defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticallyInstallMacOSUpdates -bool false' ]

  use_platform ubuntu 24.04 noble
  run mac.dock.set-position
  [ "${status}" -eq 69 ]
  run mac.pointer.tap-to-click.enable
  [ "${status}" -eq 69 ]
  run mac.pointer.tap-to-click.disable
  [ "${status}" -eq 69 ]
  run mac.power.sleep.disable
  [ "${status}" -eq 69 ]
  run mac.power.sleep.enable
  [ "${status}" -eq 69 ]
  run mac.system.software-update.enable-automatic-install
  [ "${status}" -eq 69 ]
  run mac.system.software-update.disable-automatic-install
  [ "${status}" -eq 69 ]
}

@test "pointer settings reject invalid values and other systems without writing" {
  use_platform darwin
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; }
  # Without activateSettings the settings are only written.
  _mac.activate-settings.path() { printf '%s\n' "${BATS_TEST_TMPDIR}/missing-activateSettings"; }
  local function='' value=''
  local speed_functions=(
    mac.pointer.set-tracking-speed mac.pointer.set-scrolling-speed mac.pointer.set-double-click-speed
  )
  local switch_functions=(mac.pointer.set-acceleration mac.pointer.set-momentum-scrolling)

  for function in "${speed_functions[@]}"; do
    for value in fast -1 1.2.3 1e2 . ' 1' '1 '; do
      run "${function}" "${value}"
      [ "${status}" -eq 64 ]
    done
    run "${function}" 1 2
    [ "${status}" -eq 64 ]
  done
  for function in "${switch_functions[@]}"; do
    for value in yes 1 TRUE False; do
      run "${function}" "${value}"
      [ "${status}" -eq 64 ]
    done
    run "${function}" true false
    [ "${status}" -eq 64 ]
  done
  [ ! -e "${DEFAULTS_LOG}" ]

  # An empty argument means the default, and decimals in either short form are accepted.
  run mac.pointer.set-scrolling-speed ''
  [ "${status}" -eq 0 ]
  run mac.pointer.set-tracking-speed .5
  [ "${status}" -eq 0 ]
  run mac.pointer.set-double-click-speed 2.
  [ "${status}" -eq 0 ]
  [ "$(<"${DEFAULTS_LOG}")" = 'write NSGlobalDomain com.apple.scrollwheel.scaling -float 0.5
write NSGlobalDomain com.apple.trackpad.scrolling -float 0.5
write NSGlobalDomain com.apple.mouse.scaling -float .5
write NSGlobalDomain com.apple.trackpad.scaling -float .5
write NSGlobalDomain com.apple.mouse.doubleClickThreshold -float 2.' ]

  rm -f "${DEFAULTS_LOG}"
  use_platform ubuntu 24.04 noble
  for function in "${speed_functions[@]}" "${switch_functions[@]}"; do
    run "${function}"
    [ "${status}" -eq 69 ]
  done
  [ ! -e "${DEFAULTS_LOG}" ]
}

@test "natural scrolling writes the shared direction and applies it when activateSettings exists" {
  use_platform darwin
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  ACTIVATE_LOG="${BATS_TEST_TMPDIR}/activate.log"
  ACTIVATE="${BATS_TEST_TMPDIR}/activateSettings"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; }
  _mac.activate-settings.path() { printf '%s\n' "${ACTIVATE}"; }
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" >>"%s"\nexit "${ACTIVATE_STATUS:-0}"\n' "${ACTIVATE_LOG}" >"${ACTIVATE}"
  chmod +x "${ACTIVATE}"

  run mac.pointer.natural-scrolling.enable
  [ "${status}" -eq 0 ]
  run mac.pointer.natural-scrolling.disable
  [ "${status}" -eq 0 ]
  [ "$(<"${DEFAULTS_LOG}")" = 'write NSGlobalDomain com.apple.swipescrolldirection -bool true
write NSGlobalDomain com.apple.swipescrolldirection -bool false' ]
  [ "$(<"${ACTIVATE_LOG}")" = '-u
-u' ]

  # A failure of activateSettings is reported after the setting was written.
  ACTIVATE_STATUS=3 run mac.pointer.natural-scrolling.disable
  [ "${status}" -eq 3 ]
  [ "$(wc -l <"${DEFAULTS_LOG}" | tr -d ' ')" -eq 3 ]

  # Without activateSettings the setting is still written and applies at the next login.
  rm -f "${ACTIVATE}"
  run mac.pointer.natural-scrolling.enable
  [ "${status}" -eq 0 ]
  [ "$(tail -n 1 "${DEFAULTS_LOG}")" = 'write NSGlobalDomain com.apple.swipescrolldirection -bool true' ]
  [ "$(wc -l <"${ACTIVATE_LOG}" | tr -d ' ')" -eq 3 ]

  rm -f "${DEFAULTS_LOG}"
  run mac.pointer.natural-scrolling.enable true
  [ "${status}" -eq 64 ]
  run mac.pointer.natural-scrolling.disable false
  [ "${status}" -eq 64 ]
  run _mac.pointer.natural-scrolling.set yes
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run mac.pointer.natural-scrolling.enable
  [ "${status}" -eq 69 ]
  run mac.pointer.natural-scrolling.disable
  [ "${status}" -eq 69 ]
  [ ! -e "${DEFAULTS_LOG}" ]
}

@test "Windows-like Japanese input keys are written for both Japanese input domains" {
  use_platform darwin
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; }

  run mac.keyboard.use-windows-keys
  [ "${status}" -eq 0 ]
  run mac.keyboard.use-windows-keys false
  [ "${status}" -eq 0 ]
  [ "$(<"${DEFAULTS_LOG}")" = 'write com.apple.inputmethod.Kotoeri JIMPrefWindowsModeKey -bool true
write com.apple.inputmethod.Kotoeri.RomajiTyping JIMPrefWindowsModeKey -bool true
write com.apple.inputmethod.Kotoeri JIMPrefWindowsModeKey -bool false
write com.apple.inputmethod.Kotoeri.RomajiTyping JIMPrefWindowsModeKey -bool false' ]

  rm -f "${DEFAULTS_LOG}"
  run mac.keyboard.use-windows-keys yes
  [ "${status}" -eq 64 ]
  run mac.keyboard.use-windows-keys true false
  [ "${status}" -eq 64 ]
  [ ! -e "${DEFAULTS_LOG}" ]
  use_platform ubuntu 24.04 noble
  run mac.keyboard.use-windows-keys
  [ "${status}" -eq 69 ]
}

@test "The Globe key setting maps named actions and does nothing by default" {
  use_platform darwin
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; }
  local action=''

  run mac.keyboard.set-globe-key
  [ "${status}" -eq 0 ]
  for action in input-source emoji dictation nothing; do
    run mac.keyboard.set-globe-key "${action}"
    [ "${status}" -eq 0 ]
  done
  [ "$(<"${DEFAULTS_LOG}")" = 'write com.apple.HIToolbox AppleFnUsageType -int 0
write com.apple.HIToolbox AppleFnUsageType -int 1
write com.apple.HIToolbox AppleFnUsageType -int 2
write com.apple.HIToolbox AppleFnUsageType -int 3
write com.apple.HIToolbox AppleFnUsageType -int 0' ]

  rm -f "${DEFAULTS_LOG}"
  for action in 0 Nothing do-nothing; do
    run mac.keyboard.set-globe-key "${action}"
    [ "${status}" -eq 64 ]
  done
  run mac.keyboard.set-globe-key nothing emoji
  [ "${status}" -eq 64 ]
  [ ! -e "${DEFAULTS_LOG}" ]

  use_platform ubuntu 24.04 noble
  run mac.keyboard.set-globe-key
  [ "${status}" -eq 69 ]
  [ ! -e "${DEFAULTS_LOG}" ]
}

@test "Finder settings write their defaults, map named choices, and restart Finder" {
  use_platform darwin
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  KILLALL_LOG="${BATS_TEST_TMPDIR}/killall.log"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; }
  killall() { printf '%s\n' "$*" >>"${KILLALL_LOG}"; return 1; }
  local function=''
  local switches=(
    set-show-hidden-files set-show-extensions set-show-path-in-title set-show-tab-bar set-show-sidebar-tags
    set-show-path-bar
    set-show-status-bar set-folders-first set-extension-change-warning set-network-ds-store
    set-usb-ds-store
  )

  # Defaults first, then the opposite value for every switch.
  for function in "${switches[@]}" set-search-scope set-view-style; do
    run "mac.finder.${function}"
    [ "${status}" -eq 0 ]
  done
  run mac.finder.set-show-hidden-files false
  [ "${status}" -eq 0 ]
  run mac.finder.set-extension-change-warning true
  [ "${status}" -eq 0 ]
  run mac.finder.set-network-ds-store true
  [ "${status}" -eq 0 ]
  run mac.finder.set-usb-ds-store true
  [ "${status}" -eq 0 ]
  for function in mac previous current; do
    run mac.finder.set-search-scope "${function}"
    [ "${status}" -eq 0 ]
  done
  for function in icon column gallery list; do
    run mac.finder.set-view-style "${function}"
    [ "${status}" -eq 0 ]
  done
  [ "$(<"${DEFAULTS_LOG}")" = 'write com.apple.finder AppleShowAllFiles -bool true
write NSGlobalDomain AppleShowAllExtensions -bool true
write com.apple.finder _FXShowPosixPathInTitle -bool true
write com.apple.finder NSWindowTabbingShoudShowTabBarKey-com.apple.finder.TBrowserWindow -bool true
write com.apple.finder ShowRecentTags -bool false
write com.apple.finder ShowPathbar -bool true
write com.apple.finder ShowStatusBar -bool true
write com.apple.finder _FXSortFoldersFirst -bool true
write com.apple.finder FXEnableExtensionChangeWarning -bool false
write com.apple.desktopservices DSDontWriteNetworkStores -bool true
write com.apple.desktopservices DSDontWriteUSBStores -bool true
write com.apple.finder FXDefaultSearchScope -string SCcf
write com.apple.finder FXPreferredViewStyle -string Nlsv
write com.apple.finder AppleShowAllFiles -bool false
write com.apple.finder FXEnableExtensionChangeWarning -bool true
write com.apple.desktopservices DSDontWriteNetworkStores -bool false
write com.apple.desktopservices DSDontWriteUSBStores -bool false
write com.apple.finder FXDefaultSearchScope -string SCev
write com.apple.finder FXDefaultSearchScope -string SCsp
write com.apple.finder FXDefaultSearchScope -string SCcf
write com.apple.finder FXPreferredViewStyle -string icnv
write com.apple.finder FXPreferredViewStyle -string clmv
write com.apple.finder FXPreferredViewStyle -string glyv
write com.apple.finder FXPreferredViewStyle -string Nlsv' ]
  # Every write restarts Finder, and a Finder that is not running is no failure.
  [ "$(grep -c '^Finder$' "${KILLALL_LOG}")" -eq 24 ]

  rm -f "${DEFAULTS_LOG}"
  for function in "${switches[@]}"; do
    run "mac.finder.${function}" yes
    [ "${status}" -eq 64 ]
    run "mac.finder.${function}" TRUE
    [ "${status}" -eq 64 ]
    run "mac.finder.${function}" true false
    [ "${status}" -eq 64 ]
  done
  for function in SCcf everywhere Current; do
    run mac.finder.set-search-scope "${function}"
    [ "${status}" -eq 64 ]
  done
  for function in Nlsv flow List; do
    run mac.finder.set-view-style "${function}"
    [ "${status}" -eq 64 ]
  done
  run mac.finder.set-search-scope mac current
  [ "${status}" -eq 64 ]
  run mac.finder.set-view-style list icon
  [ "${status}" -eq 64 ]
  run _mac.finder.write-bool com.apple.finder ShowPathbar 1
  [ "${status}" -eq 64 ]
  [ ! -e "${DEFAULTS_LOG}" ]

  use_platform ubuntu 24.04 noble
  for function in "${switches[@]}" set-search-scope set-view-style; do
    run "mac.finder.${function}"
    [ "${status}" -eq 69 ]
  done
  [ ! -e "${DEFAULTS_LOG}" ]
}

@test "Finder shortcuts are assigned to the menu items in Japanese and English" {
  use_platform darwin
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  KILLALL_LOG="${BATS_TEST_TMPDIR}/killall.log"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; }
  killall() { printf '%s\n' "$*" >>"${KILLALL_LOG}"; return 1; }
  local function=''
  local functions=(set-open-shortcut set-trash-shortcut set-back-forward-shortcuts)

  for function in "${functions[@]}"; do
    run "mac.finder.${function}"
    [ "${status}" -eq 0 ]
  done
  # The escapes reach defaults as written, and each function adds its own items.
  [ "$(<"${DEFAULTS_LOG}")" = 'write com.apple.finder NSUserKeyEquivalents -dict-add 開く @\U21A9 Open @\U21A9
write com.apple.finder NSUserKeyEquivalents -dict-add ゴミ箱に入れる \U0008 Move to Trash \U0008
write com.apple.finder NSUserKeyEquivalents -dict-add 戻る ~\UF702 Back ~\UF702 進む ~\UF703 Forward ~\UF703' ]
  [ "$(grep -c '^Finder$' "${KILLALL_LOG}")" -eq 3 ]

  rm -f "${DEFAULTS_LOG}"
  for function in "${functions[@]}"; do
    run "mac.finder.${function}" extra
    [ "${status}" -eq 64 ]
  done
  run _mac.finder.add-shortcuts Open
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  for function in "${functions[@]}"; do
    run "mac.finder.${function}"
    [ "${status}" -eq 69 ]
  done
  [ ! -e "${DEFAULTS_LOG}" ]
}

@test "Window tiling takes Control + Option + Command and the arrows, and Control and the arrows go back to the defaults" {
  use_platform darwin
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  KILLALL_LOG="${BATS_TEST_TMPDIR}/killall.log"
  ACTIVATE="${BATS_TEST_TMPDIR}/activateSettings"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; }
  killall() { printf '%s\n' "$*" >>"${KILLALL_LOG}"; }
  # Without menu keys in a domain, nothing is removed from it.
  plutil() { return 1; }
  _mac.activate-settings.path() { printf '%s\n' "${ACTIVATE}"; }
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >>"%s"\n' "${BATS_TEST_TMPDIR}/activate.log" >"${ACTIVATE}"
  chmod +x "${ACTIVATE}"
  local hotkey='write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add %s <dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>65535</integer><integer>%s</integer><integer>%s</integer></array><key>type</key><string>standard</string></dict></dict>\n'

  run mac.window.set-tiling-shortcuts
  [ "${status}" -eq 0 ]
  [ "$(<"${DEFAULTS_LOG}")" = "$(printf "${hotkey}" 240 123 10223616 241 124 10223616 237 126 10223616 \
    239 125 10223616 32 126 8650752 33 125 8650752 79 123 8650752 81 124 8650752)
export NSGlobalDomain -
export com.apple.finder -" ]
  [ "$(<"${BATS_TEST_TMPDIR}/activate.log")" = '-u' ]
  [ "$(<"${KILLALL_LOG}")" = 'Finder' ]

  # A failed write stops before the menu keys.
  rm -f "${DEFAULTS_LOG}"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; [[ "$*" != *' 241 '* ]] || return 5; }
  run mac.window.set-tiling-shortcuts
  [ "${status}" -eq 5 ]
  [ "$(wc -l <"${DEFAULTS_LOG}")" -eq 2 ]

  rm -f "${DEFAULTS_LOG}"
  run mac.window.set-tiling-shortcuts extra
  [ "${status}" -eq 64 ]
  run _mac.window.set-system-shortcut 32 true 126
  [ "${status}" -eq 64 ]
  run _mac.window.set-system-shortcut 32 yes 126 0
  [ "${status}" -eq 64 ]
  run _mac.menu-shortcuts.remove NSGlobalDomain
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run mac.window.set-tiling-shortcuts
  [ "${status}" -eq 69 ]
  [ ! -e "${DEFAULTS_LOG}" ]
}

@test "F11 enters and exits full screen, and Show Desktop lets it go" {
  use_platform darwin
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  KILLALL_LOG="${BATS_TEST_TMPDIR}/killall.log"
  ACTIVATE="${BATS_TEST_TMPDIR}/activateSettings"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; }
  killall() { printf '%s\n' "$*" >>"${KILLALL_LOG}"; }
  _mac.activate-settings.path() { printf '%s\n' "${ACTIVATE}"; }
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >>"%s"\n' "${BATS_TEST_TMPDIR}/activate.log" >"${ACTIVATE}"
  chmod +x "${ACTIVATE}"
  local keys='フルスクリーンにする \UF70E Enter Full Screen \UF70E フルスクリーンを解除 \UF70E Exit Full Screen \UF70E'

  run mac.window.set-full-screen-shortcut
  [ "${status}" -eq 0 ]
  # The escape reaches defaults as written; Finder hides the shared keys, so it gets them too.
  [ "$(<"${DEFAULTS_LOG}")" = "write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 36 <dict><key>enabled</key><false/><key>value</key><dict><key>parameters</key><array><integer>65535</integer><integer>103</integer><integer>0</integer></array><key>type</key><string>standard</string></dict></dict>
write NSGlobalDomain NSUserKeyEquivalents -dict-add ${keys}
write com.apple.finder NSUserKeyEquivalents -dict-add ${keys}" ]
  [ "$(<"${BATS_TEST_TMPDIR}/activate.log")" = '-u' ]
  [ "$(<"${KILLALL_LOG}")" = 'Finder' ]

  rm -f "${DEFAULTS_LOG}"
  run mac.window.set-full-screen-shortcut extra
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run mac.window.set-full-screen-shortcut
  [ "${status}" -eq 69 ]
  [ ! -e "${DEFAULTS_LOG}" ]
}

@test "Obsolete menu keys are removed and the other menu keys stay" {
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  defaults() {
    if [[ "$1" == export ]]; then printf 'domain %s\n' "$2"; else printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; fi
  }
  # The stub turns the domain into its menu keys, and drops the named key unless it is missing.
  plutil() {
    local input=''
    input="$(cat)"
    case "$1" in
      -extract) printf 'keys Back Fill Left' ;;
      -remove) [[ " ${input} " == *" $2 "* ]] || return 1; printf '%s' "${input/ $2/}" ;;
    esac
  }

  run _mac.menu-shortcuts.remove com.apple.finder Fill 'Return to Previous Size'
  [ "${status}" -eq 0 ]
  [ "$(<"${DEFAULTS_LOG}")" = 'write com.apple.finder NSUserKeyEquivalents keys Back Left' ]

  # A domain without menu keys is not written.
  rm -f "${DEFAULTS_LOG}"
  plutil() { cat >/dev/null; return 1; }
  run _mac.menu-shortcuts.remove com.apple.finder Fill
  [ "${status}" -eq 0 ]
  [ ! -e "${DEFAULTS_LOG}" ]
}

@test "macOS cleanup functions remove bundled applications and ask before disabling Gatekeeper" {
  use_platform darwin
  record_root_commands
  OPEN_LOG="${BATS_TEST_TMPDIR}/open.log"
  killall() { :; }
  sleep() { :; }
  open() { printf '%s\n' "$*" >>"${OPEN_LOG}"; }

  run mac.app.remove-bundled
  [ "${status}" -eq 0 ]
  grep -Fq '/Applications/GarageBand.app' "${ROOT_LOG}"
  # Only bundles with the attribute are cleared, also inside a folder; the others are not walked.
  APPLICATIONS="${BATS_TEST_TMPDIR}/Applications"
  mkdir -p "${APPLICATIONS}/Downloaded App.app" "${APPLICATIONS}/Xcode.app" \
    "${APPLICATIONS}/Vendor/Vendor App.app" "${APPLICATIONS}/Vendor/Bundled.app"
  _mac.security.quarantine.applications-directory() { printf '%s\n' "${APPLICATIONS}"; }
  xattr() { [ "$1" = -p ] && [ "$2" = com.apple.quarantine ] && [[ "$3" == *'/Downloaded App.app' || "$3" == *'/Vendor App.app' ]]; }
  : >"${ROOT_LOG}"
  run mac.security.quarantine.remove
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = "xattr -r -d com.apple.quarantine ${APPLICATIONS}/Downloaded App.app
xattr -r -d com.apple.quarantine ${APPLICATIONS}/Vendor/Vendor App.app" ]
  run mac.security.quarantine.remove now
  [ "${status}" -eq 64 ]

  # spctl refuses until the user confirms in System Settings. When spctl does not
  # open System Settings, the function opens Privacy & Security.
  shell.command.run-as-root() { printf '%s\n' "$*" >>"${ROOT_LOG}"; [[ "$1" != spctl ]]; }
  sleep() { :; }
  _mac.system-settings.is-running() { return 1; }
  : >"${OPEN_LOG}"
  run --separate-stderr mac.security.gatekeeper.disable
  [ "${status}" -eq 0 ]
  grep -Fqx 'spctl --master-disable' "${ROOT_LOG}"
  [[ "${stderr}" == *'Allow applications from anywhere'* ]]
  [ "$(<"${OPEN_LOG}")" = 'x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension' ]

  # spctl opened System Settings itself, so a second window is not opened.
  SETTINGS_CHECKS="${BATS_TEST_TMPDIR}/settings-checks"
  : >"${SETTINGS_CHECKS}"
  _mac.system-settings.is-running() {
    printf 'x' >>"${SETTINGS_CHECKS}"
    [ "$(wc -c <"${SETTINGS_CHECKS}" | tr -d ' ')" -ge 3 ]
  }
  : >"${OPEN_LOG}"
  run --separate-stderr mac.security.gatekeeper.disable
  [ "${status}" -eq 0 ]
  [ ! -s "${OPEN_LOG}" ]

  # System Settings was already open, so Privacy & Security is shown in it.
  _mac.system-settings.is-running() { return 0; }
  run --separate-stderr mac.security.gatekeeper.disable
  [ "${status}" -eq 0 ]
  [ "$(<"${OPEN_LOG}")" = 'x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension' ]
}

@test "Full Disk Access targets resolve commands, bundles, and Python frameworks" {
  local root=''
  root="$(CDPATH='' cd -P -- "${BATS_TEST_TMPDIR}" && pwd -P)"
  mkdir -p "${root}/bin" "${root}/Tool.app/Contents/MacOS" "${root}/home/Applications/BashstockSample.app" \
    "${root}/Python.framework/Versions/3.12/bin" \
    "${root}/Python.framework/Versions/3.12/Resources/Python.app/Contents/MacOS"
  printf '#!/bin/sh\n' >"${root}/Tool.app/Contents/MacOS/tool"
  printf '#!/bin/sh\n' >"${root}/Python.framework/Versions/3.12/bin/python3.12"
  chmod +x "${root}/Tool.app/Contents/MacOS/tool" "${root}/Python.framework/Versions/3.12/bin/python3.12"
  ln -s ../Tool.app/Contents/MacOS/tool "${root}/bin/tool"
  ln -s ../Python.framework/Versions/3.12/bin/python3.12 "${root}/bin/python3.12"
  PATH="${root}/bin:${PATH}"
  HOME="${root}/home"

  run mac.security.full-disk-access.target-paths tool
  [ "${status}" -eq 0 ]
  [ "${output}" = "${root}/Tool.app" ]
  run mac.security.full-disk-access.target-paths python3.12
  [ "${status}" -eq 0 ]
  [ "${output}" = "${root}/Python.framework/Versions/3.12/bin/python3.12
${root}/Python.framework/Versions/3.12/Resources/Python.app" ]
  run mac.security.full-disk-access.target-paths BashstockSample
  [ "${status}" -eq 0 ]
  [ "${output}" = "${root}/home/Applications/BashstockSample.app" ]

  run mac.security.full-disk-access.target-paths bashstock-missing-application
  [ "${status}" -eq 1 ]
  run mac.security.full-disk-access.target-paths "${root}/missing"
  [ "${status}" -eq 66 ]
  run mac.security.full-disk-access.target-paths ''
  [ "${status}" -eq 64 ]
  run mac.security.full-disk-access.target-paths tool BashstockSample
  [ "${status}" -eq 64 ]
}

@test "Full Disk Access opens System Settings and reveals ad hoc signed programs" {
  use_platform darwin
  local root=''
  root="$(CDPATH='' cd -P -- "${BATS_TEST_TMPDIR}" && pwd -P)"
  mkdir -p "${root}/Tool.app"
  OPEN_LOG="${BATS_TEST_TMPDIR}/open.log"
  open() { printf '%s\n' "$*" >>"${OPEN_LOG}"; }
  codesign() { printf 'Identifier=tool\nSignature=adhoc\n' >&2; }

  run --separate-stderr mac.security.full-disk-access.open "${root}/Tool.app"
  [ "${status}" -eq 0 ]
  [ "$(<"${OPEN_LOG}")" = "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles
-R ${root}/Tool.app" ]
  [[ "${stderr}" == *"Add to Full Disk Access: ${root}/Tool.app"* ]]
  [[ "${stderr}" == *'Ad hoc signed'* ]]

  # A name that cannot be resolved stops before System Settings opens.
  : >"${OPEN_LOG}"
  run mac.security.full-disk-access.open "${root}/missing"
  [ "${status}" -eq 66 ]
  [ ! -s "${OPEN_LOG}" ]

  use_platform ubuntu 24.04 noble
  run mac.security.full-disk-access.open
  [ "${status}" -eq 69 ]
}

@test "Full Disk Access is reported by whether the system privacy database opens" {
  use_platform darwin
  local database="${BATS_TEST_TMPDIR}/TCC.db"
  [ "$(_mac.security.full-disk-access.database)" = '/Library/Application Support/com.apple.TCC/TCC.db' ]
  _mac.security.full-disk-access.database() { printf '%s\n' "${database}"; }

  run mac.security.full-disk-access.is-granted
  [ "${status}" -eq 1 ]
  : >"${database}"
  run mac.security.full-disk-access.is-granted
  [ "${status}" -eq 0 ]
  [ -z "${output}" ]
  run mac.security.full-disk-access.is-granted extra
  [ "${status}" -eq 64 ]

  use_platform ubuntu 24.04 noble
  run mac.security.full-disk-access.is-granted
  [ "${status}" -eq 69 ]
}

@test "property list setting starts an empty file as an empty dictionary, rewrites OpenStep files as XML, and still refuses broken ones" {
  local file="${BATS_TEST_TMPDIR}/KeyBindings/DefaultKeyBinding.dict"
  PLUTIL_LOG="${BATS_TEST_TMPDIR}/plutil.log"
  # The mock accepts only files that contain a dictionary.
  plutil() {
    printf '%s\n' "$*" >>"${PLUTIL_LOG}"
    [[ "$1" != -lint ]] || grep -q '<dict' "${@: -1}"
  }
  mkdir -p "$(dirname "${file}")"
  : >"${file}"
  run mac.plist.set "${file}" '~t' 'noop:'
  [ "${status}" -eq 0 ]
  grep -q '<dict/>' "${file}"
  grep -qx -- "-replace ~t -string noop: ${file}" "${PLUTIL_LOG}"

  printf 'not a property list\n' >"${file}"
  : >"${PLUTIL_LOG}"
  run mac.plist.set "${file}" '~t' 'noop:'
  [ "${status}" -eq 65 ]
  [ "$(<"${file}")" = 'not a property list' ]
  if grep -q -- -replace "${PLUTIL_LOG}"; then return 1; fi

  # plutil cannot write the OpenStep format, so such a file is rewritten as XML first.
  plutil() {
    printf '%s\n' "$*" >>"${PLUTIL_LOG}"
    case "$1" in
      -replace) grep -q '<?xml' "${@: -1}" ;;
      -convert) printf '<?xml version="1.0"?>\n<dict/>\n' >"${@: -1}" ;;
    esac
  }
  printf '{\n    "~t" = ("noop:");\n}\n' >"${file}"
  : >"${PLUTIL_LOG}"
  run mac.plist.set "${file}" '~t' 'noop:'
  [ "${status}" -eq 0 ]
  grep -qx -- "-convert xml1 ${file}" "${PLUTIL_LOG}"
  [ "$(grep -c -- -replace "${PLUTIL_LOG}")" -eq 2 ]

  # A file that cannot be converted is reported as not writable.
  plutil() { [[ "$1" == -lint ]]; }
  run mac.plist.set "${file}" '~t' 'noop:'
  [ "${status}" -eq 74 ]
}

@test "keyboard shortcut guide opens Shortcuts and lists each shortcut with its action and key" {
  use_platform darwin
  OPEN_LOG="${BATS_TEST_TMPDIR}/open.log"
  open() { printf '%s\n' "$*" >>"${OPEN_LOG}"; }
  shortcuts() { [ "$1" = list ] || return 99; printf 'Morning\n'; }

  # The list is empty, so nothing opens and nothing is written.
  run --separate-stderr mac.keyboard.add-shortcut
  [ "${status}" -eq 0 ]
  [ ! -e "${OPEN_LOG}" ]
  [ -z "${stderr}" ]

  # With entries, the guide lists them in order and marks the existing one.
  shortcuts() { printf 'Lock Screen\n'; }
  _mac.keyboard.shortcuts() { printf '%s\n' 'Lock Screen|Lock Screen|Control + L' 'Next|Next Action|Control + N'; }
  run --separate-stderr mac.keyboard.add-shortcut
  [ "${status}" -eq 0 ]
  [ "$(<"${OPEN_LOG}")" = '-b com.apple.shortcuts' ]
  [[ "${stderr}" == *'Add Keyboard Shortcut'* ]]
  [ "$(tail -n 2 <<<"${stderr}")" = 'bashstock:   Lock Screen: action Lock Screen, key Control + L (exists; check its key)
bashstock:   Next: action Next Action, key Control + N' ]

  # Without the shortcuts command the guide still appears; a failed open stops it.
  shortcuts() { return 127; }
  run --separate-stderr mac.keyboard.add-shortcut
  [ "${status}" -eq 0 ]
  [[ "${stderr}" != *'exists'* ]]
  : >"${OPEN_LOG}"
  open() { return 1; }
  run --separate-stderr mac.keyboard.add-shortcut
  [ "${status}" -eq 1 ]
  [[ "${stderr}" != *'Add Keyboard Shortcut'* ]]

  run mac.keyboard.add-shortcut extra
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run mac.keyboard.add-shortcut
  [ "${status}" -eq 69 ]
}

@test "Terminal tab bar is shown in new windows without restarting Terminal" {
  use_platform darwin
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  defaults() { printf '%s\n' "$*" >>"${DEFAULTS_LOG}"; }
  killall() { printf 'killall %s\n' "$*" >>"${DEFAULTS_LOG}"; }
  run mac.app.terminal.set-show-tab-bar
  [ "${status}" -eq 0 ]
  run mac.app.terminal.set-show-tab-bar false
  [ "${status}" -eq 0 ]
  [ "$(<"${DEFAULTS_LOG}")" = 'write com.apple.Terminal NSWindowTabbingShoudShowTabBarKey-TTWindow-TTWindowController-TTWindowController-VT-FS -bool true
write com.apple.Terminal NSWindowTabbingShoudShowTabBarKey-TTWindow-TTWindowController-TTWindowController-VT-FS -bool false' ]

  rm -f "${DEFAULTS_LOG}"
  run mac.app.terminal.set-show-tab-bar yes
  [ "${status}" -eq 64 ]
  run mac.app.terminal.set-show-tab-bar true false
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run mac.app.terminal.set-show-tab-bar
  [ "${status}" -eq 69 ]
  [ ! -e "${DEFAULTS_LOG}" ]
}

@test "shell startup helpers for Zsh and Homebrew casks write one line each" {
  HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${HOME}"
  shell.zsh.enable-interactive-comments
  shell.zsh.enable-interactive-comments
  mac.homebrew.cask.disable-quarantine
  mac.homebrew.cask.disable-quarantine
  mac.homebrew.disable-ask
  mac.homebrew.disable-ask
  [ "$(grep -c '^setopt interactivecomments$' "${HOME}/.zshrc")" -eq 1 ]
  [ "$(grep -c '^export HOMEBREW_CASK_OPTS=--no-quarantine$' "${HOME}/.zshrc")" -eq 1 ]
  [ "$(grep -c '^export HOMEBREW_CASK_OPTS=--no-quarantine$' "${HOME}/.bashrc")" -eq 1 ]
  [ "${HOMEBREW_CASK_OPTS}" = '--no-quarantine' ]
  [ "$(grep -c '^export HOMEBREW_NO_ASK=1$' "${HOME}/.zshrc")" -eq 1 ]
  [ "$(grep -c '^export HOMEBREW_NO_ASK=1$' "${HOME}/.bashrc")" -eq 1 ]
  [ "${HOMEBREW_NO_ASK}" = 1 ]
}

@test "the default ADB device applies to later calls in the same shell" {
  run android.device.set-default 'bad serial'
  [ "${status}" -eq 64 ]
  android.device.set-default emulator-5554
  [ "${ANDROID_SERIAL}" = 'emulator-5554' ]
  unset ANDROID_SERIAL
}

# @description Run administrator commands below FAKE_ROOT and record them; sudo reports SUDO_RESULT.
use_fake_sudoers() {
  FAKE_ROOT="${BATS_TEST_TMPDIR}/root"
  ROOT_LOG="${BATS_TEST_TMPDIR}/root.log"
  SUDO_RESULT="${SUDO_RESULT:-0}"
  mkdir -p "${FAKE_ROOT}"
  : >"${ROOT_LOG}"
  user.exists() { [[ "$1" != 'missing' ]]; }
  # shellcheck disable=SC2317
  shell.command.run-as-root() {
    printf '%s\n' "$*" >>"${ROOT_LOG}"
    case "$1" in
      visudo) return 0 ;;
      sudo) return "${SUDO_RESULT}" ;;
      install)
        if [[ "$2" == '-d' ]]; then mkdir -p "${FAKE_ROOT}$5"; else cp -- "$4" "${FAKE_ROOT}$5"; fi
        ;;
      rm) rm -f -- "${FAKE_ROOT}${*: -1}" ;;
    esac
  }
}

@test "passwordless sudo is granted through a checked drop-in file without an editor" {
  use_fake_sudoers
  run security.sudo.passwordless.enable first.last
  [ "${status}" -eq 0 ]
  [ "$(<"${FAKE_ROOT}/etc/sudoers.d/zz-bashstock-passwordless-first_-last")" = 'first.last ALL=(ALL) NOPASSWD: ALL' ]
  grep -Eq '^visudo -c -q -f .*/rule$' "${ROOT_LOG}"
  grep -Fqx 'install -m 0440 '"$(sed -n 's/^visudo -c -q -f //p' "${ROOT_LOG}")"' /etc/sudoers.d/zz-bashstock-passwordless-first_-last' "${ROOT_LOG}"
  grep -Fqx 'sudo -n -u first.last -- sudo -n -k true' "${ROOT_LOG}"

  SUDO_USER='invoker'
  run security.sudo.passwordless.enable
  [ "${status}" -eq 0 ]
  [ "$(<"${FAKE_ROOT}/etc/sudoers.d/zz-bashstock-passwordless-invoker")" = 'invoker ALL=(ALL) NOPASSWD: ALL' ]
}

@test "passwordless sudo leaves no rule when sudo still asks for a password" {
  SUDO_RESULT=1
  use_fake_sudoers
  run --separate-stderr security.sudo.passwordless.enable alice
  [ "${status}" -eq 69 ]
  [ ! -e "${FAKE_ROOT}/etc/sudoers.d/zz-bashstock-passwordless-alice" ]

  : >"${ROOT_LOG}"
  run --separate-stderr security.sudo.passwordless.enable missing
  [ "${status}" -eq 64 ]
  [ ! -s "${ROOT_LOG}" ]
}

@test "passwordless sudo can be revoked again, also when the rule is already gone" {
  use_fake_sudoers
  run security.sudo.passwordless.enable first.last
  [ "${status}" -eq 0 ]
  [ -e "${FAKE_ROOT}/etc/sudoers.d/zz-bashstock-passwordless-first_-last" ]

  run security.sudo.passwordless.enable first_last
  [ "${status}" -eq 0 ]
  [ -e "${FAKE_ROOT}/etc/sudoers.d/zz-bashstock-passwordless-first__last" ]

  run security.sudo.passwordless.disable first.last
  [ "${status}" -eq 0 ]
  [ ! -e "${FAKE_ROOT}/etc/sudoers.d/zz-bashstock-passwordless-first_-last" ]
  # Another user whose name differs only by . and _ keeps the rule.
  [ -e "${FAKE_ROOT}/etc/sudoers.d/zz-bashstock-passwordless-first__last" ]

  run security.sudo.passwordless.disable first.last
  [ "${status}" -eq 0 ]

  : >"${ROOT_LOG}"
  run security.sudo.passwordless.disable 'a b'
  [ "${status}" -eq 64 ]
  [ ! -s "${ROOT_LOG}" ]
}

@test "Supabase ignores release tags of other components when it selects the newest CLI" {
  use_platform ubuntu 24.04 noble
  curl() {
    printf '%s' '[{"tag_name":"config-v0.10.0","draft":false,"prerelease":false},
      {"tag_name":"v2.119.1","draft":false,"prerelease":false},
      {"tag_name":"v2.118.0","draft":false,"prerelease":false}]'
  }
  run supabase.versions
  [ "${status}" -eq 0 ]
  [ "${output}" = $'2.118.0\n2.119.1' ]
}

@test "release queries return 74 without a traceback when the release data is not the expected JSON" {
  use_platform ubuntu 24.04 noble
  uname() { [[ "$1" == '-m' ]] && printf 'x86_64\n'; }
  curl() { printf '%s' "${BODY}"; }
  brew() { printf '%s' "${BODY}"; }
  local query=''
  # A cut-off download, a GitHub rate-limit answer, and JSON null all lack the release data.
  for BODY in '[{"tag_name":"v1.0.0"' '{"message":"API rate limit exceeded"}' 'null'; do
    use_platform ubuntu 24.04 noble
    for query in supabase.versions utm.versions flutter.versions 'node.versions official' \
      'python.pipx.versions official' 'qmk.cli.install 1.0.0'; do
      read -r -a words <<<"${query}"
      run --separate-stderr "${words[@]}"
      [ "${status}" -eq 74 ]
      [[ "${stderr}" != *Traceback* ]]
    done

    # Homebrew answers with its own JSON on macOS.
    use_platform darwin
    run --separate-stderr node.versions os
    [ "${status}" -eq 74 ]
    [[ "${stderr}" != *Traceback* ]]
  done
}

@test "VS Code on an old Ubuntu installs the newest build its C library can run" {
  use_platform ubuntu 18.04 bionic
  record_root_commands
  use_fake_root
  apt-get() { :; }
  INDEX="${BATS_TEST_TMPDIR}/Packages"
  printf '%s\n' \
    'Package: code' 'Version: 1.85.2-1705561292' 'Depends: libc6 (>= 2.14), libc6 (>= 2.17), libgtk-3-0' '' \
    'Package: code' 'Version: 1.86.0-1706698139' 'Depends: libc6 (>= 2.17), libc6 (>= 2.28)' '' \
    'Package: code-insiders' 'Version: 1.90.0-1' 'Depends: libc6 (>= 2.14)' >"${INDEX}"
  gzip -c "${INDEX}" >"${INDEX}.gz"
  CURL_FILE="${INDEX}.gz"
  use_fake_curl
  dpkg() {
    case "$1" in
      --print-architecture) printf 'amd64\n' ;;
      # The installed version is at least the requirement when it sorts last.
      --compare-versions) [[ "$(printf '%s\n%s\n' "$2" "$4" | sort -V | tail -n 1)" == "$2" ]] ;;
    esac
  }
  dpkg-query() { printf '2.27-3ubuntu1.6'; }

  run vscode.versions
  [ "${status}" -eq 0 ]
  [ "${output}" = '1.85.2-1705561292' ]

  run vscode.install
  [ "${status}" -eq 0 ]
  [ "$(tail -n 1 "${ROOT_LOG}")" = 'env DEBIAN_FRONTEND=noninteractive apt-get install -y --allow-downgrades code=1.85.2-1705561292' ]
  # The 1.85 package skips its own repository definition only when vscode.list exists.
  [ -e "${FAKE_ROOT}/etc/apt/sources.list.d/vscode.list" ]
  ! grep -Eq '^[[:space:]]*deb[[:space:]]' "${FAKE_ROOT}/etc/apt/sources.list.d/vscode.list" || false

  : >"${ROOT_LOG}"
  run --separate-stderr vscode.install 1.86.0-1706698139
  [ "${status}" -eq 69 ]
  [ ! -s "${ROOT_LOG}" ]
}

@test "pipx installs from PyPI the newest release the local Python can run" {
  export HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${HOME}"
  use_platform ubuntu 18.04 bionic
  record_root_commands
  apt-get() { :; }
  apt-cache() { :; }
  PIP_LOG="${BATS_TEST_TMPDIR}/pip.log"
  python3() {
    if [[ "$1" == '-c' && "$2" == *EXTERNALLY-MANAGED* ]]; then return 1; fi
    if [[ "$1" == '-c' ]]; then printf '3.6.9\n'; return; fi
    printf '%s\n' "$*" >>"${PIP_LOG}"
    mkdir -p "${HOME}/.local/bin"
    printf '#!/bin/sh\nprintf "%%s\\n" "%s"\n' "${5#pipx==}" >"${HOME}/.local/bin/pipx"
    chmod +x "${HOME}/.local/bin/pipx"
  }
  curl() {
    # Old releases on PyPI have a null Requires-Python, which accepts any Python.
    printf '%s' '{"releases":{
      "0.12.0":[{"requires_python":null,"yanked":false}],
      "0.17.0":[{"requires_python":">=3.6","yanked":false}],
      "1.0.0":[{"requires_python":">=3.6","yanked":false}],
      "1.1.0":[{"requires_python":">=3.7","yanked":false}],
      "1.2.0b1":[{"requires_python":">=3.6","yanked":false}],
      "1.0.1":[{"requires_python":">=3.6","yanked":true}]}}'
  }

  run --separate-stderr python.pipx.install
  [ "${status}" -eq 69 ]
  [ ! -e "${PIP_LOG}" ]

  run python.pipx.versions official
  [ "${status}" -eq 0 ]
  [ "${output}" = $'0.12.0\n0.17.0\n1.0.0' ]

  run python.pipx.install '' official
  [ "${status}" -eq 0 ]
  [ "$(<"${PIP_LOG}")" = '-m pip install --user pipx==1.0.0' ]
  grep -Fqx 'env DEBIAN_FRONTEND=noninteractive apt-get install -y python3-pip python3-venv' "${ROOT_LOG}"

  run --separate-stderr python.pipx.install 1.1.0 official
  [ "${status}" -eq 69 ]
}

@test "pipx from Ubuntu packages also installs venv for its applications" {
  export HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${HOME}"
  use_platform ubuntu 20.04 focal
  record_root_commands
  apt-get() { :; }
  apt-cache() {
    [[ "$1" == madison ]] || return 0
    printf ' %s | 0.12.3.1-2ubuntu1 | http://archive.ubuntu.com focal/universe amd64 Packages\n' "$2"
  }
  run python.pipx.install
  [ "${status}" -eq 0 ]
  grep -Fqx 'env DEBIAN_FRONTEND=noninteractive apt-get install -y python3-venv' "${ROOT_LOG}"

  # A version that the packages do not offer is refused before APT runs.
  : >"${ROOT_LOG}"
  run --separate-stderr python.pipx.install 0.0.1
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'pipx 0.0.1 cannot be installed on this system.'* ]]
  [ ! -s "${ROOT_LOG}" ]
}

@test "pipx from PyPI goes into its own environment where PEP 668 forbids pip install --user" {
  export HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${HOME}"
  use_platform ubuntu 24.04 noble
  record_root_commands
  apt-get() { :; }
  apt-cache() { :; }
  PIP_LOG="${BATS_TEST_TMPDIR}/pip.log"
  PIP_STATUS=0
  python3() {
    if [[ "$1" == '-c' && "$2" == *EXTERNALLY-MANAGED* ]]; then return 0; fi
    if [[ "$1" == '-c' ]]; then printf '3.12.3\n'; return; fi
    [[ "$1 $2" == '-m venv' && "$3" == "${HOME}/.local/lib/pipx-official/"* ]] || return 1
    mkdir -p "$3/bin"
    # The environment's Python records the pip call and installs a pipx that prints its version.
    printf '#!/bin/sh\nprintf "%%s\\n" "$*" >>"%s"\n[ %s -eq 0 ] || exit %s\nprintf "#!/bin/sh\\necho %%s\\n" "${4#pipx==}" >"%s"\nchmod +x "%s"\n' \
      "${PIP_LOG}" "${PIP_STATUS}" "${PIP_STATUS}" "$3/bin/pipx" "$3/bin/pipx" >"$3/bin/python"
    chmod +x "$3/bin/python"
  }
  curl() { printf '%s' '{"releases":{"1.7.1":[{"requires_python":">=3.8","yanked":false}]}}'; }

  run python.pipx.install '' official
  [ "${status}" -eq 0 ]
  [ "$(<"${PIP_LOG}")" = '-m pip install pipx==1.7.1' ]
  [[ "$(readlink "${HOME}/.local/bin/pipx")" == "${HOME}/.local/lib/pipx-official/1.7.1."*/bin/pipx ]]
  [ "$("${HOME}/.local/bin/pipx")" = 1.7.1 ]
  local working=''
  working="$(readlink "${HOME}/.local/bin/pipx")"

  # A failed update, such as one without PyPI, keeps the working pipx and removes the new environment.
  PIP_STATUS=1
  run python.pipx.install '' official
  [ "${status}" -ne 0 ]
  [ "$(readlink "${HOME}/.local/bin/pipx")" = "${working}" ]
  [ "$("${HOME}/.local/bin/pipx")" = 1.7.1 ]
  [ "$(find "${HOME}/.local/lib/pipx-official" -mindepth 1 -maxdepth 1 | wc -l)" -eq 1 ]

  # A successful update moves the launcher and removes the environment it replaced.
  PIP_STATUS=0
  run python.pipx.install '' official
  [ "${status}" -eq 0 ]
  [ "$(readlink "${HOME}/.local/bin/pipx")" != "${working}" ]
  [ ! -e "${working}" ]
  [ "$(find "${HOME}/.local/lib/pipx-official" -mindepth 1 -maxdepth 1 | wc -l)" -eq 1 ]
}

@test "Ubuntu Server ISOs come from published checksums and never replace a file with a bad download" {
  ISO_BODY='iso image'
  ISO_SUM="$(printf '%s' "${ISO_BODY}" | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1)"
  curl() {
    local output='' url='' argument=''
    while [[ "$#" -gt 0 ]]; do
      case "$1" in
        -o) output="$2"; shift 2 ;;
        *) argument="$1"; shift; [[ "${argument}" != https://* ]] || url="${argument}" ;;
      esac
    done
    case "${url}" in
      */meta-release-lts) printf 'Dist: noble\nVersion: 24.04.5 LTS\n\nDist: jammy\nVersion: 22.04.5 LTS\n' ;;
      https://releases.ubuntu.com/24.04/SHA256SUMS)
        printf '%s *ubuntu-24.04.5-live-server-amd64.iso\n' "${ISO_SUM}"
        printf '%s *ubuntu-24.04.5-desktop-amd64.iso\n' "${ISO_SUM}"
        ;;
      https://releases.ubuntu.com/22.04/SHA256SUMS) return 22 ;;
      https://releases.ubuntu.com/24.04/ubuntu-24.04.5-live-server-amd64.iso) printf '%s' "${ISO_BODY}" >"${output}" ;;
      *) return 22 ;;
    esac
  }
  cd "${BATS_TEST_TMPDIR}"

  run ubuntu.server-iso-versions amd64
  [ "${status}" -eq 0 ]
  [ "${output}" = '24.04.5' ]

  run ubuntu.download-server-iso '' amd64 image.iso
  [ "${status}" -eq 0 ]
  [ "$(<image.iso)" = "${ISO_BODY}" ]

  printf 'previous image' >image.iso
  ISO_BODY='corrupted image'
  run --separate-stderr ubuntu.download-server-iso 24.04.5 amd64 image.iso
  [ "${status}" -eq 65 ]
  [ "$(<image.iso)" = 'previous image' ]
  [ "$(find . -name 'image.iso.*' | wc -l)" -eq 0 ]

  run --separate-stderr ubuntu.download-server-iso 22.04.5 amd64 image.iso
  [ "${status}" -eq 69 ]
}

@test "Git Credential Manager installs the newest release that starts on this system" {
  export HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "${HOME}"
  use_platform ubuntu 20.04 focal
  uname() { printf 'x86_64\n'; }
  ldconfig() { printf '\tlibicuuc.so.66 (libc6,x86-64) => /usr/lib/x86_64-linux-gnu/libicuuc.so.66\n'; }
  git() { printf '%s\n' "$*" >>"${BATS_TEST_TMPDIR}/git.log"; }
  ARCHIVES="${BATS_TEST_TMPDIR}/archives"
  mkdir -p "${ARCHIVES}"
  # 3.0.1 stands for a build that needs a newer C library than this system has.
  for release in 2.9.1 3.0.1; do
    mkdir -p "${ARCHIVES}/${release}"
    if [[ "${release}" == 3.0.1 ]]; then
      printf '#!/bin/sh\nexit 1\n' >"${ARCHIVES}/${release}/git-credential-manager"
    else
      printf '#!/bin/sh\n[ "$1" = --version ] && printf "%s+abc\\n" || true\n' "${release}" >"${ARCHIVES}/${release}/git-credential-manager"
    fi
    chmod +x "${ARCHIVES}/${release}/git-credential-manager"
    tar -czf "${ARCHIVES}/gcm-linux-x64-${release}.tar.gz" -C "${ARCHIVES}/${release}" git-credential-manager
  done
  curl() {
    local output='' url='' argument=''
    while [[ "$#" -gt 0 ]]; do
      case "$1" in
        -o) output="$2"; shift 2 ;;
        *) argument="$1"; shift; [[ "${argument}" != https://* ]] || url="${argument}" ;;
      esac
    done
    case "${url}" in
      https://api.github.com/*) printf '%s' '[{"tag_name":"v3.0.1"},{"tag_name":"v2.9.1"},{"tag_name":"v2.9.0-rc1"}]' ;;
      */download/v*/gcm-linux-x64-*.tar.gz) cp -- "${ARCHIVES}/${url##*/}" "${output}" 2>/dev/null ;;
      *) return 22 ;;
    esac
  }

  run git.credential-manager.install
  [ "${status}" -eq 0 ]
  [ "$("${HOME}/.local/bin/git-credential-manager" --version)" = '2.9.1+abc' ]
  [ ! -e "${HOME}/.local/lib/git-credential-manager/3.0.1" ]

  run --separate-stderr git.credential-manager.install 3.0.1
  [ "${status}" -eq 69 ]
  [ ! -e "${HOME}/.local/lib/git-credential-manager/3.0.1" ]
}

@test "G'MIC uses the official package only when that source is requested" {
  use_platform ubuntu 26.04 resolute
  record_root_commands
  apt-get() { :; }
  apt-cache() { :; }
  dpkg() { [[ "$1" == '--print-architecture' ]] && printf 'amd64\n'; }
  dpkg-deb() { printf 'amd64\n'; }
  CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
  curl() {
    local output=''
    while [[ "$#" -gt 0 ]]; do
      case "$1" in
        -o) output="$2"; shift 2 ;;
        https://*) printf '%s\n' "$1" >>"${CURL_LOG}"; shift ;;
        *) shift ;;
      esac
    done
    if [[ -n "${output}" ]]; then printf 'package' >"${output}"; return; fi
    printf '<a href="get_file.php?file=linux/gmic_4.0.4_ubuntu26-04_resolute_amd64.deb">'
    printf '<a href="get_file.php?file=linux/gmic_4.0.5_ubuntu26-04_resolute_amd64.deb">'
    printf '<a href="get_file.php?file=linux/gmic_4.0.5_gimp3.0_ubuntu26-04_resolute_amd64.zip">'
    printf '<a href="get_file.php?file=linux/gmic_4.0.5_ubuntu24-04_noble_amd64.deb">'
  }

  run --separate-stderr gimp.gmic.install
  [ "${status}" -eq 69 ]
  [ ! -s "${ROOT_LOG}" ]

  run gimp.gmic.versions official
  [ "${status}" -eq 0 ]
  [ "${output}" = $'4.0.4\n4.0.5' ]

  run gimp.gmic.install '' official
  [ "${status}" -eq 0 ]
  grep -Eq '^env DEBIAN_FRONTEND=noninteractive apt-get install -y /.*/package\.deb$' "${ROOT_LOG}"
  grep -qxF 'https://gmic.eu/get_file.php?file=linux/gmic_4.0.5_ubuntu26-04_resolute_amd64.deb' "${CURL_LOG}"
}

@test "G'MIC official source refuses a CPU without a published package" {
  use_platform ubuntu 26.04 resolute
  record_root_commands
  dpkg() { [[ "$1" == '--print-architecture' ]] && printf 'arm64\n'; }
  curl() { printf '<a href="get_file.php?file=linux/gmic_4.0.5_ubuntu26-04_resolute_amd64.deb">'; }

  run gimp.gmic.versions official
  [ "${status}" -eq 0 ]
  [ -z "${output}" ]

  run --separate-stderr gimp.gmic.install '' official
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'no package for this Ubuntu release and CPU'* ]]
  [ ! -s "${ROOT_LOG}" ]
}

@test "GitHub API requests carry GITHUB_TOKEN on standard input, never in arguments" {
  use_platform ubuntu 24.04 noble
  CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
  curl() {
    printf 'args: %s\n' "$*" >>"${CURL_LOG}"
    if [[ " $* " == *' --config - '* ]]; then printf 'stdin: %s\n' "$(cat)" >>"${CURL_LOG}"; fi
    printf '%s' '[{"tag_name":"v1.2.3"}]'
  }

  GITHUB_TOKEN='secret-token' run supabase.versions
  [ "${status}" -eq 0 ]
  [ "${output}" = '1.2.3' ]
  grep -Fqx 'stdin: header = "Authorization: Bearer secret-token"' "${CURL_LOG}"
  ! grep '^args:' "${CURL_LOG}" | grep -q secret-token || false

  : >"${CURL_LOG}"
  GITHUB_TOKEN='' run supabase.versions
  [ "${status}" -eq 0 ]
  ! grep -q 'stdin:' "${CURL_LOG}"
}

@test "downloads retry network failures but not HTTP errors, and abort stalled transfers" {
  CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
  : >"${CURL_LOG}"
  sleep() { :; }
  curl() {
    printf '%s\n' "$*" >>"${CURL_LOG}"
    # The first two attempts drop the connection after part of the body.
    if [[ "$(grep -c . "${CURL_LOG}")" -le 2 ]]; then printf 'partial'; return 92; fi
    printf 'complete'
  }
  run _package.fetch https://example.invalid/index.json
  [ "${status}" -eq 0 ]
  [ "${output}" = 'complete' ]
  [ "$(grep -c . "${CURL_LOG}")" -eq 3 ]
  grep -q -- '--retry 3 --connect-timeout 30 --speed-limit 1024 --speed-time 60' "${CURL_LOG}"

  : >"${CURL_LOG}"
  curl() { printf '%s\n' "$*" >>"${CURL_LOG}"; return 22; }
  run _package.download https://example.invalid/missing "${BATS_TEST_TMPDIR}/missing"
  [ "${status}" -eq 74 ]
  [ "$(grep -c . "${CURL_LOG}")" -eq 1 ]

  : >"${CURL_LOG}"
  curl() { printf '%s\n' "$*" >>"${CURL_LOG}"; return 28; }
  run _package.download https://example.invalid/stalled "${BATS_TEST_TMPDIR}/stalled"
  [ "${status}" -eq 74 ]
  [ "$(grep -c . "${CURL_LOG}")" -eq 1 ]
  grep -q -- '--retry 3 --connect-timeout 30 --speed-limit 1024 --speed-time 60' "${CURL_LOG}"
}

@test "Ruby versions survive pipefail when rbenv lists other implementations last" {
  rbenv_stub="${BATS_TEST_TMPDIR}/bin/rbenv"
  mkdir -p "${rbenv_stub%/*}"
  printf '#!/bin/sh\nprintf "3.3.9\\n3.4.7\\ntruffleruby+graalvm-25.0.0\\n"\n' >"${rbenv_stub}"
  chmod +x "${rbenv_stub}"
  PATH="${rbenv_stub%/*}:${PATH}"
  set -o pipefail
  run ruby.version.latest
  set +o pipefail
  [ "${status}" -eq 0 ]
  [ "${output}" = '3.4.7' ]
}

@test "Chrome profile search succeeds when a profile other than the last one matches" {
  local root="${BATS_TEST_TMPDIR}/Chrome"
  mkdir -p "${root}/Default" "${root}/Profile 1"
  chrome.profile.email() { [[ "$1" == */Default ]] && printf 'user@example.invalid\n'; }
  run chrome.profile.find-by-email user@example.invalid "${root}"
  [ "${status}" -eq 0 ]
  [ "${output}" = "${root}/Default" ]
  run chrome.profile.find-by-email other@example.invalid "${root}"
  [ "${status}" -eq 1 ]
  [ -z "${output}" ]
}

@test "rbenv on macOS upgrades only formulae that Homebrew reports as outdated" {
  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  brew() {
    printf '%s\n' "$*" >>"${BREW_LOG}"
    if [[ "$1" == outdated ]]; then printf '%s' "${BREW_OUTDATED}"; fi
    # Homebrew fails when it is asked to upgrade a current formula.
    if [[ "$1" == upgrade && " ${BREW_OUTDATED} " != *" $2 "* ]]; then return 1; fi
  }
  BREW_OUTDATED=''
  run _ruby.install-rbenv
  [ "${status}" -eq 0 ]
  ! grep -q '^upgrade' "${BREW_LOG}" || false

  : >"${BREW_LOG}"
  BREW_OUTDATED='ruby-build'
  run _ruby.install-rbenv
  [ "${status}" -eq 0 ]
  [ "$(grep '^upgrade' "${BREW_LOG}")" = 'upgrade ruby-build' ]
}

@test "Corepack from npm may replace Homebrew's pnpm link only on macOS" {
  NPM_LOG="${BATS_TEST_TMPDIR}/npm.log"
  PATH="${BATS_TEST_TMPDIR}/empty:/usr/bin:/bin"
  npm() { printf '%s\n' "$*" >>"${NPM_LOG}"; }
  corepack() { :; }
  command() { if [[ "$1" == -v && "$2" == corepack ]]; then return 1; fi; builtin command "$@"; }
  shell.command.run-as-root() { "$@"; }
  run _node.enable-corepack darwin os
  [ "${status}" -eq 0 ]
  [ "$(<"${NPM_LOG}")" = 'install --global --force corepack@0.20.0' ]

  : >"${NPM_LOG}"
  run _node.enable-corepack ubuntu os
  [ "${status}" -eq 0 ]
  [ "$(<"${NPM_LOG}")" = 'install --global corepack@0.20.0' ]
}

@test "rbenv startup lines stay valid when the shell is configured again" {
  HOME="${BATS_TEST_TMPDIR}/home"
  unset RBENV_ROOT
  mkdir -p "$HOME/.rbenv/bin"
  _platform.identifier() { printf 'darwin\n'; }
  _ruby.install-rbenv() { :; }
  ruby.rbenv.install
  ruby.rbenv.install
  [ "$(grep -c 'rbenv/bin' "$HOME/.bashrc")" -eq 1 ]
  [ "$(grep -c 'rbenv init' "$HOME/.bashrc")" -eq 1 ]
  grep -Fqx "export PATH=\"$HOME/.rbenv/bin:\${PATH}\"" "$HOME/.bashrc"
  bash -n "$HOME/.bashrc"
}

@test "UTM bundle replacement keeps the old bundle until the copy succeeds" {
  local source="${BATS_TEST_TMPDIR}/mount/UTM.app" applications="${BATS_TEST_TMPDIR}/Applications"
  mkdir -p "${source}/Contents" "${applications}/UTM.app/Contents"
  printf 'new\n' >"${source}/Contents/version"
  printf 'old\n' >"${applications}/UTM.app/Contents/version"

  cp() { return 1; }
  run _utm.copy-application "${source}" "${applications}"
  [ "${status}" -eq 74 ]
  [ "$(<"${applications}/UTM.app/Contents/version")" = old ]
  [ -z "$(find "${applications}" -mindepth 1 -maxdepth 1 -name '.*')" ]

  unset -f cp
  run _utm.copy-application "${source}" "${applications}"
  [ "${status}" -eq 0 ]
  [ "$(<"${applications}/UTM.app/Contents/version")" = new ]
  [ -z "$(find "${applications}" -mindepth 1 -maxdepth 1 -name '.*')" ]
}

@test "official Node.js replaces a version directory left without a working node" {
  export HOME="${BATS_TEST_TMPDIR}/home"
  local destination="${HOME}/.local/lib/node/1.2.3"
  mkdir -p "${destination}/lib" "${BATS_TEST_TMPDIR}/archive/node/bin"
  printf '#!/bin/sh\nprintf "v1.2.3\\n"\n' >"${BATS_TEST_TMPDIR}/archive/node/bin/node"
  printf '#!/bin/sh\nprintf "10.0.0\\n"\n' >"${BATS_TEST_TMPDIR}/archive/node/bin/npm"
  chmod +x "${BATS_TEST_TMPDIR}/archive/node/bin/node" "${BATS_TEST_TMPDIR}/archive/node/bin/npm"
  tar -czf "${BATS_TEST_TMPDIR}/node.tar.gz" -C "${BATS_TEST_TMPDIR}/archive" node
  _node.official-platform() { printf 'linux-x64\n'; }
  _package.download() { cp -- "${BATS_TEST_TMPDIR}/node.tar.gz" "$2"; }

  run _node.install-official 1.2.3
  [ "${status}" -eq 0 ]
  [ -x "${destination}/bin/node" ]
  [ ! -e "${destination}/unpacked" ]
  [ ! -e "${destination}/lib" ]
  [ "$(readlink "${HOME}/.local/lib/node/current")" = "${destination}" ]
}

@test "Sourcetree installs the sourcetree cask on macOS only" {
  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  brew() { printf '%s\n' "$*" >>"${BREW_LOG}"; }
  shell.command.require() { :; }

  run git.sourcetree.install
  [ "${status}" -eq 0 ]
  [ "$(<"${BREW_LOG}")" = 'install --cask sourcetree' ]

  run git.sourcetree.install 1 2
  [ "${status}" -eq 64 ]
  use_platform ubuntu 24.04 noble
  run git.sourcetree.install
  [ "${status}" -eq 69 ]
}

@test "Thunderbird uses the Homebrew cask on macOS and the system package on Linux" {
  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  brew() { printf '%s\n' "$*" >>"${BREW_LOG}"; }
  run thunderbird.install
  [ "${status}" -eq 0 ]
  [ "$(<"${BREW_LOG}")" = 'install --cask thunderbird' ]
  run thunderbird.install current extra
  [ "${status}" -eq 64 ]

  use_platform ubuntu 24.04 noble
  record_root_commands
  apt-get() { :; }
  run thunderbird.install
  [ "${status}" -eq 0 ]
  grep -Eq 'apt-get install -y .*thunderbird$' "${ROOT_LOG}"

  : >"${ROOT_LOG}"
  use_platform fedora 44
  dnf() { :; }
  run thunderbird.install 1:140.0-1.fc44
  [ "${status}" -eq 0 ]
  grep -Fq 'thunderbird-1:140.0-1.fc44' "${ROOT_LOG}"
}

@test "Wireshark uses the Homebrew cask on macOS and lets the current user capture on Linux" {
  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  brew() { printf '%s\n' "$*" >>"${BREW_LOG}"; }
  dseditgroup() { :; }
  shell.command.run-as-root() { printf '%s\n' "$*" >>"${BREW_LOG}"; }
  run wireshark.install
  [ "${status}" -eq 0 ]
  # The cask's ChmodBPF package grants capture on macOS, so no group is changed here.
  [ "$(<"${BREW_LOG}")" = 'install --cask wireshark-app' ]
  run wireshark.install current extra
  [ "${status}" -eq 64 ]

  use_platform ubuntu 24.04 noble
  record_root_commands
  SELECTIONS="${BATS_TEST_TMPDIR}/selections"
  debconf-set-selections() { cat >"${SELECTIONS}"; }
  # Only the answer is run, so that its standard input can be checked.
  shell.command.run-as-root() {
    printf '%s\n' "$*" >>"${ROOT_LOG}"
    [[ "$1" != debconf-set-selections ]] || "$@"
  }
  apt-get() { :; }
  dpkg-reconfigure() { :; }
  user.name() { printf 'testuser\n'; }
  usermod() { :; }
  run wireshark.install
  [ "${status}" -eq 0 ]
  [ "$(<"${SELECTIONS}")" = 'wireshark-common wireshark-common/install-setuid boolean true' ]
  # The answer is set before the installation and applied again after it.
  [ "$(sed -n 1p "${ROOT_LOG}")" = debconf-set-selections ]
  [[ "$(sed -n 2p "${ROOT_LOG}")" == *'apt-get install -y wireshark tshark' ]]
  [ "$(sed -n 3p "${ROOT_LOG}")" = 'dpkg-reconfigure -f noninteractive wireshark-common' ]
  [ "$(sed -n 4p "${ROOT_LOG}")" = 'usermod -a -G wireshark testuser' ]

  : >"${ROOT_LOG}"
  use_platform fedora 44
  dnf() { :; }
  run wireshark.install 1:4.4.9-1.fc44
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'dnf install -y wireshark-1:4.4.9-1.fc44
usermod -a -G wireshark testuser' ]

  # A failed installation leaves the group alone.
  : >"${ROOT_LOG}"
  _package.install-version() { return 100; }
  run wireshark.install
  [ "${status}" -eq 100 ]
  ! grep -Fq 'usermod -a -G wireshark testuser' "${ROOT_LOG}" || false
}

@test "Samba installs the client and the file server separately" {
  use_platform darwin
  BREW_LOG="${BATS_TEST_TMPDIR}/brew.log"
  brew() { printf '%s\n' "$*" >>"${BREW_LOG}"; }
  _package.enable-service() { printf 'service %s\n' "$*" >>"${BREW_LOG}"; }
  run samba.client.install
  [ "${status}" -eq 0 ]
  [ "$(<"${BREW_LOG}")" = 'install samba' ]
  run samba.client.install 4 extra
  [ "${status}" -eq 64 ]
  # macOS shares files with its own server, so nothing is installed.
  run --separate-stderr samba.server.install
  [ "${status}" -eq 69 ]
  [[ "${stderr}" == *'macOS shares files with its own SMB server'* ]]
  run samba.server.versions
  [ "${status}" -eq 69 ]
  [ "$(<"${BREW_LOG}")" = 'install samba' ]

  use_platform ubuntu 24.04 noble
  record_root_commands
  apt-get() { :; }
  _package.enable-service() { printf 'service %s\n' "$*" >>"${ROOT_LOG}"; }
  # The client alone leaves the server package and its service out.
  run samba.client.install 2:4.19.5+dfsg-4ubuntu9
  [ "${status}" -eq 0 ]
  [[ "$(<"${ROOT_LOG}")" == *'apt-get install -y --allow-downgrades smbclient=2:4.19.5+dfsg-4ubuntu9' ]]
  : >"${ROOT_LOG}"
  run samba.server.install
  [ "${status}" -eq 0 ]
  [[ "$(sed -n 1p "${ROOT_LOG}")" == *'apt-get install -y samba' ]]
  [ "$(sed -n 2p "${ROOT_LOG}")" = 'service smbd' ]

  : >"${ROOT_LOG}"
  use_platform fedora 44
  dnf() { :; }
  run samba.client.install
  [ "${status}" -eq 0 ]
  run samba.server.install
  [ "${status}" -eq 0 ]
  [ "$(<"${ROOT_LOG}")" = 'dnf install -y samba-client
dnf install -y samba
service smb' ]

  # A failed installation starts no service.
  : >"${ROOT_LOG}"
  _package.install() { return 1; }
  run samba.server.install
  [ "${status}" -eq 1 ]
  ! grep -Fq 'service' "${ROOT_LOG}" || false
}

@test "macOS setups stop at denied sudo authentication before touching settings" {
  use_platform darwin
  HOME="${BATS_TEST_TMPDIR}/home"
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  _shell.command.run-step() { printf '%s\n' "$*" >>"${STEP_LOG}"; [[ "$1" == xcode.command-line-tools.install ]] || return 77; }
  run mac.setup
  [ "${status}" -eq 77 ]
  [ "$(<"${STEP_LOG}")" = "xcode.command-line-tools.install
security.sudo.passwordless.enable" ]
  [ ! -e "${HOME}" ]

  # An outdated macOS stops the setup before sudo and the settings change.
  : >"${STEP_LOG}"
  _shell.command.run-step() { printf '%s\n' "$*" >>"${STEP_LOG}"; return 69; }
  run mac.setup
  [ "${status}" -eq 69 ]
  [ "$(<"${STEP_LOG}")" = xcode.command-line-tools.install ]
  [ ! -e "${HOME}" ]
  : >"${STEP_LOG}"
  _shell.command.run-step() { printf '%s\n' "$*" >>"${STEP_LOG}"; return 77; }
  run mac.setup-external
  [ "${status}" -eq 77 ]
  [ "$(<"${STEP_LOG}")" = security.sudo.passwordless.enable ]
}

@test "macOS setup stops at a Homebrew download or installer failure before running dependent steps" {
  use_platform darwin
  HOME="${BATS_TEST_TMPDIR}/home"
  STEP_LOG="${BATS_TEST_TMPDIR}/steps.log"
  mkdir -p "${HOME}"
  _shell.command.run-step() {
    printf '%s\n' "$*" >>"${STEP_LOG}"
    [[ "$1" != mac.homebrew.install ]] || return 74
  }
  run mac.setup
  [ "${status}" -eq 74 ]
  [ "$(tail -n 1 "${STEP_LOG}")" = mac.homebrew.install ]
  # Only the Homebrew steps themselves are in the mac namespace before the failure.
  ! grep -Ev '^mac\.homebrew\.' "${STEP_LOG}" | grep -Eq '^(brew |git\.|mac\.)'
}

@test "passwordless sudo preserves authentication failures instead of reporting a write failure" {
  use_fake_sudoers
  shell.command.run-as-root() { return 77; }
  run security.sudo.passwordless.enable alice
  [ "${status}" -eq 77 ]
  [ ! -d "${FAKE_ROOT}/etc/sudoers.d" ]
}

@test "Homebrew installer runs without prompts after sudo is validated" {
  use_platform darwin
  HOME="${BATS_TEST_TMPDIR}/home"
  BREW_PREFIX="${BATS_TEST_TMPDIR}/homebrew"
  _mac.homebrew.prefix() { printf '%s\n' "${BREW_PREFIX}"; }
  LOG="${BATS_TEST_TMPDIR}/install.log"
  mkdir -p "${HOME}"
  # Hide the installed brew without changing the rest of PATH.
  command() {
    [[ "$*" != '-v brew' ]] || return 1
    builtin command "$@"
  }
  _package.download() {
    printf '%s\n' \
      'printf "installer NONINTERACTIVE=%s INTERACTIVE=%s\n" "${NONINTERACTIVE-}" "${INTERACTIVE-unset}" >>"${LOG}"' \
      'mkdir -p "${BREW_PREFIX}/bin" && touch "${BREW_PREFIX}/bin/brew" && chmod +x "${BREW_PREFIX}/bin/brew"' >"$2"
  }
  shell.command.run-as-root() { printf 'sudo %s\n' "$*" >>"${LOG}"; }
  export LOG BREW_PREFIX INTERACTIVE=1
  run mac.homebrew.install
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = "sudo true
installer NONINTERACTIVE=1 INTERACTIVE=unset" ]
  grep -q 'brew shellenv' "${HOME}/.zshrc"

  # A refused password stops before the installer runs.
  rm -- "${BREW_PREFIX}/bin/brew"
  : >"${LOG}"
  shell.command.run-as-root() { printf 'sudo %s\n' "$*" >>"${LOG}"; return 77; }
  run mac.homebrew.install
  [ "${status}" -eq 77 ]
  [ "$(<"${LOG}")" = 'sudo true' ]
}

@test "TLS trust failures report CA installation without retrying or running a partial Homebrew installer" {
  use_platform darwin
  HOME="${BATS_TEST_TMPDIR}/home"
  BREW_PREFIX="${BATS_TEST_TMPDIR}/homebrew"
  _mac.homebrew.prefix() { printf '%s\n' "${BREW_PREFIX}"; }
  CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
  brew() { :; }
  # Hide the installed brew without changing the rest of PATH.
  command() {
    [[ "$*" != '-v brew' ]] || return 1
    builtin command "$@"
  }
  curl() { printf '%s\n' "$*" >>"${CURL_LOG}"; return 60; }
  sleep() { touch "${BATS_TEST_TMPDIR}/slept"; }
  run mac.homebrew.install
  [ "${status}" -eq 74 ]
  [[ "${output}" == *'Install your trusted CA with security.certificate.install-ca FILE'* ]]
  [ "$(wc -l <"${CURL_LOG}" | tr -d ' ')" -eq 1 ]
  [ ! -e "${BATS_TEST_TMPDIR}/slept" ]
  [ ! -e "${HOME}" ]
}

@test "the download tools and CA bundle use the platform package manager" {
  local platform=''
  _package.install() { printf 'install %s\n' "$*"; }
  shell.command.exists() { return 1; }
  for platform in darwin ubuntu fedora; do
    use_platform "${platform}"
    run net.curl.install
    [ "${status}" -eq 0 ] && [ "${output}" = 'install curl' ]
    run net.wget.install
    [ "${status}" -eq 0 ] && [ "${output}" = 'install wget' ]
    run security.certificate.bundle.install
    [ "${status}" -eq 0 ] && [ "${output}" = 'install ca-certificates' ]
  done
  shell.command.exists() { return 0; }
  run net.curl.install
  [ "${status}" -eq 0 ] && [ -z "${output}" ]
  run net.wget.install
  [ "${status}" -eq 0 ] && [ -z "${output}" ]
  run security.certificate.bundle.install unexpected
  [ "${status}" -eq 64 ]
}

@test "Chromium uses Ubuntu's stable snap and Fedora's system package" {
  use_platform ubuntu 24.04 noble
  _package.install() { printf 'package %s\n' "$*"; }
  shell.command.exists() { [ "${SNAP_PRESENT:-0}" -eq 1 ]; }
  shell.command.run-as-root() { printf 'root %s\n' "$*"; }
  snap() { [[ "$*" == 'list chromium' && "${CHROMIUM_PRESENT:-0}" -eq 1 ]]; }

  run chromium.install
  [ "${status}" -eq 0 ]
  [ "${output}" = 'package snapd
root snap install chromium --stable' ]
  SNAP_PRESENT=1 CHROMIUM_PRESENT=1 run chromium.install
  [ "${status}" -eq 0 ] && [ -z "${output}" ]

  use_platform fedora 44
  run chromium.install
  [ "${status}" -eq 0 ] && [ "${output}" = 'package chromium' ]
  run chromium.install "$BATS_TEST_TMPDIR"
  [ "${status}" -eq 64 ]
}

@test "Chromium installs the macOS snapshot once and preserves an occupied destination" {
  use_platform darwin
  local destination="${BATS_TEST_TMPDIR}/Applications"
  mkdir -p "${destination}"
  uname() { [ "$1" = -m ] && printf 'arm64\n'; }
  _package.fetch() {
    [ "$1" = 'https://storage.googleapis.com/chromium-browser-snapshots/Mac_Arm/LAST_CHANGE' ] || return 74
    printf '1234567\n'
  }
  _package.download() {
    [ "$1" = 'https://storage.googleapis.com/chromium-browser-snapshots/Mac_Arm/1234567/chrome-mac.zip' ] || return 74
    printf 'downloaded\n' >"$2"
  }
  ditto() {
    if [ "$1" = -x ]; then
      local executable="$4/chrome-mac/Chromium.app/Contents/MacOS/Chromium"
      mkdir -p "$(dirname -- "${executable}")" || return
      touch "${executable}" && chmod +x "${executable}"
    else
      cp -R -- "$1" "$2"
    fi
  }

  run chromium.install "${destination}"
  [ "${status}" -eq 0 ]
  [ -x "${destination}/Chromium.app/Contents/MacOS/Chromium" ]
  [ -z "$(find "${destination}" -name '.bashstock-chromium.*' -print)" ]

  _package.fetch() { return 74; }
  run chromium.install "${destination}"
  [ "${status}" -eq 0 ]
  mkdir -p "${destination}/other/Chromium.app"
  run chromium.install "${destination}/other"
  [ "${status}" -eq 74 ]
  [ -d "${destination}/other/Chromium.app" ]
  run chromium.install "${destination}/missing"
  [ "${status}" -eq 66 ]
}
