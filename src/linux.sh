#!/usr/bin/env bash
# @file linux
# @brief Common Linux setup, systemd, SELinux, APT, GNOME, GSettings, and Linux keyboard settings.
# @description The module defines the setup steps that Ubuntu and Fedora share, and wraps systemctl, journalctl, audit2allow, apt-cache, gsettings, localectl, and udev hwdb.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Install the CA bundle, curl, wget, Git, and Python 3 when missing.
#
# @internal
_linux.setup-prerequisites() {
  [[ "$#" -eq 0 ]] || return 64
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    ubuntu | fedora) ;;
    *) return 69 ;;
  esac
  if ! _security.certificate.bundle.is-available "${platform}"; then
    _shell.command.run-step security.certificate.bundle.install || return "$?"
  fi
  if ! shell.command.exists curl; then
    _shell.command.run-step net.curl.install || return "$?"
  fi
  if ! shell.command.exists wget; then
    _shell.command.run-step net.wget.install || return "$?"
  fi
  if ! shell.command.exists git; then
    _shell.command.run-step git.install || return "$?"
  fi
  if ! shell.command.exists python3; then
    _shell.command.run-step python.install || return "$?"
  fi
}

# @description Apply the common Linux user configuration, stopping at the first failure.
#
# This function supports Ubuntu and Fedora. sudo is first made passwordless
# for the current user and stays so after the setup. It then ensures the
# setup tools are installed, and configures Wayland, the user's environment,
# shell, the host name (HOST_NAME or the terminal; Enter keeps it), Git, and SSH.
#
# @noargs
# @stderr The step that failed.
# @exitcode 0 Every step succeeded.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is not Ubuntu or Fedora.
# @exitcode other The status of the first step that failed.
# @example
#   linux.setup
linux.setup() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform ubuntu fedora || return "$?"
  _shell.command.run-step security.sudo.passwordless.enable || return "$?"
  _linux.setup-prerequisites || return "$?"
  _shell.command.run-step electron.wayland.enable || return "$?"
  # ~/.env holds secrets, so only the user may read a new one.
  file.ensure "${HOME}/.env" 0600 || return "$?"
  _shell.command.run-step env.dotenv.register "${HOME}/.env" || return "$?"
  _shell.command.run-step shell.editor.set-default 'code --wait' bash,zsh || return "$?"
  _shell.command.run-step shell.completion.enable-ignore-case || return "$?"
  _shell.command.run-step user.directory.create-english-links || return "$?"
  _shell.command.run-step user.add-to-group dialout || return "$?"
  _shell.command.run-step system.set-host-name || return "$?"
  _shell.command.run-step git.config.setup || return "$?"
  _shell.command.run-step net.ssh.setup-directory
}

# @description Succeed when the C library is glibc at or above a version.
#
# @arg $1 string The lowest version, such as 2.30.
# @exitcode 0 The glibc version is the given one or later.
# @exitcode 1 The glibc version is older, or the C library is not glibc.
# @internal
_linux.glibc-at-least() {
  [[ "$#" -eq 1 ]] || return 64
  local current=''
  current="$(getconf GNU_LIBC_VERSION 2>/dev/null)" || return 1
  current="${current##* }"
  [[ -n "${current}" ]] || return 1
  [[ "$(printf '%s\n' "$1" "${current}" | sort -t. -k1,1n -k2,2n | head -n 1)" == "$1" ]]
}

