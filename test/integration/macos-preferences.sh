#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2016,SC2317,SC2329

set -uo pipefail

# Run on a disposable GitHub Actions macOS runner. The settings functions that
# mac.setup calls, and the editor setting of mac.setup-external, are applied
# twice and read back. The runner already has Homebrew, so the Homebrew and
# Python steps and the slow quarantine removal are left to the full setup,
# which runs only when the installer workflow is started by hand
# (macos-setup.sh). Nothing is downloaded, so this runs on every push.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require runner os=darwin
integration.load-library

failures=0
failed_checks=''
mismatch=''

# @description Run a check and record its result without stopping the remaining checks.
check() {
  mismatch=''
  if "$@" >/dev/null; then
    printf 'PASS: %s\n' "$*"
  else
    printf 'FAIL: %s\n' "$*" >&2
    printf '::error::FAIL: %s\n' "$*"
    failures=$((failures + 1))
    failed_checks+="  $*"$'\n'
    [[ -z "${mismatch}" ]] || failed_checks+="${mismatch}"$'\n'
  fi
}

# @description Check the key of a menu item in a preferences domain, as defaults read writes it with \U escapes.
menu_shortcut_is() {
  # Python's ascii() writes the key equivalent with \x and \u escapes, whatever
  # the format of defaults read. The expected value is single-quoted, because
  # the Bash of macOS turns \u in double quotes into the character. plutil reads
  # the menu keys as JSON, because the XML of defaults export holds Delete
  # (U+0008) as is, which XML parsers such as Python's refuse.
  local actual=''
  actual="$(defaults export "$1" - | { plutil -extract NSUserKeyEquivalents json -o - - 2>/dev/null || printf '{}'; } |
    python3 -c '
import json
import sys
value = json.load(sys.stdin).get(sys.argv[1])
print(ascii(value)[1:-1] if isinstance(value, str) else "(missing)")
' "$2")"
  [[ "$actual" == "$3" ]] || { mismatch="    actual: $actual"; return 1; }
}

# @description Print the parameters of a macOS symbolic hot key, separated by spaces.
symbolic_hotkey() {
  defaults export com.apple.symbolichotkeys - | python3 -c '
import plistlib
import sys
keys = plistlib.loads(sys.stdin.buffer.read()).get("AppleSymbolicHotKeys", {})
print(*keys.get(sys.argv[1], {}).get("value", {}).get("parameters", []))
' "$1"
}

# @description Compare a command's output with the expected text.
output_is() {
  local expected="$1" actual=''
  shift
  actual="$("$@" 2>&1)"
  [[ "${actual}" == "${expected}" ]] || {
    mismatch="$(printf '    expected %q, got %q' "${expected}" "${actual}")"
    printf '%s\n' "${mismatch}" >&2
    return 1
  }
}

