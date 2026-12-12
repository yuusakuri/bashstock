#!/usr/bin/env bash
# @file ubuntu
# @brief Ubuntu setup and server images.
# @description Setup functions configure a fresh Ubuntu installation.

# shellcheck disable=SC2119,SC2120

# @description Write supported Ubuntu LTS versions from the Ubuntu release metadata.
#
# Releases newer than the last upgrade-supported release are included because
# Write the Ubuntu Server ISO architecture for the current machine, or validate one.
# @internal
_ubuntu.server-iso-architecture() {
  [[ "$#" -le 1 ]] || return 64
  local architecture="${1:-}"
  if [[ -z "${architecture}" ]]; then
    case "$(uname -m)" in
      x86_64 | amd64) architecture='amd64' ;;
      arm64 | aarch64) architecture='arm64' ;;
      *) return 69 ;;
    esac
  fi
  [[ "${architecture}" == amd64 || "${architecture}" == arm64 ]] || return 64
  printf '%s\n' "${architecture}"
}

# @description Write the directory URL that publishes Ubuntu Server ISOs of one LTS series.
# @internal
_ubuntu.server-iso-directory() {
  ( [[ "$#" -eq 2 && "$1" =~ ^[0-9]+\.[0-9]+$ ]] ) || return 64
  case "$2" in
    amd64) printf 'https://releases.ubuntu.com/%s/\n' "$1" ;;
    arm64) printf 'https://cdimage.ubuntu.com/releases/%s/release/\n' "$1" ;;
    *) return 64 ;;
  esac
}

# @description Write SHA-256 and file name pairs of the live server ISOs that one LTS series publishes.
# @internal
_ubuntu.server-iso-checksums() {
  [[ "$#" -eq 2 ]] || return 64
  local directory='' sums=''
  directory="$(_ubuntu.server-iso-directory "$1" "$2")" || return "$?"
  sums="$(_package.fetch "${directory}SHA256SUMS" 2>/dev/null)" || return 0
  printf '%s\n' "${sums}" |
    awk -v arch="$2" '$2 ~ ("^\\*?ubuntu-[0-9.]+-live-server-" arch "\\.iso$") { sub(/^\*/, "", $2); print $1 "\t" $2 }'
}

# @description Write the Ubuntu Server LTS versions whose live server ISO is published for an architecture.
#
# The LTS series come from the Ubuntu release metadata, and each version is
# taken from the official SHA256SUMS of its series, so every listed version
# can be downloaded.
#
# @arg $1 string Optional architecture: amd64 or arm64. Defaults to the current machine.
# @stdout Ubuntu Server versions such as 24.04.3, one per line, oldest first.
# @exitcode 0 The versions were written.
# @exitcode 64 The architecture is not amd64 or arm64.
# @exitcode 69 No image is published for the architecture.
# @exitcode 74 The release metadata could not be downloaded.
# @example
#   ubuntu.server-iso-versions arm64
ubuntu.server-iso-versions() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local architecture='' metadata='' series='' versions=''
  architecture="$(_ubuntu.server-iso-architecture "${1:-}")" || return "$?"
  metadata="$(_package.fetch https://changelogs.ubuntu.com/meta-release-lts)" || return "$?"
  while IFS= read -r series; do
    [[ -n "${series}" ]] || continue
    versions+="$(_ubuntu.server-iso-checksums "${series}" "${architecture}" |
      sed -E 's/^[^\t]*\tubuntu-([0-9.]+)-live-server-.*/\1/')"$'\n'
  done < <(printf '%s\n' "${metadata}" | sed -nE 's/^Version:[[:space:]]*([0-9]+\.[0-9]+).*/\1/p' | sort -u)
  versions="$(printf '%s' "${versions}" | _package.sort-versions)"
  [[ -n "${versions}" ]] || return 69
  printf '%s\n' "${versions}"
}

# @description Download an Ubuntu Server live ISO and check it against the official SHA256SUMS.
#
# The image is written to a temporary file next to OUTPUT_PATH and moved into
# place only after its checksum matches, so a failed download or a corrupted
# image leaves an existing file unchanged.
#
# @arg $1 string Optional version from ubuntu.server-iso-versions. Defaults to the newest one.
# @arg $2 string Optional architecture: amd64 or arm64. Defaults to the current machine.
# @arg $3 string Optional destination file. Defaults to the official file name in the current directory.
# @exitcode 0 The verified image is at the destination.
# @exitcode 64 The architecture is invalid, or the argument count is wrong.
# @exitcode 69 The version is not published for the architecture.
# @exitcode 74 The download failed, the checksum does not match, or the file could not be moved.
# @example
#   ubuntu.download-server-iso 24.04.3 amd64 "${HOME}/iso/ubuntu.iso"
ubuntu.download-server-iso() {
  [[ "$#" -le 3 ]] || { _arg.invalid; return 64; }
  local version="${1:-}" architecture='' output="${3:-}" versions='' series='' name='' directory=''
  local checksum='' temporary='' status=0
  architecture="$(_ubuntu.server-iso-architecture "${2:-}")" || return "$?"
  versions="$(ubuntu.server-iso-versions "${architecture}")" || return "$?"
  version="$(_package.select-listed-version "${versions}" "${version}" 'Ubuntu Server ISO')" || return "$?"
  series="$(printf '%s' "${version}" | cut -d . -f 1-2)"
  name="ubuntu-${version}-live-server-${architecture}.iso"
  checksum="$(_ubuntu.server-iso-checksums "${series}" "${architecture}" | awk -F '\t' -v name="${name}" '$2 == name {print $1}')"
  ( [[ "${checksum}" =~ ^[0-9a-f]{64}$ ]] ) || return 74
  directory="$(_ubuntu.server-iso-directory "${series}" "${architecture}")" || return "$?"
  [[ -n "${output}" ]] || output="./${name}"
  temporary="$(mktemp "${output}.XXXXXX")" || return 74
  _package.download "${directory}${name}" "${temporary}" || status="$?"
  if [[ "${status}" -eq 0 ]] && ! file.verify-sha256 "${temporary}" "${checksum}"; then
    _console.write-error "The downloaded ${name} does not match the official SHA256SUMS."
    status=65
  fi
  if [[ "${status}" -eq 0 ]]; then
    mv -f -- "${temporary}" "${output}" || status=74
  fi
  rm -f -- "${temporary}"
  [[ "${status}" -eq 0 ]] || return "${status}"
  printf '%s\n' "${output}"
}