# @description Install GnuPG, GitHub CLI, and Git Credential Manager when they are missing, then the other external tools.
#
# Git Credential Manager is configured as Git's credential helper after it is
# installed. Wireshark, the Samba client, Chromium, the OpenSSH server, Go,
# Rust, Graphviz, PlantUML, the Android SDK, Flutter, Codex, Claude Code,
# Claude Desktop, and the ChatGPT app follow. The Android SDK, Claude Code,
# Claude Desktop, and the ChatGPT app are skipped with a note on the systems
# and CPUs that they do not support. The Android Emulator, which needs glibc
# 2.30, and Flutter on arm64, whose Dart SDK needs glibc 2.34, are skipped
# with a note on older systems such as Ubuntu 18.04 and 20.04 and Fedora 34.
# @internal
_linux.setup-external() {
  [[ "$#" -eq 0 ]] || return 64
  local status=0
  if ! shell.command.exists gpg; then
    _shell.command.run-step security.gpg.install || return "$?"
  fi
  if ! shell.command.exists gh; then
    _shell.command.run-step gh.install || return "$?"
  fi
  if ! shell.command.exists git-credential-manager; then
    _shell.command.run-step git.credential-manager.install || return "$?"
  fi
  _shell.command.run-step git.config.use-credential-manager || return "$?"
  _shell.command.run-step wireshark.install || return "$?"
  _shell.command.run-step samba.client.install || return "$?"
  _shell.command.run-step chromium.install || return "$?"
  _shell.command.run-step net.ssh.server.install || return "$?"
  _shell.command.run-step go.install || return "$?"
  _shell.command.run-step rust.install || return "$?"
  _shell.command.run-step graphviz.install || return "$?"
  _shell.command.run-step plantuml.install || return "$?"
  if ! _android.cli-artifact >/dev/null 2>&1; then
    _console.write-error 'Skipped the Android SDK: its tools run only on x86_64 Linux.'
  elif _linux.glibc-at-least 2.30; then
    _android.setup-sdk || return "$?"
  else
    _console.write-error 'Skipped the Android Emulator: it needs glibc 2.30 or later.'
    _android.setup-sdk --without-emulator || return "$?"
  fi
  case "$(uname -m)" in
    aarch64 | arm64) _linux.glibc-at-least 2.34 || status=1 ;;
  esac
  if [[ "${status}" -eq 0 ]]; then
    _shell.command.run-step flutter.install || return "$?"
  else
    _console.write-error 'Skipped Flutter: its Dart SDK needs glibc 2.34 or later on arm64.'
  fi
  _shell.command.run-step codex.install || return "$?"
  if _claude-code.require-system >/dev/null 2>&1; then
    _shell.command.run-step claude-code.install || return "$?"
  else
    _console.write-error 'Skipped Claude Code: it needs Ubuntu 20.04 or later or Fedora on x86_64 or arm64.'
  fi
  if { _claude-desktop.require-release && _claude-desktop.require-architecture; } >/dev/null 2>&1; then
    _shell.command.run-step claude-desktop.install || return "$?"
  else
    _console.write-error 'Skipped Claude Desktop: it needs Ubuntu 22.04 or later on x86_64 or arm64.'
  fi
  if _chatgpt.architecture >/dev/null 2>&1; then
    _shell.command.run-step chatgpt.install || return "$?"
  else
    _console.write-error 'Skipped the ChatGPT app: it needs Ubuntu 24.04 or later or Fedora 43 or later on x86_64 or arm64.'
  fi
}

# @description Require a keyboard layout name accepted by XKB.
# @internal
_linux.keyboard.require-layout() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[a-z][a-z0-9_]*(\+[A-Za-z0-9_-]+)?$ ]] ) || return 64
}

# @description Set the system keyboard layout.
#
# Ubuntu replaces or appends XKBLAYOUT in /etc/default/keyboard. Other systems
# use localectl.
#
# @arg $1 string XKB layout, such as us or jp.
# @exitcode 0 The layout was set.
# @exitcode 64 The layout is malformed, or the argument count is not one.
# @exitcode 69 Neither /etc/default/keyboard nor localectl is available.
# @exitcode other The status of the file update or localectl.
# @example
#   linux.keyboard.set-system-xkb-layout us
linux.keyboard.set-system-xkb-layout() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  _linux.keyboard.require-layout "$1" || return "$?"
  if [[ -f /etc/default/keyboard ]]; then
    file.replace-text-or-append /etc/default/keyboard '^XKBLAYOUT=.*$' "XKBLAYOUT=\"$1\""
    return
  fi
  shell.command.require localectl || return "$?"
  shell.command.run-as-root localectl set-x11-keymap "$1"
}

# @description Map the USB LANG1 key to henkan and LANG2 to muhenkan.
#
# Linux treats LANG1 and LANG2 as the Korean Hangeul and Hanja keys. Apple
# Japanese keyboards send them from the Kana and Eisu keys, and the macOS
# layer of the HHKB alt_convert_non_convert keymap in
# https://github.com/yuusakuri/qmk_firmware sends them on Alt taps. Convert
# (International4) and Nonconvert (International5) need no mapping, because
# the kernel already reads them as henkan and muhenkan.
# The hwdb entry applies to every USB keyboard, or only to VENDOR_ID and
# PRODUCT_ID, and replaces what an earlier run wrote. udev reloads the hwdb
# before the keyboards are triggered, so connected keyboards change at once.
# Use linux.gnome.input-source.set-henkan-mozc-muhenkan-us or
# keyboard.mozc.config.ime.set-henkan-on-muhenkan-off to make the keys switch
# the IME.
#
# @arg $1 string Optional vendor ID as four hexadecimal digits. Requires PRODUCT_ID.
# @arg $2 string Optional product ID as four hexadecimal digits. Requires VENDOR_ID.
# @exitcode 0 The hwdb entry was written and applied.
# @exitcode 64 An ID is malformed, or only one ID was given.
# @exitcode 69 The system is not Linux, or systemd-hwdb or udevadm is unavailable.
# @exitcode other The status of the file write, systemd-hwdb, or udevadm.
# @example
#   linux.keyboard.map-lang-to-henkan-muhenkan
#   linux.keyboard.map-lang-to-henkan-muhenkan 4848 0001
linux.keyboard.map-lang-to-henkan-muhenkan() {
  [[ "$#" -eq 0 || "$#" -eq 2 ]] || { _arg.invalid; return 64; }
  local match='evdev:input:b0003v*p*' content=''
  if [[ "$#" -eq 2 ]]; then
    ( [[ "$1" =~ ^[0-9A-Fa-f]{4}$ && "$2" =~ ^[0-9A-Fa-f]{4}$ ]] ) || { _arg.invalid; return 64; }
    match="evdev:input:b0003v$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')p$(printf '%s' "$2" | tr '[:lower:]' '[:upper:]')*"
  fi
  [[ "$(system.operating-system)" == 'linux' ]] || return 69
  shell.command.require systemd-hwdb || return "$?"
  shell.command.require udevadm || return "$?"
  content='# Managed by BashStock linux.keyboard.map-lang-to-henkan-muhenkan.'$'\n'"${match}"$'\n'
  content+=' KEYBOARD_KEY_70090=henkan'$'\n'' KEYBOARD_KEY_70091=muhenkan'$'\n'
  file.write-text /etc/udev/hwdb.d/90-bashstock-ime-keys.hwdb "${content}" || return "$?"
  shell.command.run-as-root systemd-hwdb update || return "$?"
  # udev keeps the previous hwdb for a few seconds after an update.
  shell.command.run-as-root udevadm control --reload || return "$?"
  shell.command.run-as-root udevadm trigger --subsystem-match=input --action=change
}