# @description Apply every step of mac.setup, and the steps of mac.setup-external that download nothing.
apply_settings() {
  check security.sudo.passwordless.enable
  check env.dotenv.register "${HOME}/.env"
  check shell.zsh.enable-interactive-comments
  check env.add-path "${HOME}/.local/bin"
  check shell.completion.enable-ignore-case
  check security.certificate.configure-curl
  check mac.homebrew.cask.disable-quarantine
  check mac.homebrew.disable-ask
  # Git uses the runner's Command Line Tools.
  check git.config.setup
  check git.config.use-osx-keychain
  check mac.power.wake-on-lan.enable
  check mac.keyboard.use-function-keys
  check mac.keyboard.disable-option-t
  check mac.keyboard.set-repeat
  check mac.keyboard.set-globe-key
  check mac.dock.set-autohide-instant
  check mac.pointer.smart-zoom.disable
  check mac.pointer.tap-to-click.enable
  check display.set-mode
  check mac.menu-bar.show-sound
  check mac.dock.hide-recent-applications
  check mac.dock.set-minimize-effect
  check mac.dock.set-position
  check mac.finder.set-show-hidden-files
  check mac.finder.set-show-extensions
  check mac.finder.set-show-path-in-title
  check mac.finder.set-show-tab-bar
  check mac.finder.set-show-sidebar-tags
  check mac.finder.set-show-path-bar
  check mac.finder.set-show-status-bar
  check mac.finder.set-folders-first
  check mac.finder.set-search-scope
  check mac.finder.set-view-style
  check mac.finder.set-network-ds-store
  check mac.finder.set-usb-ds-store
  check mac.finder.set-extension-change-warning
  check mac.finder.set-open-shortcut
  check mac.finder.set-trash-shortcut
  check mac.finder.set-back-forward-shortcuts
  check mac.window.set-tiling-shortcuts
  check mac.window.set-full-screen-shortcut
  check mac.app.terminal.set-show-tab-bar
  check mac.app.remove-bundled
  check mac.security.full-disk-access.show-hint
  # The access cannot be granted unattended, so the steps that need it run only on a
  # runner that already has it; mac.security.full-disk-access.require would stop to ask for it.
  if mac.security.full-disk-access.is-granted; then
    check mac.security.full-disk-access.require
    check mac.animation.set-mail
  else
    printf 'No Full Disk Access on this runner: skipping Mail\n'
  fi
  check mac.animation.set-window
  check mac.animation.set-window-resize-time
  check mac.animation.set-scroll
  check mac.animation.set-quick-look
  check mac.animation.set-dock-launch
  check mac.animation.set-mission-control-duration
  check mac.animation.set-finder
  check mac.security.gatekeeper.disable
  check mac.keyboard.add-shortcut
  # mac.setup-external writes this before it installs anything.
  check shell.editor.set-default 'code --wait' bash,zsh
  check git.global-ignore.add .DS_Store xcuserdata/ DerivedData/
  # The runner already has Xcode, so the step selects it and checks the rest.
  check xcode.install
}

printf 'BASHSTOCK_SETUP_VALUE="from dotenv"\n' >"${HOME}/.env"
mkdir -p "${HOME}/.local/bin"
# /bin/bash -i otherwise warns on stderr that the default shell is now zsh.
export BASH_SILENCE_DEPRECATION_WARNING=1
export GIT_EMAIL=tester@example.invalid GIT_USERNAME='Setup Tester'
sw_vers
uname -m

printf '== first run\n'
apply_settings
# The second run must succeed without duplicating settings.
printf '== second run\n'
apply_settings

printf '== sudo\n'
check sudo -n true
check test -f "$(_security.sudo.passwordless.file "$(id -un)")"

printf '== curl certificates\n'
curl_config="$(_security.certificate.configure-curl-config)"
check grep -q '^-----BEGIN CERTIFICATE-----$' "${HOME}/corp-ca.pem"
check grep -Fxq "cacert = \"${HOME}/corp-ca.pem\"" "${curl_config}"
check output_is 1 grep -cE '^[[:blank:]]*(--)?cacert([[:space:]=:]|$)' "${curl_config}"

