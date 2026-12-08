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
# ubuntu.setup-desktop leaves the shortcuts out, and applying them twice keeps
# a single entry for each direction.
in_session gnome.input-source.setup-ime-keys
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
# Mozc before 2.26, in Ubuntu 18.04 and 20.04, keeps its settings in ~/.mozc.
mozc_directory="$(_mozc.profile-directory)"
printf '%s\n' "${mozc_directory/#$HOME/\~}"
if dpkg --compare-versions "$(dpkg-query -W -f='${Version}' mozc-server)" lt 2.26; then
  [[ "$mozc_directory" == "$HOME/.mozc" ]]
else
  [[ "$mozc_directory" == "$HOME/.config/mozc" ]]
fi
grep -Fx 'active_on_launch: True' "$mozc_directory/ibus_config.textproto"
# Without its engines block, Mozc offers IBus no engine at all.
grep -Fx '  name : "mozc-jp"' "$mozc_directory/ibus_config.textproto"

printf '== Mozc IME keys\n'
# mozc_emacs_helper sends keys to the Mozc server without a desktop session.
# It needs the server version that mozc.ibus.upgrade installed, which can come
# from the release's backports.
sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  "emacs-mozc-bin=$(dpkg-query -W -f='${Version}' mozc-server)" >/dev/null
mozc.config.set-ime-keys
mozc.config.set-ime-keys
# The half-width Space from ubuntu.setup-desktop (field 47 = 2) is kept.
od -An -tx1 "$mozc_directory/config1.db" | tr -d ' \n' | grep -q f80202
# 32 is Space, and 97 is a. Each pair is the key and the input mode after it:
# Muhenkan turns Mozc off with no text, while typing, and while converting;
# Henkan turns it on, and keeps it on while typing; Hankaku/Zenkaku and Space
# keep their MS-IME commands.
modes="$(mozc_modes muhenkan henkan 97 muhenkan henkan 97 henkan 32 muhenkan hankaku/zenkaku 97 32 hankaku/zenkaku)"
printf '%s\n' "$modes"
[[ "$modes" == 'muhenkan:direct henkan:hiragana 97:hiragana muhenkan:direct henkan:hiragana 97:hiragana henkan:hiragana 32:hiragana muhenkan:direct hankaku/zenkaku:hiragana 97:hiragana 32:hiragana hankaku/zenkaku:direct' ]]
)

# @description Send keys to a new Mozc session and write each key with the input mode after it.
mozc_modes() (
local output="$HOME/mozc-helper.log" number=2 key=''
# The server is started apart so that it does not hold the helper's output open.
setsid /usr/lib/mozc/mozc_server </dev/null >/dev/null 2>&1 &
sleep 1
{
  printf '(1 CreateSession)\n'
  for key in "$@"; do
    printf '(%d SendKey 1 %s)\n' "$number" "$key"
    number=$((number + 1))
  done
} | timeout 60 mozc_emacs_helper >"$output"
pkill -x mozc_server || true
number=2
for key in "$@"; do
  printf '%s:%s\n' "$key" "$(grep -F "(emacs-event-id . ${number})" "$output" | grep -o '(mode \. [a-z-]*)' | head -n 1 | sed 's/(mode \. \(.*\))/\1/')"
  number=$((number + 1))
done | paste -sd ' ' -
)

printf '== ubuntu.setup\n'
check_user_setup
printf '== Desktop setup\n'
check_desktop_setup