# @description Write the path of the file that defines a systemd unit.
#
# @arg $1 string Unit name, such as ssh.service.
# @stdout The path of the unit file; empty for a unit without a file.
# @exitcode 0 The path was written.
# @exitcode 64 The argument is not one valid unit name.
# @exitcode 69 The system is not Linux or systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.file ssh.service
linux.systemd.file() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  _linux.systemd.require-unit "$1" || return "$?"
  systemctl show --property=FragmentPath --value -- "$1"
}

# @description Require Linux with systemctl and a valid unit name.
# @internal
_linux.systemd.require-unit() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[A-Za-z0-9@._:\\-]+$ ]] ) || return 64
  [[ "$(system.operating-system)" == linux ]] || return 69
  shell.command.require systemctl
}

# @description Write the After, Requires, and Wants dependencies of a systemd unit as KEY=VALUE lines.
#
# @arg $1 string Unit name.
# @stdout After=, Requires=, and Wants= lines.
# @exitcode 0 The dependencies were written.
# @exitcode 64 The argument is not one valid unit name.
# @exitcode 69 The system is not Linux or systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.dependencies docker.service
linux.systemd.dependencies() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  _linux.systemd.require-unit "$1" || return "$?"
  systemctl show --property=After --property=Requires --property=Wants -- "$1"
}

# @description Restart a systemd unit through administrator execution.
#
# @arg $1 string Unit name.
# @exitcode 0 The unit was restarted.
# @exitcode 64 The argument is not one valid unit name.
# @exitcode 69 The system is not Linux or systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.restart nginx.service
linux.systemd.restart() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  _linux.systemd.require-unit "$1" || return "$?"
  shell.command.run-as-root systemctl restart -- "$1"
}

# @description Start a systemd unit through administrator execution.
#
# @arg $1 string Unit name.
# @exitcode 0 The unit was started.
# @exitcode 64 The argument is not one valid unit name.
# @exitcode 69 The system is not Linux or systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.start docker.service
linux.systemd.start() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  _linux.systemd.require-unit "$1" || return "$?"
  shell.command.run-as-root systemctl start -- "$1"
}

# @description Stop a systemd unit through administrator execution.
#
# @arg $1 string Unit name.
# @exitcode 0 The unit was stopped.
# @exitcode 64 The argument is not one valid unit name.
# @exitcode 69 The system is not Linux or systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.stop docker.service
linux.systemd.stop() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  _linux.systemd.require-unit "$1" || return "$?"
  shell.command.run-as-root systemctl stop -- "$1"
}

# @description Enable a systemd unit at boot through administrator execution.
#
# @arg $1 string Unit name.
# @exitcode 0 The unit was enabled.
# @exitcode 64 The argument is not one valid unit name.
# @exitcode 69 The system is not Linux or systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.enable ssh.service
linux.systemd.enable() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  _linux.systemd.require-unit "$1" || return "$?"
  shell.command.run-as-root systemctl enable -- "$1"
}

# @description Disable a systemd unit at boot through administrator execution.
#
# @arg $1 string Unit name.
# @exitcode 0 The unit was disabled.
# @exitcode 64 The argument is not one valid unit name.
# @exitcode 69 The system is not Linux or systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.disable cups.service
linux.systemd.disable() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  _linux.systemd.require-unit "$1" || return "$?"
  shell.command.run-as-root systemctl disable -- "$1"
}

