#!/usr/bin/env bats

load test_helper
bats_require_minimum_version 1.5.0

# @description Select the operating system seen by the library.
use_platform() {
  PLATFORM="$1"
  # shellcheck disable=SC2317
  _platform.identifier() { printf '%s\n' "${PLATFORM}"; }
  # shellcheck disable=SC2317
  system.operating-system() {
    if [[ "${PLATFORM}" == 'darwin' ]]; then printf 'darwin\n'; else printf 'linux\n'; fi
  }
}

# @description Log defaults and killall; keys listed in SET_KEYS read as present, and WRITE_STATUS fails writes.
mock_defaults() {
  use_platform darwin
  LOG="${BATS_TEST_TMPDIR}/commands.log"
  : >"${LOG}"
  SET_KEYS=''
  defaults() {
    case "$1" in
      read) [[ " ${SET_KEYS} " == *" $2:$3 "* ]] ;;
      *)
        printf 'defaults %s\n' "$*" >>"${LOG}"
        return "${WRITE_STATUS:-0}"
        ;;
    esac
  }
  killall() { printf 'killall %s\n' "$*" >>"${LOG}"; }
}

@test "animation functions write their defaults and restart the apps that need it" {
  mock_defaults
  # Reducing motion is asked for explicitly; without an argument it keeps the motion.
  run mac.animation.reduce on
  [ "${status}" -eq 0 ]
  run mac.animation.set-window
  [ "${status}" -eq 0 ]
  run mac.animation.set-window-resize-time
  [ "${status}" -eq 0 ]
  run mac.animation.set-scroll
  [ "${status}" -eq 0 ]
  run mac.animation.set-quick-look
  [ "${status}" -eq 0 ]
  run mac.animation.set-dock-launch
  [ "${status}" -eq 0 ]
  run mac.animation.set-mission-control-duration
  [ "${status}" -eq 0 ]
  run mac.animation.set-finder
  [ "${status}" -eq 0 ]
  run mac.animation.set-mail
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = 'defaults write com.apple.universalaccess reduceMotion -bool true
defaults write NSGlobalDomain NSAutomaticWindowAnimationsEnabled -bool false
defaults write NSGlobalDomain NSToolbarFullScreenAnimationDuration -float 0
defaults write NSGlobalDomain NSWindowResizeTime -float 0.001
defaults write NSGlobalDomain NSScrollAnimationEnabled -bool false
defaults write NSGlobalDomain QLPanelAnimationDuration -float 0
defaults write com.apple.dock launchanim -bool false
killall Dock
defaults write com.apple.dock expose-animation-duration -float 0
killall Dock
defaults write com.apple.finder DisableAllAnimations -bool true
defaults write NSGlobalDomain NSBrowserColumnAnimationSpeedMultiplier -float 0
killall Finder
defaults write com.apple.mail DisableReplyAnimations -bool true
defaults write com.apple.mail DisableSendAnimations -bool true' ]
}

@test "animation functions return to the macOS defaults by deleting only the keys that are set" {
  mock_defaults
  SET_KEYS='NSGlobalDomain:NSAutomaticWindowAnimationsEnabled com.apple.dock:launchanim com.apple.finder:DisableAllAnimations com.apple.mail:DisableSendAnimations'
  run mac.animation.reduce
  [ "${status}" -eq 0 ]
  run mac.animation.set-window enabled
  [ "${status}" -eq 0 ]
  run mac.animation.set-window-resize-time default
  [ "${status}" -eq 0 ]
  run mac.animation.set-window-resize-time 0.1
  [ "${status}" -eq 0 ]
  run mac.animation.set-scroll enabled
  [ "${status}" -eq 0 ]
  run mac.animation.set-quick-look enabled
  [ "${status}" -eq 0 ]
  run mac.animation.set-dock-launch enabled
  [ "${status}" -eq 0 ]
  run mac.animation.set-mission-control-duration default
  [ "${status}" -eq 0 ]
  run mac.animation.set-mission-control-duration .5
  [ "${status}" -eq 0 ]
  run mac.animation.set-finder enabled
  [ "${status}" -eq 0 ]
  run mac.animation.set-mail enabled
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = 'defaults write com.apple.universalaccess reduceMotion -bool false
defaults delete NSGlobalDomain NSAutomaticWindowAnimationsEnabled
defaults write NSGlobalDomain NSWindowResizeTime -float 0.1
defaults delete com.apple.dock launchanim
killall Dock
killall Dock
defaults write com.apple.dock expose-animation-duration -float .5
killall Dock
defaults delete com.apple.finder DisableAllAnimations
killall Finder
defaults delete com.apple.mail DisableSendAnimations' ]
}

