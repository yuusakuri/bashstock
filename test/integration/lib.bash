#!/usr/bin/env bash
# @file integration
# @brief Shared start-up checks of the integration tests.
# @description Every integration test changes the machine it runs on, so it
# names what it needs with integration.require before it changes anything.
# A machine that does not meet the needs is reported at once, with every
# missing need, instead of failing in the middle of the test.

# @description Succeed inside a container.
integration.is-container() {
  [[ -f /.dockerenv || -f /run/.containerenv ]]
}

# @description Succeed on a GitHub Actions runner itself, not in a container on it.
integration.is-runner() {
  [[ "${GITHUB_ACTIONS:-}" == true ]] && ! integration.is-container
}

# @description Write the operating system, version, and CPU of this machine.
integration.machine() {
  local system=''
  if [[ "$(uname -s)" == Darwin ]]; then
    system="macOS $(sw_vers -productVersion 2>/dev/null)"
  elif [[ -r /etc/os-release ]]; then
    # shellcheck source=/dev/null
    system="$(. /etc/os-release && printf '%s' "${PRETTY_NAME:-${ID:-Linux}}")"
  else
    system="$(uname -s)"
  fi
  printf '%s %s\n' "${system}" "$(uname -m)"
}

# @description Stop the test before it changes anything when this machine lacks one of its needs.
#
# container      Docker or Podman container.
# runner         GitHub Actions runner itself, which is discarded after the job.
# disposable     Either of the two above.
# os=NAME        darwin, linux, ubuntu, or fedora.
# root           The test runs as root.
# sudo           The test runs as a user who can use sudo without a password.
# systemd        systemd is PID 1.
# kvm            /dev/kvm can be read and written.
# full-disk-access  macOS gives this process Full Disk Access, which only System Settings grants.
# command=NAME   The command is on PATH.
# variable=NAME  The environment variable is set.
#
# @arg $@ string Needs from the list above.
# @stdout The test name and this machine.
# @stderr Every missing need.
# @exitcode 0 The machine has every need.
integration.require() {
  local need='' value='' missing=()
  for need in "$@"; do
    value="${need#*=}"
    case "${need}" in
      container) integration.is-container || missing+=('a container (Docker or Podman)') ;;
      runner) integration.is-runner || missing+=('a GitHub Actions runner, not a container on it') ;;
      disposable)
        integration.is-container || integration.is-runner ||
          missing+=('a disposable machine: a GitHub Actions runner or a container')
        ;;
      os=darwin) [[ "$(uname -s)" == Darwin ]] || missing+=('macOS') ;;
      os=linux) [[ "$(uname -s)" == Linux ]] || missing+=('Linux') ;;
      os=ubuntu | os=fedora)
        # shellcheck source=/dev/null
        [[ -r /etc/os-release && "$(. /etc/os-release && printf '%s' "${ID:-}")" == "${value}" ]] ||
          missing+=("$(printf '%s' "${value:0:1}" | tr '[:lower:]' '[:upper:]')${value:1}")
        ;;
      root) [[ "${EUID}" -eq 0 ]] || missing+=('root') ;;
      sudo)
        if [[ "${EUID}" -eq 0 ]] || ! sudo -n true 2>/dev/null; then
          missing+=('a user other than root who can use sudo without a password')
        fi
        ;;
      systemd) [[ -d /run/systemd/system ]] || missing+=('systemd as PID 1') ;;
      kvm) [[ -c /dev/kvm && -r /dev/kvm && -w /dev/kvm ]] || missing+=('read and write access to /dev/kvm') ;;
      full-disk-access)
        { : <"${HOME}/Library/Application Support/com.apple.TCC/TCC.db"; } 2>/dev/null ||
          missing+=('Full Disk Access for this process (mac.setup waits for it)')
        ;;
      command=?*) command -v "${value}" >/dev/null 2>&1 || missing+=("the ${value} command") ;;
      variable=?*) [[ -n "${!value:-}" ]] || missing+=("the ${value} environment variable") ;;
      *)
        printf 'integration: Unknown need: %s\n' "${need}" >&2
        exit 64
        ;;
    esac
  done
  printf 'integration: %s on %s, Bash %s\n' "${0##*/}" "$(integration.machine)" "${BASH_VERSION}"
  [[ "${#missing[@]}" -gt 0 ]] || return 0
  printf 'integration: %s does not run on this machine. It needs:\n' "${0##*/}" >&2
  printf '  - %s\n' "${missing[@]}" >&2
  printf 'See docs/testing/strategy.md for where each test runs.\n' >&2
  exit 69
}