# @description Write the current state of a systemd unit and return the status of systemctl status.
#
# @arg $1 string Unit name.
# @stdout The output of systemctl status.
# @exitcode 0 The unit is active.
# @exitcode 64 The argument is not one valid unit name.
# @exitcode 69 The system is not Linux or systemctl is unavailable.
# @exitcode other The status of systemctl status, such as 3 for an inactive unit.
# @example
#   linux.systemd.status ssh.service
linux.systemd.status() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  _linux.systemd.require-unit "$1" || return "$?"
  systemctl status --no-pager -- "$1"
}

# @description Write every loaded systemd service, including stopped ones.
#
# @noargs
# @stdout The output of systemctl list-units --type=service.
# @exitcode 0 The services were written.
# @exitcode 64 An argument was given.
# @exitcode 69 systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.service.list
linux.systemd.service.list() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command systemctl list-units --type=service; }

# @description Write the running systemd services.
#
# @noargs
# @stdout The running services.
# @exitcode 0 The services were written.
# @exitcode 64 An argument was given.
# @exitcode 69 systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.service.list-running
linux.systemd.service.list-running() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command systemctl list-units --type=service --state=running; }

# @description Write the failed systemd services.
#
# @noargs
# @stdout The failed services.
# @exitcode 0 The services were written.
# @exitcode 64 An argument was given.
# @exitcode 69 systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.service.list-failed
linux.systemd.service.list-failed() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command systemctl list-units --type=service --state=failed; }

# @description Write every systemd service unit file and its enablement state.
#
# @noargs
# @stdout The service unit files and their states.
# @exitcode 0 The files were written.
# @exitcode 64 An argument was given.
# @exitcode 69 systemctl is unavailable.
# @exitcode other The status of systemctl.
# @example
#   linux.systemd.service.list-files | grep enabled
linux.systemd.service.list-files() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command systemctl list-unit-files --type=service; }

# @description Generate SELinux allow rules from the AVC denials of an audit log.
#
# @arg $1 string Audit log, such as /var/log/audit/audit.log.
# @arg $2 string Optional rule file. Defaults to selinux.txt next to the audit log.
# @stderr A message when the log has no AVC denial.
# @exitcode 0 The rules were written.
# @exitcode 1 The log has no AVC denial.
# @exitcode 64 The arguments are invalid or the log does not exist.
# @exitcode 69 audit2allow is unavailable.
# @exitcode other The status of audit2allow.
# @example
#   linux.selinux.generate-rule /var/log/audit/audit.log ./allow.te
linux.selinux.generate-rule() {
  [[ "$#" -ge 1 && "$#" -le 2 && -f "$1" ]] || { _arg.invalid; return 64; }
  local output="${2:-$(path.directory-name "$1")/selinux.txt}" denials=''
  shell.command.require audit2allow || return "$?"
  denials="$(grep -F 'avc:' -- "$1")" || {
    _console.write-error "No AVC denial in $1."
    return 1
  }
  printf '%s\n' "${denials}" | audit2allow >"${output}"
}

# @description Write APT packages whose names start with PREFIX followed by a digit, with candidate versions.
#
# Each line contains a package name and its candidate version separated by a tab.
#
# @arg $1 string Package name prefix, such as openjdk- or libstdc++-.
# @stdout Lines of package name and candidate version separated by a tab, ordered by version.
# @exitcode 0 The candidates were written; none is not an error.
# @exitcode 64 The prefix is not a valid package name start.
# @exitcode 69 The system is not Ubuntu, or apt-cache or Python 3 is missing.
# @exitcode 74 apt-cache policy failed.
# @example
#   linux.apt.package.candidates gcc-
#   # gcc-12	12.3.0-1ubuntu1~22.04
linux.apt.package.candidates() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[a-z0-9][a-z0-9.+-]*$ ]] ) || { _arg.invalid; return 64; }
  _package.require-platform ubuntu || return "$?"
  shell.command.require apt-cache || return "$?"
  local prefix="$1" name='' policy=''
  local names=()
  while IFS= read -r name; do
    [[ "${name}" == "${prefix}"[0-9]* ]] && names+=("${name}")
  done < <(apt-cache pkgnames "${prefix}" 2>/dev/null)
  [[ "${#names[@]}" -gt 0 ]] || return 0
  policy="$(apt-cache policy "${names[@]}" 2>/dev/null)" || return 74
  printf '%s\n' "${policy}" | python.run -c '
import re
import sys
prefix = sys.argv[1]
name = None
for line in sys.stdin:
    match = re.match(r"^(\S+):$", line)
    if match:
        name = match.group(1)
        continue
    match = re.match(r"^\s+Candidate:\s+(\S+)", line)
    if name and match and match.group(1) != "(none)":
        print(name[len(prefix):] + "\t" + name + "\t" + match.group(1))
        name = None