@test "animation functions reject other values and systems, and report refused settings" {
  mock_defaults
  local function=''
  for function in mac.animation.set-window mac.animation.set-scroll mac.animation.set-quick-look \
    mac.animation.set-dock-launch mac.animation.set-finder mac.animation.set-mail linux.gnome.animation.set; do
    run "${function}" reduced
    [ "${status}" -eq 64 ]
    run "${function}" disabled extra
    [ "${status}" -eq 64 ]
  done
  for function in mac.animation.set-window-resize-time mac.animation.set-mission-control-duration; do
    run "${function}" fast
    [ "${status}" -eq 64 ]
    run "${function}" -1
    [ "${status}" -eq 64 ]
  done
  run mac.animation.reduce true
  [ "${status}" -eq 64 ]
  [ ! -s "${LOG}" ]

  # Without Full Disk Access macOS refuses these domains.
  WRITE_STATUS=1 run --separate-stderr mac.animation.reduce
  [ "${status}" -eq 77 ]
  [[ "${stderr}" == *'Full Disk Access'*'Accessibility > Display > Reduce motion'* ]]
  WRITE_STATUS=1 run --separate-stderr mac.animation.set-mail
  [ "${status}" -eq 77 ]
  [[ "${stderr}" == *'refused the Mail setting'* ]]
  # A refused write of another setting returns the status of defaults.
  WRITE_STATUS=1 run mac.animation.set-dock-launch
  [ "${status}" -eq 1 ]
  [[ "$(<"${LOG}")" != *killall* ]]

  : >"${LOG}"
  use_platform ubuntu
  for function in mac.animation.reduce mac.animation.set-window mac.animation.set-window-resize-time mac.animation.set-scroll \
    mac.animation.set-quick-look mac.animation.set-dock-launch mac.animation.set-mission-control-duration \
    mac.animation.set-finder mac.animation.set-mail; do
    run "${function}"
    [ "${status}" -eq 69 ]
  done
  [ ! -s "${LOG}" ]
}

@test "GNOME animations are disabled by default and reset to the GNOME default when enabled" {
  LOG="${BATS_TEST_TMPDIR}/gsettings.log"
  gsettings() { printf '%s\n' "$*" >>"${LOG}"; }
  run linux.gnome.animation.set
  [ "${status}" -eq 0 ]
  run linux.gnome.animation.set enabled
  [ "${status}" -eq 0 ]
  [ "$(<"${LOG}")" = 'set org.gnome.desktop.interface enable-animations false
reset org.gnome.desktop.interface enable-animations' ]

  shell.command.require() { return 69; }
  run linux.gnome.animation.set
  [ "${status}" -eq 69 ]
  [ "$(wc -l <"${LOG}" | tr -d ' ')" -eq 2 ]
}

@test "missing Full Disk Access opens System Settings and stops at once with a guide to reopen the terminal" {
  use_platform darwin
  LOG="${BATS_TEST_TMPDIR}/fda.log"
  : >"${LOG}"
  GRANTED_AFTER=0
  CHECKS="${BATS_TEST_TMPDIR}/checks"
  : >"${CHECKS}"
  # The access counts as granted from the GRANTED_AFTER-th check on; 0 means never.
  mac.security.full-disk-access.is-granted() {
    printf 'x' >>"${CHECKS}"
    local count=''
    count="$(wc -c <"${CHECKS}" | tr -d ' ')"
    [[ "${GRANTED_AFTER}" -gt 0 && "${count}" -ge "${GRANTED_AFTER}" ]]
  }
  mac.security.full-disk-access.open() { printf 'open%s\n' "${*:+ $*}" >>"${LOG}"; }
  shell.pause() { printf 'pause\n' >>"${LOG}"; }

  # Already granted: nothing is opened and nothing waits.
  GRANTED_AFTER=1
  run mac.security.full-disk-access.require
  [ "${status}" -eq 0 ]
  [ ! -s "${LOG}" ]

  # Missing: the terminal must reopen before the access applies, so the guide
  # says so at once and the setup stops without waiting for Enter.
  : >"${CHECKS}"
  GRANTED_AFTER=0
  TERM_PROGRAM=Apple_Terminal run --separate-stderr mac.security.full-disk-access.require
  [ "${status}" -eq 77 ]
  [ "$(<"${LOG}")" = 'open Terminal' ]
  [[ "${stderr}" == *'Turn on Full Disk Access for Terminal'*'Terminal quits and opens again; a new window is not enough.'*'quit Terminal with Command-Q'*'run the command again.' ]]
  [ "$(wc -c <"${CHECKS}" | tr -d ' ')" -eq 1 ]

  : >"${LOG}"
  TERM_PROGRAM=unknown run --separate-stderr mac.security.full-disk-access.require
  [ "${status}" -eq 77 ]
  [ "$(<"${LOG}")" = 'open' ]
  [[ "${stderr}" == *'the terminal app quits and opens again'* ]]

  # A failed open is returned as is.
  mac.security.full-disk-access.open() { return 3; }
  run mac.security.full-disk-access.require
  [ "${status}" -eq 3 ]

  run mac.security.full-disk-access.require now
  [ "${status}" -eq 64 ]
  use_platform ubuntu
  run mac.security.full-disk-access.require
  [ "${status}" -eq 69 ]
}