# @description Apply the common Ubuntu user configuration, stopping at the first failure.
#
# sudo is first made passwordless for the current user and stays so after
# the setup. The CA bundle, curl, wget, Git, and Python 3 are installed if missing.
# The steps then register ~/.env, set the editor of Bash and Zsh to
# code --wait, ignore case in completion, link English names to localized
# user directories, add the user to dialout, configure Git, and fix ~/.ssh
# permissions. External tools can be installed separately with
# ubuntu.setup-external. Electron applications prefer native Wayland rendering
# in supported Wayland sessions.
#
# @noargs
# @stderr The step that failed.
# @exitcode 0 Every step succeeded.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not Ubuntu.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of the first step that failed.
# @example
#   HOST_NAME=Workstation-01 GIT_EMAIL=alice@example.com GIT_USERNAME='Alice Example' ubuntu.setup
ubuntu.setup() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform ubuntu || return "$?"
  linux.setup || return "$?"
}

# @description Install GnuPG, GitHub CLI, and Git Credential Manager when they are missing, then the other external tools.
#
# GitHub CLI is installed from its official Ubuntu APT repository after checking
# the repository key against GitHub's published fingerprints. Git is configured
# to use Git Credential Manager after the missing external tools are installed.
# Wireshark is installed with packet capture allowed for the current user from
# the next login, and the Samba client without the file server; see
# wireshark.install and samba.client.install. The Samba file server is
# installed only by samba.server.install. Chromium, the OpenSSH server, Go,
# Rust, Graphviz, PlantUML, the Android SDK with its tools, the Emulator, and
# the newest SDK Platform, Flutter, Codex, Claude Code, Claude Desktop, and the
# ChatGPT app follow. The Android SDK, Claude Code, Claude Desktop, and the
# ChatGPT app are skipped with a note where they are unsupported: the Android
# SDK tools run only on x86_64, Claude Desktop only on Ubuntu 22.04 or later,
# and the ChatGPT app only on Ubuntu 24.04 or Fedora 43 or later. The Android
# Emulator needs glibc 2.30, and Flutter on arm64 needs glibc 2.34, so they
# are skipped with a note on older systems. The first failing step stops the
# setup.
#
# @noargs
# @stderr The step that failed, and the tools skipped on this system and CPU.
# @exitcode 0 Every tool was installed or was already available.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not Ubuntu, or a required command is missing.
# @exitcode 77 sudo refused the credentials.
# @exitcode other A package installation or repository setup failed.
# @example
#   ubuntu.setup-external
ubuntu.setup-external() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform ubuntu || return "$?"
  _linux.setup-external
}

# @description Apply the Ubuntu user configuration and desktop settings, stopping at the first failure.
#
# After ubuntu.setup, keyboard.mozc.ibus.upgrade installs IBus Mozc or upgrades
# it when the release offers a newer version, and Mozc and US input sources,
# the US system XKB layout, a half-width Space (Shift+Space types a full-width
# one), and Hiragana start are set.
# linux.gnome.input-source.set-henkan-mozc-muhenkan-us then binds Convert to
# Mozc and Nonconvert to US with GNOME shortcuts. Keyboards that send them,
# such as the Windows/Linux layer of the HHKB, need no key mapping; LANG1 and
# LANG2 stay unmapped. The GNOME title-bar layout is also set.
# Electron applications prefer native Wayland rendering in supported Wayland
# sessions. The GNOME animations are turned off last.
#
# @noargs
# @stderr The step that failed, or the HHKB layer keys after every step succeeded.
# @exitcode 0 Every step succeeded.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not Ubuntu.
# @exitcode other The status of the first step that failed.
# @example
#   ubuntu.setup-desktop
ubuntu.setup-desktop() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform ubuntu || return "$?"
  ubuntu.setup || return "$?"
  _shell.command.run-step keyboard.mozc.ibus.upgrade || return "$?"
  _shell.command.run-step linux.gnome.input-source.set-mozc-first || return "$?"
  _shell.command.run-step linux.gnome.input-source.set-layout us || return "$?"
  _shell.command.run-step linux.keyboard.set-system-xkb-layout us || return "$?"
  _shell.command.run-step keyboard.mozc.config.set-half-width-space || return "$?"
  _shell.command.run-step keyboard.mozc.ibus.set-hiragana-as-default || return "$?"
  _shell.command.run-step linux.gnome.input-source.set-henkan-mozc-muhenkan-us || return "$?"
  _shell.command.run-step linux.gnome.window.set-button-layout || return "$?"
  _shell.command.run-step linux.gnome.animation.set || return "$?"
  _console.write-error 'HHKB with yuusakuri/qmk_firmware: press Fn + W for the Windows/Linux layer, or Fn + E for the macOS layer.'
}