' "${prefix}" | _package.sort-by-first-field
}

# @description Write the APT package name with the newest version suffix after PREFIX.
#
# @arg $1 string Package name prefix followed by a version number in the package names.
# @stdout The package name with the newest version, such as gcc-14.
# @exitcode 0 The name was written.
# @exitcode 1 No package name starts with the prefix and a digit.
# @exitcode 64 The prefix is invalid.
# @exitcode 69 The system is not Ubuntu, or apt-cache or Python 3 is missing.
# @exitcode 74 apt-cache policy failed.
# @example
#   _package.install "$(linux.apt.package.latest gcc-)"
linux.apt.package.latest() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  local candidates='' line=''
  candidates="$(linux.apt.package.candidates "$1")" || return "$?"
  [[ -n "${candidates}" ]] || return 1
  line="${candidates##*$'\n'}"
  printf '%s\n' "${line%%$'\t'*}"
}

# @description Download a Debian package and install it with its dependencies through APT.
#
# @arg $1 string HTTPS URL of the Debian package.
# @arg $2 string Optional accepted architecture. Defaults to the system architecture; packages for all architectures are also accepted.
# @exitcode 0 The package and its dependencies are installed.
# @exitcode 64 The URL is not HTTPS, or the argument count is wrong.
# @exitcode 65 The package is for another architecture or is not a valid Debian package.
# @exitcode 69 The system is not Ubuntu, or curl, dpkg, or apt-get is missing.
# @exitcode 74 The download failed.
# @exitcode other The status of apt-get.
# @example
#   linux.apt.deb.install-from-url https://example.com/tool_1.2.3_amd64.deb
linux.apt.deb.install-from-url() {
  [[ "$#" -ge 1 && "$#" -le 2 && "$1" == https://* ]] || { _arg.invalid; return 64; }
  _package.require-platform ubuntu || return "$?"
  local required_command=''
  for required_command in curl dpkg dpkg-deb apt-get chmod; do
    shell.command.require "${required_command}" || return "$?"
  done
  local url="$1" expected="${2:-}" directory='' file='' architecture='' status=0
  if [[ -z "${expected}" ]]; then
    expected="$(_package.deb-architecture)" || return "$?"
  fi
  directory="$(_package.temporary-directory)" || return "$?"
  file="${directory}/package.deb"
  _package.download "${url}" "${file}" || status="$?"
  if [[ "${status}" -eq 0 ]]; then
    architecture="$(dpkg-deb --field "${file}" Architecture 2>/dev/null)" || status=65
  fi
  if [[ "${status}" -eq 0 && "${architecture}" != "${expected}" && "${architecture}" != 'all' ]]; then
    _console.write-error "Package architecture ${architecture} does not match ${expected}."
    status=65
  fi
  if [[ "${status}" -eq 0 ]]; then
    chmod 0755 "${directory}" && chmod 0644 "${file}" || status=74
  fi
  if [[ "${status}" -eq 0 ]]; then
    _package.refresh || status="$?"
  fi
  if [[ "${status}" -eq 0 ]]; then
    shell.command.run-as-root env DEBIAN_FRONTEND=noninteractive apt-get install -y "${file}" || status="$?"
  fi
  rm -rf -- "${directory}"
  return "${status}"
}

# @description Register a GNOME custom keyboard shortcut after removing conflicting shortcuts.
#
# Conflicts are shortcuts with the same name, or with the same command and binding.
#
# @arg $1 string Identifier used in the shortcut path, such as custom100.
# @arg $2 string Descriptive shortcut name.
# @arg $3 string Command that GNOME runs.
# @arg $4 string Key combination, such as <Alt>a.
# @exitcode 0 The shortcut was registered.
# @exitcode 64 The identifier is malformed or another argument is empty.
# @exitcode 74 A value could not be quoted for gsettings.
# @exitcode other The status of gsettings.
# @example
#   linux.gnome.keybinding.set-custom custom100 Terminal gnome-terminal '<Super>Return'
linux.gnome.keybinding.set-custom() {
  ( [[ "$#" -eq 4 && "$1" =~ ^[A-Za-z0-9_-]+$ && -n "$2" && -n "$3" && -n "$4" ]] ) || { _arg.invalid; return 64; }
  local schema='org.gnome.settings-daemon.plugins.media-keys'
  local item_schema="${schema}.custom-keybinding"
  local base='/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/'
  local binding_paths='' path='' name='' command='' binding='' target=''
  binding_paths="$(_linux.gsettings.string-array-values "${schema}" custom-keybindings)" || return "$?"
  target="${base}$1/"
  while IFS= read -r path; do
    [[ -n "${path}" ]] || continue
    name="$(_linux.gsettings.string-value "${item_schema}:${path}" name)" || return "$?"
    command="$(_linux.gsettings.string-value "${item_schema}:${path}" command)" || return "$?"
    binding="$(_linux.gsettings.string-value "${item_schema}:${path}" binding)" || return "$?"
    if [[ "${name}" == "$2" || ("${command}" == "$3" && "${binding}" == "$4") ]]; then
      linux.gsettings.string-array.remove "${schema}" custom-keybindings "${path}" || return "$?"
    fi
  done <<<"${binding_paths}"
  local key='' value='' quoted=''
  for key in name command binding; do
    case "${key}" in
      name) value="$2" ;;
      command) value="$3" ;;
      binding) value="$4" ;;
    esac
    quoted="$(_linux.gsettings.quote "${value}")" || return "$?"
    gsettings set "${item_schema}:${target}" "${key}" "${quoted}" || return 74
  done
  linux.gsettings.string-array.add "${schema}" custom-keybindings "${target}"
}

