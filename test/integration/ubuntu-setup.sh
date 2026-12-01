#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2016,SC2030,SC2031

set -euo pipefail

# Apply ubuntu.setup twice and the desktop setup as the sudo user tester in an
# Ubuntu container whose PID 1 is systemd, started by boot-systemd-container.sh,
# and read the results back in new login and D-Bus sessions.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require container os=ubuntu sudo systemd
integration.load-library
source /etc/os-release

# @description Apply ubuntu.setup twice and check a new login session.
check_user_setup() (
sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y xdg-user-dirs >/dev/null

# Localized XDG directories, as a Japanese desktop session creates them.
mkdir -p "$HOME/.config" "$HOME/デスクトップ" "$HOME/ダウンロード" "$HOME/Documents"
printf 'kept\n' >"$HOME/Documents/report.txt"
mkdir -p "$HOME/ドキュメント"
cat >"$HOME/.config/user-dirs.dirs" <<'DIRS'
XDG_DESKTOP_DIR="$HOME/デスクトップ"
XDG_DOWNLOAD_DIR="$HOME/ダウンロード"
XDG_DOCUMENTS_DIR="$HOME/ドキュメント"
DIRS
printf 'BASHSTOCK_SETUP_VALUE="from dotenv"\n' >"$HOME/.env"

export GIT_EMAIL=tester@example.invalid GIT_USERNAME='Setup Tester'
ubuntu.setup
ubuntu.setup

printf '== passwordless sudo\n'
sudo test -f "$(_sudo.passwordless.file "$(id -un)")"
sudo -k
sudo -n true

printf '== startup files\n'
[[ "$(grep -c 'env.dotenv.import' "$HOME/.bashrc")" -eq 1 ]]
[[ "$(grep -c '^export EDITOR=' "$HOME/.bashrc")" -eq 1 ]]
[[ "$(grep -c '^set completion-ignore-case on$' "$HOME/.inputrc")" -eq 1 ]]
# A new login session reads the startup files that ubuntu.setup wrote.
session="$(sudo su -l "$(id -un)" -c 'bash -ic '\''printf "%s|%s|%s" "$BASHSTOCK_SETUP_VALUE" "$EDITOR" "$(bind -v | grep completion-ignore-case)"'\''' 2>/dev/null)"
printf '%s\n' "$session"
[[ "$session" == 'from dotenv|code --wait|set completion-ignore-case on' ]]

printf '== user directories\n'
[[ "$(readlink "$HOME/Desktop")" == "$HOME/デスクトップ" ]]
[[ "$(readlink "$HOME/Downloads")" == "$HOME/ダウンロード" ]]
[[ "$(readlink "$HOME/Documents")" == "$HOME/ドキュメント" ]]
[[ "$(<"$HOME/ドキュメント/report.txt")" == kept ]]

printf '== group, Git, and SSH\n'
sudo su -l "$(id -un)" -c 'id -nG' | grep -qw dialout
[[ "$(git config --global user.email)" == tester@example.invalid ]]
[[ "$(git config --global user.name)" == 'Setup Tester' ]]
[[ "$(git config --global init.defaultBranch)" == main ]]
[[ "$(git config --global pull.rebase)" == true ]]
[[ "$(git config --global fetch.prune)" == true ]]
[[ "$(stat -c %a "$HOME/.ssh")" == 700 ]]
)

# @description Apply the desktop setup and read the settings back in a new D-Bus session.
check_desktop_setup() (
# GNOME settings are written through dconf on a D-Bus session bus, so a later
# session reads them back from the user's dconf database.
# Ubuntu 18.04 ships the gnome-settings-daemon schemas under an older name.
schemas=gnome-settings-daemon-common
if [[ -z "$(apt-cache policy "$schemas" 2>/dev/null | awk '/Candidate:/ && $2 != "(none)"')" ]]; then
  schemas=gnome-settings-daemon-schemas
fi
sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  dbus-x11 dconf-cli dconf-gsettings-backend gsettings-desktop-schemas "$schemas" libglib2.0-bin \
  ibus ibus-mozc keyboard-configuration udev >/dev/null

# @description Run a BashStock command in a new D-Bus session.
in_session() {
  dbus-run-session -- bash -c 'source /opt/bashstock.sh && "$@"' bashstock "$@"
}

# The installer of a Japanese desktop leaves the JP layout as the input source.
in_session gsettings set org.gnome.desktop.input-sources sources "[('xkb', 'jp')]"

export GIT_EMAIL=tester@example.invalid GIT_USERNAME='Setup Tester'
in_session ubuntu.setup-desktop

printf '== GNOME settings in a new session\n'
sources="$(in_session gsettings get org.gnome.desktop.input-sources sources)"
printf '%s\n' "$sources"
[[ "$sources" == "[('ibus', 'mozc-jp'), ('xkb', 'us')]" ]]
[[ "$(in_session gsettings get org.gnome.desktop.wm.preferences button-layout)" == "'appmenu:minimize,maximize,close'" ]]
[[ "$(in_session gsettings get org.gnome.desktop.interface enable-animations)" == false ]]

printf '== keyboard\n'
grep -x 'XKBLAYOUT="us"' /etc/default/keyboard
query="$(systemd-hwdb query 'evdev:input:b0003v1234p5678e0111')"
printf '%s\n' "$query"
grep -Fx 'KEYBOARD_KEY_7008a=henkan' <<<"$query"
grep -Fx 'KEYBOARD_KEY_7008b=muhenkan' <<<"$query"
grep -Fx 'KEYBOARD_KEY_70090=henkan' <<<"$query"
grep -Fx 'KEYBOARD_KEY_70091=muhenkan' <<<"$query"

printf '== IME shortcuts in a new session\n'
# Reapplying the shortcuts keeps a single entry for each direction.
in_session gnome.input-source.setup-ime-keys
schema='org.gnome.settings-daemon.plugins.media-keys'
base='/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings'
bindings="$(in_session gsettings get "$schema" custom-keybindings)"
[[ "$(grep -o 'bashstock-ime-off/' <<<"$bindings" | wc -l)" -eq 1 ]]
[[ "$(grep -o 'bashstock-ime-on/' <<<"$bindings" | wc -l)" -eq 1 ]]
[[ "$(in_session gsettings get "$schema.custom-keybinding:$base/bashstock-ime-off/" binding)" == "'Muhenkan'" ]]
[[ "$(in_session gsettings get "$schema.custom-keybinding:$base/bashstock-ime-on/" binding)" == "'Henkan_Mode'" ]]
[[ "$(in_session gsettings get "$schema.custom-keybinding:$base/bashstock-ime-off/" command)" == "\"ibus engine 'xkb:us::eng'\"" ]]
[[ "$(in_session gsettings get "$schema.custom-keybinding:$base/bashstock-ime-on/" command)" == "\"ibus engine 'mozc-jp'\"" ]]

printf '== Mozc\n'
grep -Fx 'active_on_launch: True' "$HOME/.config/mozc/ibus_config.textproto"
# Without its engines block, Mozc offers IBus no engine at all.
grep -Fx '  name : "mozc-jp"' "$HOME/.config/mozc/ibus_config.textproto"
)

printf '== ubuntu.setup\n'
check_user_setup
printf '== Desktop setup\n'
check_desktop_setup