printf '== preferences\n'
check output_is 1 defaults read NSGlobalDomain com.apple.keyboard.fnState
check output_is 30 defaults read NSGlobalDomain InitialKeyRepeat
check output_is 1 defaults read NSGlobalDomain KeyRepeat
check output_is 0 defaults read com.apple.HIToolbox AppleFnUsageType
check output_is 0 defaults read com.apple.dock autohide-time-modifier
check output_is 1 defaults read com.apple.controlcenter 'NSStatusItem VisibleCC Sound'
check output_is 0 defaults read com.apple.dock autohide-delay
check output_is 0 defaults read com.apple.dock show-recents
check output_is scale defaults read com.apple.dock mineffect
check output_is left defaults read com.apple.dock orientation
check output_is 0 defaults read com.apple.AppleMultitouchTrackpad TrackpadTwoFingerDoubleTapGesture
check output_is 0 defaults read NSGlobalDomain com.apple.trackpad.twoFingerDoubleTapGesture
check output_is 1 defaults read com.apple.AppleMultitouchTrackpad Clicking
check output_is 1 defaults read com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking
check output_is 1 defaults -currentHost read NSGlobalDomain com.apple.mouse.tapBehavior
check output_is 1 defaults read NSGlobalDomain com.apple.mouse.tapBehavior
check output_is 1 defaults read com.apple.finder AppleShowAllFiles
check output_is 1 defaults read NSGlobalDomain AppleShowAllExtensions
check output_is 1 defaults read com.apple.finder _FXShowPosixPathInTitle
check output_is 1 defaults read com.apple.finder NSWindowTabbingShoudShowTabBarKey-com.apple.finder.TBrowserWindow
check output_is 0 defaults read com.apple.finder ShowRecentTags
check output_is 1 defaults read com.apple.finder ShowPathbar
check output_is 1 defaults read com.apple.finder ShowStatusBar
check output_is 1 defaults read com.apple.finder _FXSortFoldersFirst
check output_is SCcf defaults read com.apple.finder FXDefaultSearchScope
check output_is Nlsv defaults read com.apple.finder FXPreferredViewStyle
check output_is 1 defaults read com.apple.desktopservices DSDontWriteNetworkStores
check output_is 1 defaults read com.apple.desktopservices DSDontWriteUSBStores
check output_is 0 defaults read com.apple.finder FXEnableExtensionChangeWarning
check menu_shortcut_is com.apple.finder Open '@\u21a9'
check menu_shortcut_is com.apple.finder 'Move to Trash' '\x08'
check menu_shortcut_is com.apple.finder Back '~\uf702'
# The menu keys of an earlier version are gone; tiling and fill are system shortcuts now.
check menu_shortcut_is NSGlobalDomain Left '(missing)'
check menu_shortcut_is com.apple.finder Fill '(missing)'
# Tile Left Half takes Control + Option + Command + Left, fill Control + Option +
# Command + Up, and Mission Control and the space on the left keep Control and the arrows.
check output_is '65535 123 10223616' symbolic_hotkey 240
check output_is '65535 126 10223616' symbolic_hotkey 237
check output_is '65535 126 8650752' symbolic_hotkey 32
check output_is '65535 123 8650752' symbolic_hotkey 79
# F11 enters and exits full screen, in Finder too.
check menu_shortcut_is NSGlobalDomain 'Enter Full Screen' '\uf70e'
check menu_shortcut_is com.apple.finder 'Exit Full Screen' '\uf70e'
check output_is 1 defaults read com.apple.Terminal NSWindowTabbingShoudShowTabBarKey-TTWindow-TTWindowController-TTWindowController-VT-FS
pmset -g | grep -i womp || printf 'pmset reports no wake-on-LAN setting on this runner\n'

printf '== pointer\n'
# These settings are not part of mac.setup; the runner is disposable, so write them and read back.
check mac.pointer.set-tracking-speed 1.5
check mac.pointer.set-scrolling-speed 0.5
check mac.pointer.set-double-click-speed 1.5
check mac.pointer.set-acceleration false
check mac.pointer.set-momentum-scrolling false
check output_is 1.5 defaults read NSGlobalDomain com.apple.mouse.scaling
check output_is 1.5 defaults read NSGlobalDomain com.apple.trackpad.scaling
check output_is 0.5 defaults read NSGlobalDomain com.apple.scrollwheel.scaling
check output_is 0.5 defaults read NSGlobalDomain com.apple.trackpad.scrolling
check output_is 1.5 defaults read NSGlobalDomain com.apple.mouse.doubleClickThreshold
check output_is 1 defaults read NSGlobalDomain com.apple.mouse.linear
check output_is 0 defaults read com.apple.AppleMultitouchMouse MouseMomentumScroll
check output_is 0 defaults read com.apple.AppleMultitouchTrackpad TrackpadMomentumScroll