# @description Set GNOME input sources to Mozc followed by one XKB layout.
#
# @arg $1 string XKB layout, such as us or jp.
# @exitcode 0 The input sources were set.
# @exitcode 64 The layout is malformed, or the argument count is not one.
# @exitcode 69 gsettings is unavailable.
# @exitcode other The status of gsettings.
# @example
#   linux.gnome.input-source.set-layout us
linux.gnome.input-source.set-layout() {
  [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }
  _linux.keyboard.require-layout "$1" || return "$?"
  shell.command.require gsettings || return "$?"
  gsettings set org.gnome.desktop.input-sources sources "[('ibus', 'mozc-jp'), ('xkb', '$1')]"
}

# @description List the named arguments for linux.gnome.input-source.set-shortcuts.
# @internal
_linux.gnome.input-source.set-shortcuts-args() {
  case "${1-}" in
    '')
      printf '%s\n' --next --previous --us --mozc
      ;;
  esac
}

# @description Set GNOME input-source switching shortcuts and direct US and Mozc shortcuts.
#
# The direct shortcuts are custom keyboard shortcuts that activate the US layout
# or Mozc regardless of the current source.
#
# @option --next <BINDING> Next input source. Defaults to <Alt>grave.
# @option --previous <BINDING> Previous input source. Defaults to <Shift><Alt>grave.
# @option --us <BINDING> Switch to the US layout. Defaults to <Alt>semicolon.
# @option --mozc <BINDING> Switch to Mozc. Defaults to <Alt>a.
# @exitcode 0 The shortcuts were set.
# @exitcode 64 An option is unknown or has no value.
# @exitcode 74 A binding could not be quoted for gsettings.
# @exitcode other The status of gsettings.
# @example
#   linux.gnome.input-source.set-shortcuts --us '<Alt>u' --mozc '<Alt>j'
linux.gnome.input-source.set-shortcuts() {
  local next='<Alt>grave'
  local previous='<Shift><Alt>grave'
  local us='<Alt>semicolon'
  local mozc='<Alt>a'
  local quoted=''
  while [[ "$#" -gt 0 ]]; do
    case "$1" in
      --next | --previous | --us | --mozc)
        arg.require-next "$#" "$1" || return "$?"
        case "$1" in
          --next) next="$2" ;;
          --previous) previous="$2" ;;
          --us) us="$2" ;;
          --mozc) mozc="$2" ;;
        esac
        shift 2
        ;;
      *)
        arg.unknown "$1" || return "$?"
        ;;
    esac
  done
  arg.require --next "${next}" || return "$?"
  arg.require --previous "${previous}" || return "$?"
  arg.require --us "${us}" || return "$?"
  arg.require --mozc "${mozc}" || return "$?"
  shell.command.require gsettings || return "$?"
  quoted="$(_linux.gsettings.quote "${next}")" || return "$?"
  gsettings set org.gnome.desktop.wm.keybindings switch-input-source "[${quoted}]" || return 74
  quoted="$(_linux.gsettings.quote "${previous}")" || return "$?"
  gsettings set org.gnome.desktop.wm.keybindings switch-input-source-backward "[${quoted}]" || return 74
  linux.gnome.keybinding.set-custom custom100 'Disable IME (US Layout)' "ibus engine 'xkb:us::eng'" "${us}" || return "$?"
  linux.gnome.keybinding.set-custom custom101 'Enable IME (Mozc)' "ibus engine 'mozc-jp'" "${mozc}"
}