# @description Make apt in a disposable Ubuntu container survive an unreachable Ubuntu archive.
#
# apt retries each download and gives up on a stalled connection sooner. On
# amd64, the Azure mirror of the archive, which GitHub's own Ubuntu runners
# use, is added next to archive.ubuntu.com and security.ubuntu.com, so either
# one can serve the indexes and packages. arm64 keeps ports.ubuntu.com, which
# has no Azure mirror. Running it again rewrites the same files. A system
# without apt is left unchanged.
# @noargs
integration.prepare-apt() {
  command -v apt-get >/dev/null 2>&1 || return 0
  printf '%s\n' 'Acquire::Retries "5";' 'Acquire::http::Timeout "30";' 'Acquire::https::Timeout "30";' \
    >/etc/apt/apt.conf.d/80-bashstock-integration
  [[ "$(dpkg --print-architecture)" == amd64 ]] || return 0
  local pattern='http://(archive|security)\.ubuntu\.com/ubuntu/?' mirror='http://azure.archive.ubuntu.com/ubuntu/'
  # Ubuntu 24.04 and later describe the sources in deb822 form.
  if [[ -f /etc/apt/sources.list.d/ubuntu.sources ]]; then
    sed -E "s#${pattern}#${mirror}#g" /etc/apt/sources.list.d/ubuntu.sources \
      >/etc/apt/sources.list.d/bashstock-azure.sources
  fi
  if [[ -f /etc/apt/sources.list ]] && grep -Eq "^deb .*${pattern}" /etc/apt/sources.list; then
    sed -nE "s#^(deb(-src)? .*)${pattern}#\\1${mirror}#p" /etc/apt/sources.list \
      >/etc/apt/sources.list.d/bashstock-azure.list
  fi
}

# @description Load the built library from /opt/bashstock.sh in a container or from dist/ in a checkout.
# @stderr How to build the library when it is missing.
integration.load-library() {
  local file=''
  file="$(dirname -- "${BASH_SOURCE[0]}")/../../dist/bashstock.sh"
  [[ -f "${file}" ]] || file=/opt/bashstock.sh
  if [[ ! -f "${file}" ]]; then
    printf 'integration: Build the library with scripts/build first.\n' >&2
    exit 69
  fi
  # The distribution is checked once by itself, so ShellCheck does not follow it here.
  # shellcheck source=/dev/null
  source "${file}"
}

# @description Use the official archive for Fedora 34, which has reached its end of life.
integration.use-fedora-34-archive() {
  [[ -f /etc/fedora-release && "$(rpm -E %fedora)" == 34 ]] || return 0
  local repository=''
  cat >/etc/yum.repos.d/bashstock-archive.repo <<'REPO'
[bashstock-fedora-archive]
name=Fedora 34 official archive
baseurl=https://archives.fedoraproject.org/pub/archive/fedora/linux/releases/34/Everything/$basearch/os/
enabled=1
gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-34-$basearch
[bashstock-fedora-updates-archive]
name=Fedora 34 updates official archive
baseurl=https://archives.fedoraproject.org/pub/archive/fedora/linux/updates/34/Everything/$basearch/
enabled=1
gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-34-$basearch
REPO
  for repository in /etc/yum.repos.d/*.repo; do
    [[ "${repository}" == */bashstock-archive.repo ]] ||
      sed -i 's/^enabled=1/enabled=0/' "${repository}"
  done
}