printf '== animations\n'
# apply_settings ran the animation steps of mac.setup, which leave reduce motion alone.
check output_is 0 defaults read NSGlobalDomain NSAutomaticWindowAnimationsEnabled
check output_is 0.001 defaults read NSGlobalDomain NSWindowResizeTime
check output_is 0 defaults read NSGlobalDomain NSScrollAnimationEnabled
check output_is 0 defaults read com.apple.dock launchanim
check output_is 0 defaults read com.apple.dock expose-animation-duration
check output_is 1 defaults read com.apple.finder DisableAllAnimations
# enabled returns to the macOS default, and a second call finds nothing to delete.
check mac.animation.set-window enabled
check mac.animation.set-window enabled
check mac.animation.set-window-resize-time default
if defaults read NSGlobalDomain NSWindowResizeTime >/dev/null 2>&1; then
  printf 'NSWindowResizeTime is still set\n' >&2
  exit 1
fi

printf '== natural scrolling and displays\n'
check mac.pointer.natural-scrolling.enable
check output_is 1 defaults read NSGlobalDomain com.apple.swipescrolldirection
check mac.pointer.natural-scrolling.disable
check output_is 0 defaults read NSGlobalDomain com.apple.swipescrolldirection
# Each mode runs the Core Graphics script; a runner with one display stays unchanged.
check display.set-mode extend
check display.set-mode mirror
system_profiler SPDisplaysDataType | grep -E 'Resolution|Mirror|Main Display' || true

printf '== Xcode\n'
check output_is /Applications/Xcode.app/Contents/Developer xcode-select -p
check xcodebuild -license check
for pattern in .DS_Store xcuserdata/ DerivedData/; do
  check output_is 1 grep -cFx -- "${pattern}" "${HOME}/.config/git/ignore"
done

printf '== key binding\n'
bindings="${HOME}/Library/KeyBindings/DefaultKeyBinding.dict"
check plutil -lint "${bindings}"
check output_is 'noop:' plutil -extract '~t' raw -o - "${bindings}"

printf '== startup files\n'
for pattern in '^setopt interactivecomments$' '^export HOMEBREW_CASK_OPTS=' '^export HOMEBREW_NO_ASK=' \
  '^export EDITOR=' '_env.dotenv.export-commands'; do
  check output_is 1 grep -c -- "${pattern}" "${HOME}/.zshrc"
done
for pattern in '^export HOMEBREW_CASK_OPTS=' '^export HOMEBREW_NO_ASK=' '^export EDITOR=' 'env.dotenv.import'; do
  check output_is 1 grep -c -- "${pattern}" "${HOME}/.bashrc"
done
check output_is 1 grep -c '^set completion-ignore-case on$' "${HOME}/.inputrc"
# New shells read the startup files that the settings wrote.
check output_is 'from dotenv|code --wait|--no-quarantine' \
  zsh -lic 'print -r -- "$BASHSTOCK_SETUP_VALUE|$EDITOR|$HOMEBREW_CASK_OPTS"'
# Without a terminal, bash -i reports on stderr that job control is off.
check output_is 'from dotenv|code --wait|--no-quarantine' sh -c 'bash -ic "$1" 2>/dev/null' bash \
  'printf "%s|%s|%s" "$BASHSTOCK_SETUP_VALUE" "$EDITOR" "$HOMEBREW_CASK_OPTS"'

printf '== applications and Gatekeeper\n'
for app in iMovie Pages GarageBand Keynote Numbers; do
  check test ! -e "/Applications/${app}.app"
done
spctl --status || true

printf '== Git\n'
check output_is tester@example.invalid git config --global user.email
check output_is 'Setup Tester' git config --global user.name
check output_is main git config --global init.defaultBranch
check output_is true git config --global pull.rebase
check output_is true git config --global fetch.prune
check output_is osxkeychain git config --global credential.helper

printf '%s check(s) failed\n%s' "${failures}" "${failed_checks}"
[[ "${failures}" -eq 0 ]]