# @description Bind Nonconvert to the US input source and Convert to Mozc.
#
# linux.keyboard.map-lang-to-henkan-muhenkan maps USB Convert/LANG1 to Henkan_Mode and
# Nonconvert/LANG2 to Muhenkan. These shortcuts select the same source on
# every press. The HHKB US ANSI (hhkb/ansi) alt_convert_non_convert keymap
# in https://github.com/yuusakuri/qmk_firmware sends these events on Alt
# taps: English on the left and Japanese on the right.
# Held Alt keys keep their normal shortcuts. Mozc should use
# keyboard.mozc.ibus.set-hiragana-as-default to start in Hiragana mode.
#
# @noargs
# @exitcode 0 The IME shortcuts were registered.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not Linux, or gsettings or ibus is unavailable.
# @exitcode other The status of the shortcut registration.
# @example
#   linux.keyboard.map-lang-to-henkan-muhenkan 4848 0001
#   linux.gnome.input-source.set-henkan-mozc-muhenkan-us
linux.gnome.input-source.set-henkan-mozc-muhenkan-us() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  [[ "$(system.operating-system)" == 'linux' ]] || return 69
  shell.command.require gsettings || return "$?"
  shell.command.require ibus || return "$?"
  linux.gnome.keybinding.set-custom bashstock-ime-off 'Disable IME (Nonconvert)' "ibus engine 'xkb:us::eng'" Muhenkan || return "$?"
  linux.gnome.keybinding.set-custom bashstock-ime-on 'Enable IME (Convert)' "ibus engine 'mozc-jp'" Henkan_Mode
}

# @description Write the first XKB layout from GNOME input sources.
# @internal
_linux.gnome.input-source.first-layout() {
  [[ "$#" -eq 0 ]] || return 64
  shell.command.require gsettings || return "$?"
  local sources='' pattern="\('xkb', '([^']+)'\)"
  sources="$(gsettings get org.gnome.desktop.input-sources sources)" || return 74
  # The capture is read in a subshell so that the caller's BASH_REMATCH is kept.
  ( [[ "${sources}" =~ ${pattern} ]] && printf '%s\n' "${BASH_REMATCH[1]}" )
}

# @description Put Mozc first in GNOME input sources while keeping the current XKB layout.
#
# @noargs
# @exitcode 0 The input sources were set.
# @exitcode 1 The current input sources have no XKB layout; nothing was changed.
# @exitcode 64 An argument was given.
# @exitcode 69 gsettings is unavailable.
# @exitcode 74 gsettings could not read the current input sources.
# @exitcode other The status of gsettings.
# @example
#   linux.gnome.input-source.set-mozc-first
linux.gnome.input-source.set-mozc-first() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local layout=''
  layout="$(_linux.gnome.input-source.first-layout)" || return "$?"
  linux.gnome.input-source.set-layout "${layout}"
}

# @description Set the GNOME window title-bar button layout.
#
# @arg $1 string Optional button layout. Defaults to appmenu:minimize,maximize,close.
# @exitcode 0 The layout was set.
# @exitcode 64 The layout has characters other than lowercase letters, commas, and colons.
# @exitcode 69 gsettings is unavailable.
# @exitcode other The status of gsettings.
# @example
#   linux.gnome.window.set-button-layout close,minimize,maximize:
linux.gnome.window.set-button-layout() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local layout="${1:-appmenu:minimize,maximize,close}"
  ( [[ "${layout}" =~ ^[a-z,:]*$ ]] ) || { _arg.invalid; return 64; }
  shell.command.require gsettings || return "$?"
  gsettings set org.gnome.desktop.wm.preferences button-layout "${layout}"
}

# @description Turn the GNOME animations on or off.
#
# The setting covers GNOME Shell, its dock, and GTK apps at once. GNOME has no
# reduced level between the two. enabled returns to the GNOME default.
#
# @arg $1 string Optional enabled or disabled. Defaults to disabled.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not enabled or disabled.
# @exitcode 69 gsettings is unavailable.
# @exitcode other The status of gsettings.
# @example
#   linux.gnome.animation.set
#   linux.gnome.animation.set enabled
linux.gnome.animation.set() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local state="${1:-disabled}"
  [[ "${state}" == enabled || "${state}" == disabled ]] || { _arg.invalid; return 64; }
  shell.command.require gsettings || return "$?"
  if [[ "${state}" == enabled ]]; then
    gsettings reset org.gnome.desktop.interface enable-animations
  else
    gsettings set org.gnome.desktop.interface enable-animations false
  fi
}

# @description Write the elements of a GVariant string array, one per line.
#
# The value is parsed as GVariant text, so quoted commas and escapes are kept.
# @internal
_linux.gsettings.parse-string-array() {
  [[ "$#" -eq 1 ]] || return 64
  python.run -c '
import sys

text = sys.argv[1].strip()
if text.startswith("@as"):
    text = text[3:].lstrip()
if not (text.startswith("[") and text.endswith("]")):
    sys.exit(65)
text = text[1:-1]
values = []
index = 0
while True:
    while index < len(text) and text[index].isspace():
        index += 1
    if index == len(text):
        break
    quote = text[index]
    if quote not in (chr(34), chr(39)):
        sys.exit(65)
    index += 1
    value = []
    while index < len(text):
        char = text[index]
        if char == chr(92):
            index += 1
            if index >= len(text):
                sys.exit(65)
            value.append(text[index])
            index += 1
        elif char == quote:
            index += 1
            break
        else:
            if char == chr(10):
                sys.exit(65)
            value.append(char)
            index += 1
    else:
        sys.exit(65)
    values.append("".join(value))
    while index < len(text) and text[index].isspace():
        index += 1
    if index == len(text):
        break
    if text[index] != ",":
        sys.exit(65)
    index += 1
for value in values:
    print(value)
' "$1"
}

# @description Write one value as a single-quoted GVariant string literal.
# @internal
_linux.gsettings.quote() {
  [[ "$#" -eq 1 && "$1" != *$'\n'* ]] || return 64
  python.run -c 'import sys; q=chr(39); b=chr(92); print(q+sys.argv[1].replace(b,b+b).replace(q,b+q)+q)' "$1"
}

# @description Write lines from standard input as a GVariant string array.
# @internal
_linux.gsettings.format-string-array() {
  [[ "$#" -eq 0 ]] || return 64
  local line='' quoted='' result='' separator=''
  while IFS= read -r line; do
    quoted="$(_linux.gsettings.quote "${line}")" || return "$?"
    result+="${separator}${quoted}"
    separator=', '
  done
  printf '[%s]\n' "${result}"
}

# @description Require a GSettings key to hold a string array.
# @internal
_linux.gsettings.require-string-array() {
  [[ "$#" -eq 2 && -n "$1" && -n "$2" ]] || return 64
  shell.command.require gsettings || return "$?"
  local range=''
  range="$(gsettings range "$1" "$2" 2>/dev/null)" || return 66
  [[ "${range}" == 'type as' ]] || return 65
}

# @description Write the elements of a GSettings string array, one per line.
# @internal
_linux.gsettings.string-array-values() {
  [[ "$#" -eq 2 ]] || return 64
  _linux.gsettings.require-string-array "$1" "$2" || return "$?"
  local value=''
  value="$(gsettings get "$1" "$2")" || return 74
  _linux.gsettings.parse-string-array "${value}"
}

# @description Add a literal value to a GSettings string array when it is absent.
#
# @arg $1 string GSettings schema, such as org.gnome.shell.
# @arg $2 string Key that holds a string array.
# @arg $3 string Value to add; it must not be empty or contain a newline.
# @exitcode 0 The value is in the array.
# @exitcode 64 The value is empty or contains a newline, or the argument count is not three.
# @exitcode other The status of gsettings.
# @example
#   linux.gsettings.string-array.add org.gnome.shell favorite-apps code.desktop
linux.gsettings.string-array.add() {
  [[ "$#" -eq 3 && -n "$3" && "$3" != *$'\n'* ]] || { _arg.invalid; return 64; }
  local array_values='' array=''
  array_values="$(_linux.gsettings.string-array-values "$1" "$2")" || return "$?"
  if [[ -n "${array_values}" ]] && printf '%s\n' "${array_values}" | grep -Fqx -- "$3"; then
    return 0
  fi
  array="$( (
    [[ -z "${array_values}" ]] || printf '%s\n' "${array_values}"
    printf '%s\n' "$3"
  ) | _linux.gsettings.format-string-array)" || return "$?"
  gsettings set "$1" "$2" "${array}"
}

# @description Remove every element equal to a literal value from a GSettings string array.
#
# @arg $1 string GSettings schema.
# @arg $2 string Key that holds a string array.
# @arg $3 string Value to remove.
# @exitcode 0 The value is no longer in the array.
# @exitcode 64 The value is empty or contains a newline, or the argument count is not three.
# @exitcode other The status of gsettings.
# @example
#   linux.gsettings.string-array.remove org.gnome.shell favorite-apps firefox.desktop
linux.gsettings.string-array.remove() {
  [[ "$#" -eq 3 && -n "$3" && "$3" != *$'\n'* ]] || { _arg.invalid; return 64; }
  local array_values='' value='' array=''
  array_values="$(_linux.gsettings.string-array-values "$1" "$2")" || return "$?"
  array="$(while IFS= read -r value; do
    [[ -z "${array_values}" || "${value}" == "$3" ]] || printf '%s\n' "${value}"
  done <<<"${array_values}" | _linux.gsettings.format-string-array)" || return "$?"
  gsettings set "$1" "$2" "${array}"
}

# @description Write the GSettings string value of one key without GVariant quotes.
# @internal
_linux.gsettings.string-value() {
  [[ "$#" -eq 2 ]] || return 64
  shell.command.require gsettings || return "$?"
  local value=''
  value="$(gsettings get "$1" "$2")" || return 74
  _linux.gsettings.parse-string-array "[${value}]"
}
