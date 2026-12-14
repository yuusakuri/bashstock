#!/usr/bin/env bash
# @file mac
# @brief macOS system, Dock, keyboard, and security settings, Homebrew, property lists, and Rosetta.
# @description Settings are written with defaults and take effect after the related process restarts; Homebrew comes from its official installer, property lists are written with PlistBuddy, and Rosetta is installed on Apple silicon.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Let the Mac wake from sleep through the network (Wake on LAN).
#
# @noargs
# @exitcode 0 Wake on LAN is enabled.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of pmset.
# @example
#   mac.power.wake-on-lan.enable
mac.power.wake-on-lan.enable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.run-as-root pmset -a womp 1
}

# @description Stop the Mac from waking from sleep through the network (Wake on LAN).
#
# @noargs
# @exitcode 0 Wake on LAN is disabled.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of pmset.
# @example
#   mac.power.wake-on-lan.disable
mac.power.wake-on-lan.disable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.run-as-root pmset -a womp 0
}

# @description Disable automatic system sleep while preserving display sleep timers.
#
# @noargs
# @exitcode 0 Automatic system sleep is disabled.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS or pmset is unavailable.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of pmset.
# @example
#   mac.power.sleep.disable
mac.power.sleep.disable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require pmset || return "$?"
  shell.command.run-as-root pmset -a sleep 0
}

# @description Enable automatic system sleep after ten minutes while preserving display sleep timers.
#
# @noargs
# @exitcode 0 Automatic system sleep is enabled with a ten-minute timer.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS or pmset is unavailable.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of pmset.
# @example
#   mac.power.sleep.enable
mac.power.sleep.enable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require pmset || return "$?"
  shell.command.run-as-root pmset -a sleep 10
}

# @description Let macOS updates install automatically.
#
# Automatic downloads and system data and security update settings stay unchanged.
# The automatic macOS installation preference is enabled for all users.
#
# @noargs
# @exitcode 0 Automatic macOS installation is enabled.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults or the root command.
# @example
#   mac.system.software-update.enable-automatic-install
mac.system.software-update.enable-automatic-install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.run-as-root defaults write /Library/Preferences/com.apple.SoftwareUpdate \
    AutomaticallyInstallMacOSUpdates -bool true
}

# @description Keep macOS updates downloading but stop their automatic installation.
#
# Automatic downloads and system data and security update settings stay unchanged.
# The automatic macOS installation preference is disabled for all users.
#
# @noargs
# @exitcode 0 Automatic macOS installation is disabled.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults or the root command.
# @example
#   mac.system.software-update.disable-automatic-install
mac.system.software-update.disable-automatic-install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.run-as-root defaults write /Library/Preferences/com.apple.SoftwareUpdate \
    AutomaticallyInstallMacOSUpdates -bool false
}

# @description Make F1 to F12 act as function keys without the fn key.
#
# @noargs
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.keyboard.use-function-keys
mac.keyboard.use-function-keys() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write NSGlobalDomain com.apple.keyboard.fnState -bool true
}

# @description Set the delay before key repeat starts and the repeat interval.
#
# The new values apply after logging in again.
#
# @arg $1 integer Optional delay before repeating, in units of 15 ms. Defaults to 30.
# @arg $2 integer Optional interval between repeats, in units of 15 ms. Defaults to 1.
# @exitcode 0 The settings were written.
# @exitcode 64 A value is not a non-negative integer.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.keyboard.set-repeat 15 2
mac.keyboard.set-repeat() {
  [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }
  local initial="${1:-30}" repeat="${2:-1}"
  ( [[ "${initial}" =~ ^[0-9]+$ && "${repeat}" =~ ^[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write NSGlobalDomain InitialKeyRepeat -int "${initial}" || return "$?"
  defaults write NSGlobalDomain KeyRepeat -int "${repeat}"
}

# @description Turn the Windows-like key operation of the macOS Japanese input on or off.
#
# This is the Windows-like key operation option of the Japanese input source
# in System Settings. With it on, the conversion keys work as in Windows
# Japanese input; for example, F10 turns 。 into a half-width period, as it
# turns あ into a. The value is written for the Japanese input and for its
# Romaji typing input source, which keep their own preferences.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The settings were written.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.keyboard.use-windows-keys
#   mac.keyboard.use-windows-keys false
mac.keyboard.use-windows-keys() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local value="${1:-true}"
  [[ "${value}" == true || "${value}" == false ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write com.apple.inputmethod.Kotoeri JIMPrefWindowsModeKey -bool "${value}" || return "$?"
  defaults write com.apple.inputmethod.Kotoeri.RomajiTyping JIMPrefWindowsModeKey -bool "${value}"
}

# @description Choose what pressing the Globe (fn) key alone does.
#
# A key that Karabiner-Elements turns into fn counts as the Globe key too.
# The new value may apply only after logging in again.
#
# @arg $1 string Optional action: nothing, input-source, emoji, or dictation. Defaults to nothing.
# @exitcode 0 The setting was written.
# @exitcode 64 The argument count is invalid or the action is unknown.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.keyboard.set-globe-key
#   mac.keyboard.set-globe-key input-source
mac.keyboard.set-globe-key() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local usage=''
  case "${1:-nothing}" in
    nothing) usage=0 ;;
    input-source) usage=1 ;;
    emoji) usage=2 ;;
    dictation) usage=3 ;;
    *) _arg.invalid; return 64 ;;
  esac
  _package.require-platform darwin || return "$?"
  defaults write com.apple.HIToolbox AppleFnUsageType -int "${usage}"
}

# @description Require a non-negative decimal speed or threshold.
# @internal
_mac.pointer.require-non-negative-decimal() {
  [[ "$#" -eq 1 ]] || return 64
  ( [[ "$1" =~ ^([0-9]+([.][0-9]*)?|[.][0-9]+)$ ]] )
}

# @description Require true or false.
# @internal
_mac.pointer.require-boolean() {
  [[ "$#" -eq 1 && ( "$1" == true || "$1" == false ) ]]
}

# @description Set the pointer tracking speed of the mouse and the trackpad, and apply it now.
#
# Both devices get the same value.
#
# @arg $1 number Optional tracking scale. Defaults to 1.
# @exitcode 0 The settings were written and applied.
# @exitcode 64 The argument count is invalid or the value is not a non-negative decimal.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults or activateSettings.
# @example
#   mac.pointer.set-tracking-speed
#   mac.pointer.set-tracking-speed 1.5
mac.pointer.set-tracking-speed() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local speed="${1:-1}"
  _mac.pointer.require-non-negative-decimal "${speed}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write NSGlobalDomain com.apple.mouse.scaling -float "${speed}" || return "$?"
  defaults write NSGlobalDomain com.apple.trackpad.scaling -float "${speed}" || return "$?"
  _mac.preferences.apply
}

# @description Set the scrolling speed of the mouse and the trackpad, and apply it now.
#
# macOS keeps one speed for the mouse wheel and another for the trackpad; both
# get the value.
#
# @arg $1 number Optional scrolling scale. Defaults to 0.5.
# @exitcode 0 The settings were written and applied.
# @exitcode 64 The argument count is invalid or the value is not a non-negative decimal.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults or activateSettings.
# @example
#   mac.pointer.set-scrolling-speed
#   mac.pointer.set-scrolling-speed 0.5
mac.pointer.set-scrolling-speed() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local speed="${1:-0.5}"
  _mac.pointer.require-non-negative-decimal "${speed}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write NSGlobalDomain com.apple.scrollwheel.scaling -float "${speed}" || return "$?"
  defaults write NSGlobalDomain com.apple.trackpad.scrolling -float "${speed}" || return "$?"
  _mac.preferences.apply
}

# @description Set the double-click speed of the mouse and the trackpad.
#
# macOS uses one threshold for both devices.
#
# @arg $1 number Optional double-click threshold in seconds. Defaults to 0.5.
# @exitcode 0 The setting was written and applied.
# @exitcode 64 The argument count is invalid or the value is not a non-negative decimal.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults or activateSettings.
# @example
#   mac.pointer.set-double-click-speed
#   mac.pointer.set-double-click-speed 1.5
mac.pointer.set-double-click-speed() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local speed="${1:-0.5}"
  _mac.pointer.require-non-negative-decimal "${speed}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write NSGlobalDomain com.apple.mouse.doubleClickThreshold -float "${speed}" || return "$?"
  _mac.preferences.apply
}

# @description Enable or disable pointer acceleration, and apply it now.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The setting was written and applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults or activateSettings.
# @example
#   mac.pointer.set-acceleration
#   mac.pointer.set-acceleration false
mac.pointer.set-acceleration() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local enabled="${1:-true}" linear='true'
  _mac.pointer.require-boolean "${enabled}" || { _arg.invalid; return 64; }
  [[ "${enabled}" == false ]] || linear='false'
  _package.require-platform darwin || return "$?"
  defaults write NSGlobalDomain com.apple.mouse.linear -bool "${linear}" || return "$?"
  _mac.preferences.apply
}

# @description Enable or disable momentum scrolling for the mouse and the trackpad, and apply it now.
#
# Built-in, USB, and Bluetooth devices get the same value.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The settings were written and applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults or activateSettings.
# @example
#   mac.pointer.set-momentum-scrolling
#   mac.pointer.set-momentum-scrolling false
mac.pointer.set-momentum-scrolling() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local enabled="${1:-true}"
  _mac.pointer.require-boolean "${enabled}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write com.apple.driver.AppleBluetoothMultitouch.mouse \
    MouseMomentumScroll -bool "${enabled}" || return "$?"
  defaults write com.apple.AppleMultitouchMouse MouseMomentumScroll -bool "${enabled}" || return "$?"
  defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad \
    TrackpadMomentumScroll -bool "${enabled}" || return "$?"
  defaults write com.apple.AppleMultitouchTrackpad TrackpadMomentumScroll -bool "${enabled}" || return "$?"
  _mac.preferences.apply
}

# @description Print the path of the macOS tool that applies changed preferences to the current session.
# @internal
_mac.activate-settings.path() {
  printf '%s\n' /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings
}

# @description Apply the preferences written with defaults to the current session.
#
# Without this private macOS tool, the preferences apply after logging in again.
# @internal
_mac.preferences.apply() {
  local activate=''
  activate="$(_mac.activate-settings.path)" || return "$?"
  [[ ! -x "${activate}" ]] || "${activate}" -u
}

# @description Write the natural scrolling setting and apply it to the current session.
# @internal
_mac.pointer.natural-scrolling.set() {
  [[ "$#" -eq 1 && ( "$1" == true || "$1" == false ) ]] || return 64
  _package.require-platform darwin || return "$?"
  defaults write NSGlobalDomain com.apple.swipescrolldirection -bool "$1" || return "$?"
  _mac.preferences.apply
}

# @description Turn on natural scrolling, where the content follows the fingers.
#
# macOS keeps one scroll direction for the mouse and the trackpad, so both change.
#
# @noargs
# @exitcode 0 Natural scrolling is enabled.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults or activateSettings.
# @example
#   mac.pointer.natural-scrolling.enable
mac.pointer.natural-scrolling.enable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _mac.pointer.natural-scrolling.set true
}

# @description Turn off natural scrolling, so the content moves against the fingers like a classic scroll wheel.
#
# macOS keeps one scroll direction for the mouse and the trackpad, so both change.
#
# @noargs
# @exitcode 0 Natural scrolling is disabled.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults or activateSettings.
# @example
#   mac.pointer.natural-scrolling.disable
mac.pointer.natural-scrolling.disable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _mac.pointer.natural-scrolling.set false
}

# @description Turn off smart zoom, the two-finger double tap, on built-in and external trackpads.
#
# @noargs
# @exitcode 0 The settings were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.pointer.smart-zoom.disable
mac.pointer.smart-zoom.disable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadTwoFingerDoubleTapGesture -int 0 ||
    return "$?"
  defaults write com.apple.AppleMultitouchTrackpad TrackpadTwoFingerDoubleTapGesture -int 0 || return "$?"
  defaults write NSGlobalDomain com.apple.trackpad.twoFingerDoubleTapGesture -int 0
}

# @description Let a tap on built-in and external trackpads act as a click.
#
# The setting applies after logging in again.
#
# @noargs
# @exitcode 0 The settings were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.pointer.tap-to-click.enable
mac.pointer.tap-to-click.enable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true || return "$?"
  defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true || return "$?"
  defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1 || return "$?"
  defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
}

# @description Make built-in and external trackpads click only when pressed, not when tapped.
#
# The setting applies after logging in again.
#
# @noargs
# @exitcode 0 The settings were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.pointer.tap-to-click.disable
mac.pointer.tap-to-click.disable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool false || return "$?"
  defaults write com.apple.AppleMultitouchTrackpad Clicking -bool false || return "$?"
  defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 0 || return "$?"
  defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 0
}

# @description Restart the Dock so that it reads changed preferences.
# @internal
_mac.dock.restart() {
  [[ "$#" -eq 0 ]] || return 64
  killall Dock >/dev/null 2>&1 || true
}

# @description Show and hide the Dock immediately, without a delay or an animation.
#
# The Dock restarts to apply the change.
#
# @noargs
# @exitcode 0 The settings were applied.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.dock.set-autohide-instant
mac.dock.set-autohide-instant() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write com.apple.dock autohide-time-modifier -float 0 || return "$?"
  defaults write com.apple.dock autohide-delay -float 0 || return "$?"
  _mac.dock.restart
}

# @description Always show Sound in the menu bar, so one click chooses the output device.
#
# This is the Always Show choice for Sound in System Settings > Menu Bar,
# which macOS keeps as 16 under Sound in the current host's Control Center
# settings. Control Center restarts to apply it.
#
# @noargs
# @exitcode 0 The settings were applied.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.menu-bar.show-sound
mac.menu-bar.show-sound() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults -currentHost write com.apple.controlcenter Sound -int 16 || return "$?"
  killall ControlCenter >/dev/null 2>&1 || true
}

# @description Hide recently used applications in the Dock.
#
# @noargs
# @exitcode 0 The setting was applied.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.dock.hide-recent-applications
mac.dock.hide-recent-applications() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write com.apple.dock show-recents -bool false || return "$?"
  _mac.dock.restart
}

# @description Set the effect used when a window is minimized into the Dock.
#
# @arg $1 string Optional effect: genie, scale, or suck. Defaults to scale.
# @exitcode 0 The setting was applied.
# @exitcode 64 The effect is not genie, scale, or suck.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.dock.set-minimize-effect genie
mac.dock.set-minimize-effect() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local effect="${1:-scale}"
  [[ "${effect}" == genie || "${effect}" == scale || "${effect}" == suck ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write com.apple.dock mineffect -string "${effect}" || return "$?"
  _mac.dock.restart
}

# @description Place the Dock on one edge of the screen.
#
# @arg $1 string Optional position: left, bottom, or right. Defaults to left.
# @exitcode 0 The setting was applied.
# @exitcode 64 The position is not left, bottom, or right.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.dock.set-position bottom
mac.dock.set-position() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local position="${1:-left}"
  [[ "${position}" == left || "${position}" == bottom || "${position}" == right ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write com.apple.dock orientation -string "${position}" || return "$?"
  _mac.dock.restart
}

# @description Restart Finder so that it reads changed preferences.
# @internal
_mac.finder.restart() {
  [[ "$#" -eq 0 ]] || return 64
  killall Finder >/dev/null 2>&1 || true
}

# @description Write a Boolean preference for Finder and restart Finder.
# @internal
_mac.finder.write-bool() {
  [[ "$#" -eq 3 && ( "$3" == true || "$3" == false ) ]] || return 64
  _package.require-platform darwin || return "$?"
  defaults write "$1" "$2" -bool "$3" || return "$?"
  _mac.finder.restart
}

# @description Show or hide hidden files in Finder.
#
# Finder restarts to apply the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-show-hidden-files
#   mac.finder.set-show-hidden-files false
mac.finder.set-show-hidden-files() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _mac.finder.write-bool com.apple.finder AppleShowAllFiles "${1:-true}"
}

# @description Show or hide every file name extension.
#
# The setting applies to Finder and to open and save dialogs.
#
# Finder restarts to apply the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-show-extensions
#   mac.finder.set-show-extensions false
mac.finder.set-show-extensions() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _mac.finder.write-bool NSGlobalDomain AppleShowAllExtensions "${1:-true}"
}

# @description Show or hide the full POSIX path in the Finder window title.
#
# Finder restarts to apply the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-show-path-in-title
#   mac.finder.set-show-path-in-title false
mac.finder.set-show-path-in-title() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _mac.finder.write-bool com.apple.finder _FXShowPosixPathInTitle "${1:-true}"
}

# @description Show or hide the tab bar of Terminal windows, even when a window has one tab.
#
# macOS keeps this as the View > Show Tab Bar state of AppKit window tabbing,
# under a key that keeps AppKit's spelling "Shoud". Terminal is not
# restarted, because the setup itself may run in it, so new Terminal windows
# and the next launch show the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The settings were written.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.app.terminal.set-show-tab-bar
#   mac.app.terminal.set-show-tab-bar false
mac.app.terminal.set-show-tab-bar() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local show="${1:-true}"
  [[ "${show}" == true || "${show}" == false ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  defaults write com.apple.Terminal NSWindowTabbingShoudShowTabBarKey-TTWindow-TTWindowController-TTWindowController-VT-FS -bool "${show}"
}

# @description Show or hide the Tags section of the Finder sidebar.
#
# This is the Recent Tags option in Finder Settings > Sidebar. The tags
# themselves stay, so files keep their tags. Finder restarts to apply the
# change.
#
# @arg $1 boolean Optional value, true or false. Defaults to false.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-show-sidebar-tags
#   mac.finder.set-show-sidebar-tags true
mac.finder.set-show-sidebar-tags() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _mac.finder.write-bool com.apple.finder ShowRecentTags "${1:-false}"
}

# @description Show or hide the tab bar of Finder windows, even when a window has one tab.
#
# macOS keeps this as the View > Show Tab Bar state of AppKit window tabbing,
# under a key that keeps AppKit's spelling "Shoud". Finder restarts to apply
# the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-show-tab-bar
#   mac.finder.set-show-tab-bar false
mac.finder.set-show-tab-bar() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _mac.finder.write-bool com.apple.finder NSWindowTabbingShoudShowTabBarKey-com.apple.finder.TBrowserWindow "${1:-true}"
}

# @description Show or hide the path bar at the bottom of Finder windows.
#
# Finder restarts to apply the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-show-path-bar
#   mac.finder.set-show-path-bar false
mac.finder.set-show-path-bar() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _mac.finder.write-bool com.apple.finder ShowPathbar "${1:-true}"
}

# @description Show or hide the status bar at the bottom of Finder windows.
#
# Finder restarts to apply the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-show-status-bar
#   mac.finder.set-show-status-bar false
mac.finder.set-show-status-bar() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _mac.finder.write-bool com.apple.finder ShowStatusBar "${1:-true}"
}

# @description Keep folders above files when Finder sorts by name.
#
# Finder restarts to apply the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to true.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-folders-first
#   mac.finder.set-folders-first false
mac.finder.set-folders-first() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _mac.finder.write-bool com.apple.finder _FXSortFoldersFirst "${1:-true}"
}

# @description Turn the warning on or off that Finder shows before a file name extension changes.
#
# Finder restarts to apply the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to false.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-extension-change-warning
#   mac.finder.set-extension-change-warning true
mac.finder.set-extension-change-warning() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _mac.finder.write-bool com.apple.finder FXEnableExtensionChangeWarning "${1:-false}"
}

# @description Let Finder write .DS_Store files on network volumes, or stop it.
#
# The value says whether .DS_Store files are written, so false stops them. Volumes that are already mounted keep the old behavior until they are mounted again.
#
# Finder restarts to apply the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to false.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-network-ds-store
#   mac.finder.set-network-ds-store true
mac.finder.set-network-ds-store() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local write="${1:-false}" skip='true'
  [[ "${write}" == true || "${write}" == false ]] || { _arg.invalid; return 64; }
  [[ "${write}" == false ]] || skip='false'
  _mac.finder.write-bool com.apple.desktopservices DSDontWriteNetworkStores "${skip}"
}

# @description Let Finder write .DS_Store files on USB volumes, or stop it.
#
# The value says whether .DS_Store files are written, so false stops them. Volumes that are already mounted keep the old behavior until they are mounted again.
#
# Finder restarts to apply the change.
#
# @arg $1 boolean Optional value, true or false. Defaults to false.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not true or false.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-usb-ds-store
#   mac.finder.set-usb-ds-store true
mac.finder.set-usb-ds-store() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local write="${1:-false}" skip='true'
  [[ "${write}" == true || "${write}" == false ]] || { _arg.invalid; return 64; }
  [[ "${write}" == false ]] || skip='false'
  _mac.finder.write-bool com.apple.desktopservices DSDontWriteUSBStores "${skip}"
}

# @description Choose where a Finder search looks first.
#
# Finder restarts to apply the change.
#
# @arg $1 string Optional scope: current (the current folder), mac (this Mac), or previous (the scope used last). Defaults to current.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the scope is unknown.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-search-scope
#   mac.finder.set-search-scope mac
mac.finder.set-search-scope() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local scope=''
  case "${1:-current}" in
    current) scope=SCcf ;;
    mac) scope=SCev ;;
    previous) scope=SCsp ;;
    *) _arg.invalid; return 64 ;;
  esac
  _package.require-platform darwin || return "$?"
  defaults write com.apple.finder FXDefaultSearchScope -string "${scope}" || return "$?"
  _mac.finder.restart
}

# @description Choose the view that new Finder windows use.
#
# Folders whose view was already chosen keep it. Finder restarts to apply the change.
#
# @arg $1 string Optional view: list, icon, column, or gallery. Defaults to list.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the view is unknown.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-view-style
#   mac.finder.set-view-style column
mac.finder.set-view-style() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local style=''
  case "${1:-list}" in
    list) style=Nlsv ;;
    icon) style=icnv ;;
    column) style=clmv ;;
    gallery) style=glyv ;;
    *) _arg.invalid; return 64 ;;
  esac
  _package.require-platform darwin || return "$?"
  defaults write com.apple.finder FXPreferredViewStyle -string "${style}" || return "$?"
  _mac.finder.restart
}

# @description Assign keys to Finder menu items and restart Finder.
#
# The arguments are pairs of a menu item name and its key, written as defaults
# reads them: \U starts a Unicode escape, @ is Command, and ~ is Option. Each
# menu item holds one key, so the key replaces the item's own shortcut. Other
# keys assigned to Finder menu items stay.
# @internal
_mac.finder.add-shortcuts() {
  [[ "$#" -ge 2 && $(($# % 2)) -eq 0 ]] || return 64
  _package.require-platform darwin || return "$?"
  defaults write com.apple.finder NSUserKeyEquivalents -dict-add "$@" || return "$?"
  _mac.finder.restart
}

# @description Open the selected Finder items with Command + Return.
#
# The key replaces Command + O; Command + Down still opens. The File menu item
# is named in Japanese and English, the languages that Finder may show.
# Finder restarts to apply the change.
#
# @noargs
# @exitcode 0 The key was assigned.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-open-shortcut
mac.finder.set-open-shortcut() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  # U+21A9 is Return.
  _mac.finder.add-shortcuts '開く' '@\U21A9' 'Open' '@\U21A9'
}

# @description Move the selected Finder items to the Trash with the Delete key alone.
#
# The key replaces Command + Delete. While a name is being edited, Delete still
# deletes text. On the HHKB firmware, the Delete key alone sends forward
# delete, so Fn + Delete moves the items to the Trash there. The File menu item
# is named in Japanese and English, the languages that Finder may show. Finder
# restarts to apply the change.
#
# @noargs
# @exitcode 0 The key was assigned.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-trash-shortcut
mac.finder.set-trash-shortcut() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  # U+0008 is Delete; macOS writes the character into the preferences as is.
  _mac.finder.add-shortcuts 'ゴミ箱に入れる' '\U0008' 'Move to Trash' '\U0008'
}

# @description Go back and forward in Finder with Option + Left and Option + Right.
#
# The macOS layer of the HHKB firmware sends these keys for Command + Fn + ;
# and '. They replace Command + [ and ], and the list view no longer closes and
# opens folders with them. While a name is being edited, they go back and
# forward instead of moving by word. The Go menu items are named in Japanese
# and English, the languages that Finder may show. Finder restarts to apply
# the change.
#
# @noargs
# @exitcode 0 The keys were assigned.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.finder.set-back-forward-shortcuts
mac.finder.set-back-forward-shortcuts() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  # U+F702 and U+F703 are Left and Right.
  _mac.finder.add-shortcuts '戻る' '~\UF702' 'Back' '~\UF702' '進む' '~\UF703' 'Forward' '~\UF703'
}

# @description Write a macOS system shortcut.
#
# The arguments are the symbolic hot key number, whether it is enabled (true or
# false), the virtual key code, and the modifier flags. The arrow and function
# keys carry the function flag, 8388608.
# @internal
_mac.window.set-system-shortcut() {
  [[ "$#" -eq 4 && ( "$2" == true || "$2" == false ) ]] || return 64
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add "$1" \
    "<dict><key>enabled</key><$2/><key>value</key><dict><key>parameters</key><array><integer>65535</integer><integer>$3</integer><integer>$4</integer></array><key>type</key><string>standard</string></dict></dict>"
}

# @description Remove menu items from the menu keys of a preferences domain, keeping the other keys.
#
# The arguments are the domain and the menu item names. A name without a key is
# skipped, and a domain without menu keys is left as it is.
# @internal
_mac.menu-shortcuts.remove() {
  [[ "$#" -ge 2 ]] || return 64
  local domain="$1" menu_keys='' edited='' name=''
  shift
  menu_keys="$(defaults export "${domain}" - | plutil -extract NSUserKeyEquivalents xml1 -o - - 2>/dev/null)" ||
    return 0
  for name in "$@"; do
    edited="$(printf '%s' "${menu_keys}" | plutil -remove "${name}" -o - - 2>/dev/null)" && menu_keys="${edited}"
  done
  defaults write "${domain}" NSUserKeyEquivalents "${menu_keys}"
}

# @description Tile, fill, and restore windows with Control + Option + Command and the arrows.
#
# Control + Option + Command + Left and Right place the front window on the
# left or right half of the screen, Up fills the screen with it, and Down
# returns it to its previous size. They are window shortcuts of the keyboard
# settings, which go to every application; keys with Command reach them even in
# applications, such as Electron ones, that take Control and the arrows for
# themselves. Each replaces the default key of its shortcut, Fn + Control with
# the arrow, F, or R; macOS gives one key to each shortcut.
#
# Control and the arrows keep the macOS defaults: the spaces on the left and
# right, Mission Control, and the windows of the front application. An earlier
# version moved them and gave Control and the arrows to the Window menu items,
# so the shortcuts are written back and the menu keys are removed from the
# shared menu keys and from Finder's, which restarts; the other menu keys stay.
#
# On the HHKB firmware, Right Control + Fn + ; ' [ / send these keys, and Right
# Control + Command with them sends Control and the arrows.
#
# @noargs
# @exitcode 0 The keys were assigned.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults, activateSettings, or killall.
# @example
#   mac.window.set-tiling-shortcuts
mac.window.set-tiling-shortcuts() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  # Key codes: 123 Left, 124 Right, 125 Down, 126 Up. With the function flag,
  # 8650752 is Control and 10223616 Control + Option + Command.
  # Tile Left and Right Half are 240 and 241, Fill 237, and Return to Previous Size 239.
  _mac.window.set-system-shortcut 240 true 123 10223616 || return "$?"
  _mac.window.set-system-shortcut 241 true 124 10223616 || return "$?"
  _mac.window.set-system-shortcut 237 true 126 10223616 || return "$?"
  _mac.window.set-system-shortcut 239 true 125 10223616 || return "$?"
  # Mission Control is 32, the application windows 33, and the spaces on the left and right 79 and 81.
  _mac.window.set-system-shortcut 32 true 126 8650752 || return "$?"
  _mac.window.set-system-shortcut 33 true 125 8650752 || return "$?"
  _mac.window.set-system-shortcut 79 true 123 8650752 || return "$?"
  _mac.window.set-system-shortcut 81 true 124 8650752 || return "$?"
  local obsolete=('左' 'Left' '右' 'Right' '画面全体に表示' 'Fill' '前のサイズに戻す' 'Return to Previous Size')
  _mac.menu-shortcuts.remove NSGlobalDomain "${obsolete[@]}" || return "$?"
  _mac.preferences.apply || return "$?"
  _mac.menu-shortcuts.remove com.apple.finder "${obsolete[@]}" || return "$?"
  _mac.finder.restart
}

# @description Enter and exit full screen with F11.
#
# F11 becomes the key of the Enter Full Screen and Exit Full Screen menu items,
# which macOS adds to the windows of most applications. The items are named in
# Japanese and English, the languages that the menus may show; an application
# opened before the change gets the key when it opens again. Finder keeps its
# own menu keys, which hide the shared ones, so Finder gets the key too and
# restarts.
#
# Show Desktop, which takes F11 by default, is turned off so that F11 reaches
# the menus. On a keyboard whose top row controls the Mac, such as the built-in
# keyboard, press Fn + F11 unless the keys are set to work as standard function
# keys.
#
# @noargs
# @exitcode 0 The key was assigned.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults, activateSettings, or killall.
# @example
#   mac.window.set-full-screen-shortcut
mac.window.set-full-screen-shortcut() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  # Show Desktop is 36; 103 is the key code of F11, which it takes without modifiers.
  _mac.window.set-system-shortcut 36 false 103 0 || return "$?"
  # U+F70E is F11.
  local shortcuts=(
    'フルスクリーンにする' '\UF70E' 'Enter Full Screen' '\UF70E'
    'フルスクリーンを解除' '\UF70E' 'Exit Full Screen' '\UF70E'
  )
  defaults write NSGlobalDomain NSUserKeyEquivalents -dict-add "${shortcuts[@]}" || return "$?"
  _mac.preferences.apply || return "$?"
  _mac.finder.add-shortcuts "${shortcuts[@]}"
}

# @description Remove the bundled iMovie, Pages, GarageBand, Keynote, and Numbers applications.
#
# GarageBand's sound library is removed with it. Missing applications are skipped.
#
# @noargs
# @exitcode 0 The applications are gone.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of rm.
# @example
#   mac.app.remove-bundled
mac.app.remove-bundled() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.run-as-root rm -rf -- \
    /Applications/iMovie.app \
    /Applications/Pages.app \
    /Applications/GarageBand.app \
    '/Library/Application Support/GarageBand' \
    '/Library/Audio/Apple Loops/Apple/Apple Loops for GarageBand' \
    "${HOME}/Library/Application Support/GarageBand" \
    '/Library/Audio/Apple Loops' \
    /Applications/Keynote.app \
    /Applications/Numbers.app
}

# @description Print the directory that holds the applications.
# @internal
_mac.security.quarantine.applications-directory() {
  printf '%s\n' /Applications
}

# @description Remove the quarantine attribute from the applications below /Applications that carry it.
#
# A downloaded application carries the attribute on its bundle, which is what
# Gatekeeper checks. Only the items directly below /Applications, and the
# applications in the folders there, are checked, and only a bundle with the
# attribute is cleared recursively. Large bundles without it, such as Xcode,
# are not walked. Errors for files inside a bundle without the attribute are
# ignored.
#
# @noargs
# @exitcode 0 The attributes were removed.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @example
#   mac.security.quarantine.remove
mac.security.quarantine.remove() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  local directory='' application=''
  directory="$(_mac.security.quarantine.applications-directory)" || return "$?"
  for application in "${directory}"/* "${directory}"/*/*.app; do
    xattr -p com.apple.quarantine "${application}" >/dev/null 2>&1 || continue
    # Files without the attribute make xattr report errors, which are not failures here.
    shell.command.run-as-root xattr -r -d com.apple.quarantine "${application}" 2>/dev/null || true
  done
}

# @description Write the programs that Full Disk Access must list for a command, a path, or an application.
#
# Symbolic links are resolved, and a file inside an application bundle is
# written as the bundle, because System Settings lists bundles. A Python
# framework build re-executes as Python.app, so that bundle is written too.
# A name that is neither a path nor a command is looked up as an application
# in /Applications, /System/Applications, their Utilities folders, and
# ~/Applications.
#
# @arg $1 string A command name, a path, or an application name such as Terminal.
# @stdout The absolute paths to add to Full Disk Access, one per line.
# @exitcode 0 The paths were written.
# @exitcode 1 No command or application has the name.
# @exitcode 64 The argument count is not one or the argument is empty.
# @exitcode 66 The path does not exist.
# @exitcode 69 readlink is unavailable.
# @example
#   mac.security.full-disk-access.target-paths python3.12
#   mac.security.full-disk-access.target-paths Terminal
mac.security.full-disk-access.target-paths() {
  [[ "$#" -eq 1 && -n "$1" && "$1" != *$'\n'* ]] || { _arg.invalid; return 64; }
  local target='' directory='' bundle=''
  if [[ "$1" == */* ]]; then
    target="$1"
  elif ! target="$(type -P -- "$1")"; then
    target=''
    for directory in /Applications /Applications/Utilities /System/Applications \
      /System/Applications/Utilities "${HOME}/Applications"; do
      if [[ -d "${directory}/${1%.app}.app" ]]; then
        target="${directory}/${1%.app}.app"
        break
      fi
    done
    [[ -n "${target}" ]] || return 1
  fi
  [[ -e "${target}" ]] || return 66
  shell.command.require readlink || return "$?"
  target="$(readlink -f -- "${target}")" || return 66

  case "${target}" in
    *.app/*)
      target="${target%%.app/*}.app"
      ;;
    */Python.framework/Versions/*/bin/*)
      bundle="${target%/bin/*}/Resources/Python.app"
      [[ -d "${bundle}" ]] || bundle=''
      ;;
  esac
  printf '%s\n' "${target}"
  [[ -z "${bundle}" ]] || printf '%s\n' "${bundle}"
}

# @description Test whether a program has an ad hoc code signature.
# @internal
_mac.security.full-disk-access.is-ad-hoc-signed() {
  [[ "$#" -eq 1 ]] || return 64
  command -v codesign >/dev/null 2>&1 || return 1
  local details=''
  details="$(codesign -dv "$1" 2>&1)" || return 1
  [[ $'\n'"${details}" == *$'\nSignature=adhoc'* ]]
}

# @description Tell which programs need Full Disk Access in System Settings.
#
# @noargs
# @stderr The programs to add in Privacy & Security.
# @exitcode 0 The hint was written.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @example
#   mac.security.full-disk-access.show-hint
mac.security.full-disk-access.show-hint() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _console.write-error 'Enable Full Disk Access for Visual Studio Code and Terminal in Privacy & Security.'
}

# @description Open Full Disk Access in System Settings and show the programs to add in Finder.
#
# macOS grants Full Disk Access only through System Settings, so the function
# opens the list and reveals each program for dragging into it. A program with
# an ad hoc signature, such as a Homebrew build, loses the access when an
# update replaces it, which the function reports.
#
# @arg $@ string Optional command names, paths, or application names.
# @stderr Each program to add and a note for each ad hoc signed program.
# @exitcode 0 System Settings opened.
# @exitcode 1 No command or application has one of the names.
# @exitcode 64 An argument is empty.
# @exitcode 66 A path does not exist.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of open.
# @example
#   mac.security.full-disk-access.open python3.12 Terminal
mac.security.full-disk-access.open() {
  _package.require-platform darwin || return "$?"
  local name='' output='' path=''
  local paths=()
  for name in "$@"; do
    output="$(mac.security.full-disk-access.target-paths "${name}")" || return "$?"
    while IFS= read -r path; do
      paths+=("${path}")
    done <<<"${output}"
  done

  open 'x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles' || return "$?"
  for path in ${paths[@]+"${paths[@]}"}; do
    _console.write-error "Add to Full Disk Access: ${path}"
    if _mac.security.full-disk-access.is-ad-hoc-signed "${path}"; then
      _console.write-error "Ad hoc signed, so an update removes the access: ${path}"
    fi
    open -R "${path}" || return "$?"
  done
}

# @description Test whether the application that runs the current shell has Full Disk Access.
#
# macOS usually checks the application that started the shell, such as
# Terminal, so the result also applies to the programs the shell starts. The
# test opens the system privacy database, which only Full Disk Access permits.
#
# @noargs
# @exitcode 0 Full Disk Access is granted.
# @exitcode 1 Full Disk Access is not granted.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @example
#   mac.security.full-disk-access.is-granted || mac.security.full-disk-access.open Terminal
mac.security.full-disk-access.is-granted() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  { : <"$(_mac.security.full-disk-access.database)"; } 2>/dev/null
}

# @description Write the path of the privacy database that only Full Disk Access can open.
# @internal
_mac.security.full-disk-access.database() { printf '%s\n' '/Library/Application Support/com.apple.TCC/TCC.db'; }

# @description Write the application name of the terminal that runs the current shell, for Full Disk Access.
# @internal
_mac.security.full-disk-access.terminal-name() {
  case "${TERM_PROGRAM:-}" in
    Apple_Terminal) printf '%s\n' Terminal ;;
    iTerm.app) printf '%s\n' iTerm ;;
    vscode) printf '%s\n' 'Visual Studio Code' ;;
    *) return 1 ;;
  esac
}

# @description Make sure the terminal has Full Disk Access, and stop with a guide when it does not.
#
# macOS applies Full Disk Access to a terminal only after the terminal quits
# and opens again. Without the access, the function opens Full Disk Access in
# System Settings with the terminal application revealed in Finder, asks the
# user to turn it on, reopen the terminal, and run the command again, and
# fails without waiting.
#
# @noargs
# @stderr What to turn on, and that the terminal must reopen.
# @exitcode 0 The terminal has Full Disk Access.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode 77 Full Disk Access is missing; System Settings was opened for it.
# @exitcode other The status of open.
# @example
#   mac.security.full-disk-access.require
mac.security.full-disk-access.require() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  mac.security.full-disk-access.is-granted && return 0
  local terminal='' targets=()
  if terminal="$(_mac.security.full-disk-access.terminal-name)"; then
    targets=("${terminal}")
  else
    terminal='the terminal app'
  fi
  mac.security.full-disk-access.open ${targets[@]+"${targets[@]}"} || return "$?"
  _console.write-error "Turn on Full Disk Access for ${terminal} in System Settings. It applies only after ${terminal} quits and opens again; a new window is not enough. Choose Quit & Reopen when macOS offers it, or quit ${terminal} with Command-Q and open it again, then run the command again."
  return 77
}

# @description Ask macOS to allow applications from anywhere and open Privacy & Security.
#
# Recent macOS releases apply spctl --master-disable only after the user
# selects "Allow applications from anywhere" in System Settings, so a refusal
# from spctl is not a failure. spctl then opens System Settings itself, so the
# function opens Privacy & Security only when spctl did not, which would
# otherwise show a second window. When System Settings was already running,
# the function opens Privacy & Security in it. The settings URL needs the
# .extension suffix; without it, System Settings opens General in a new window.
#
# @noargs
# @stderr The step to take in System Settings.
# @exitcode 0 System Settings shows Privacy & Security.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of open.
# @example
#   mac.security.gatekeeper.disable
mac.security.gatekeeper.disable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  local running_before=0 attempt=0
  _mac.system-settings.is-running && running_before=1
  # spctl writes that System Settings must confirm the change; the guide below says so instead.
  shell.command.run-as-root spctl --master-disable >/dev/null 2>&1 || true
  _console.write-error 'Select "Allow applications from anywhere" in Privacy & Security.'
  if [[ "${running_before}" -eq 0 ]]; then
    # spctl opens System Settings in the background, so it is given a few seconds.
    while ((attempt < 6)); do
      _mac.system-settings.is-running && return 0
      sleep 0.5
      attempt=$((attempt + 1))
    done
  fi
  open 'x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension'
}

# @description Test whether System Settings is running.
# @internal
_mac.system-settings.is-running() { pgrep -xq 'System Settings'; }

# @description Delete a preference so that macOS uses its default, succeeding when it is not set.
# @internal
_mac.defaults.delete() {
  [[ "$#" -eq 2 ]] || return 64
  defaults read "$1" "$2" >/dev/null 2>&1 || return 0
  defaults delete "$1" "$2"
}

# @description Require enabled or disabled.
# @internal
_mac.animation.require-state() {
  [[ "$#" -eq 1 && ( "$1" == enabled || "$1" == disabled ) ]]
}

# @description Require a non-negative decimal number of seconds, or default.
# @internal
_mac.animation.require-seconds() {
  [[ "$#" -eq 1 ]] || return 64
  [[ "$1" == default ]] || _mac.pointer.require-non-negative-decimal "$1"
}

# @description Write the reason when macOS refused a preference and point to System Settings.
# @internal
_mac.animation.write-refused() {
  [[ "$#" -eq 1 ]] || return 64
  _console.write-error "macOS refused the setting; give Full Disk Access to this terminal app, or change it in System Settings > $1."
}

# @description Reduce motion across macOS, or stop reducing it.
#
# With on, Mission Control, full screen, Spaces, and notifications fade instead
# of zooming and sliding, and apps and web pages see prefers-reduced-motion.
# macOS lets only apps with Full Disk Access write this setting, so without it
# the function explains where to change it instead.
#
# @arg $1 string Optional on or off. Defaults to off, which keeps the motion.
# @stderr Where to change the setting when macOS refuses it.
# @exitcode 0 The setting was written.
# @exitcode 64 The argument count is invalid or the value is not on or off.
# @exitcode 69 The system is not macOS.
# @exitcode 77 macOS refused the setting, as without Full Disk Access.
# @example
#   mac.animation.reduce on
#   mac.animation.reduce
mac.animation.reduce() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local value="${1:-off}" reduce=''
  case "${value}" in
    on) reduce=true ;;
    off) reduce=false ;;
    *) _arg.invalid; return 64 ;;
  esac
  _package.require-platform darwin || return "$?"
  if ! defaults write com.apple.universalaccess reduceMotion -bool "${reduce}" 2>/dev/null; then
    _mac.animation.write-refused 'Accessibility > Display > Reduce motion'
    return 77
  fi
}

# @description Turn the window animations on or off.
#
# disabled stops the zoom of new windows, sheets, and dialogs, and the slide
# of the toolbar and menu bar in full screen; enabled returns both to the macOS
# default. Apps apply the change when they open again.
#
# @arg $1 string Optional enabled or disabled. Defaults to disabled.
# @exitcode 0 The settings were written.
# @exitcode 64 The argument count is invalid or the value is not enabled or disabled.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.animation.set-window
#   mac.animation.set-window enabled
mac.animation.set-window() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local state="${1:-disabled}"
  _mac.animation.require-state "${state}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  if [[ "${state}" == enabled ]]; then
    _mac.defaults.delete NSGlobalDomain NSAutomaticWindowAnimationsEnabled || return "$?"
    _mac.defaults.delete NSGlobalDomain NSToolbarFullScreenAnimationDuration
  else
    defaults write NSGlobalDomain NSAutomaticWindowAnimationsEnabled -bool false || return "$?"
    defaults write NSGlobalDomain NSToolbarFullScreenAnimationDuration -float 0
  fi
}

# @description Set how long windows and sheets take to resize.
#
# default returns to the macOS default of about 0.2 seconds. Apps apply the
# change when they open again.
#
# @arg $1 string Optional seconds, or default. Defaults to 0.001.
# @exitcode 0 The setting was written.
# @exitcode 64 The argument count is invalid or the value is neither a non-negative decimal nor default.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.animation.set-window-resize-time
#   mac.animation.set-window-resize-time 0.1
#   mac.animation.set-window-resize-time default
mac.animation.set-window-resize-time() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local seconds="${1:-0.001}"
  _mac.animation.require-seconds "${seconds}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  if [[ "${seconds}" == default ]]; then
    _mac.defaults.delete NSGlobalDomain NSWindowResizeTime
  else
    defaults write NSGlobalDomain NSWindowResizeTime -float "${seconds}"
  fi
}

# @description Turn the smooth scrolling of Page Down, Space, and scroll bar clicks on or off.
#
# Momentum scrolling on the trackpad is separate; see mac.pointer.set-momentum-scrolling.
# Apps apply the change when they open again.
#
# @arg $1 string Optional enabled or disabled. Defaults to disabled.
# @exitcode 0 The setting was written.
# @exitcode 64 The argument count is invalid or the value is not enabled or disabled.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.animation.set-scroll
#   mac.animation.set-scroll enabled
mac.animation.set-scroll() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local state="${1:-disabled}"
  _mac.animation.require-state "${state}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  if [[ "${state}" == enabled ]]; then
    _mac.defaults.delete NSGlobalDomain NSScrollAnimationEnabled
  else
    defaults write NSGlobalDomain NSScrollAnimationEnabled -bool false
  fi
}

# @description Turn the zoom of Quick Look previews on or off.
#
# @arg $1 string Optional enabled or disabled. Defaults to disabled.
# @exitcode 0 The setting was written.
# @exitcode 64 The argument count is invalid or the value is not enabled or disabled.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.animation.set-quick-look
#   mac.animation.set-quick-look enabled
mac.animation.set-quick-look() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local state="${1:-disabled}"
  _mac.animation.require-state "${state}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  if [[ "${state}" == enabled ]]; then
    _mac.defaults.delete NSGlobalDomain QLPanelAnimationDuration
  else
    defaults write NSGlobalDomain QLPanelAnimationDuration -float 0
  fi
}

# @description Turn the bounce of Dock icons on or off while apps launch.
#
# The Dock restarts to apply the change.
#
# @arg $1 string Optional enabled or disabled. Defaults to disabled.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is not enabled or disabled.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.animation.set-dock-launch
#   mac.animation.set-dock-launch enabled
mac.animation.set-dock-launch() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local state="${1:-disabled}"
  _mac.animation.require-state "${state}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  if [[ "${state}" == enabled ]]; then
    _mac.defaults.delete com.apple.dock launchanim || return "$?"
  else
    defaults write com.apple.dock launchanim -bool false || return "$?"
  fi
  _mac.dock.restart
}

# @description Set how long Mission Control takes to open and close.
#
# Switching Spaces still slides; mac.animation.reduce turns it into a fade.
# The Dock restarts to apply the change.
#
# @arg $1 string Optional seconds, or default. Defaults to 0.
# @exitcode 0 The setting was applied.
# @exitcode 64 The argument count is invalid or the value is neither a non-negative decimal nor default.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.animation.set-mission-control-duration
#   mac.animation.set-mission-control-duration 0.1
#   mac.animation.set-mission-control-duration default
mac.animation.set-mission-control-duration() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local seconds="${1:-0}"
  _mac.animation.require-seconds "${seconds}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  if [[ "${seconds}" == default ]]; then
    _mac.defaults.delete com.apple.dock expose-animation-duration || return "$?"
  else
    defaults write com.apple.dock expose-animation-duration -float "${seconds}" || return "$?"
  fi
  _mac.dock.restart
}

# @description Turn the Finder animations on or off.
#
# disabled stops the animations of Finder windows, such as Get Info, and the
# slide of new columns in column view; enabled returns both to the macOS
# default. Finder restarts to apply the change.
#
# @arg $1 string Optional enabled or disabled. Defaults to disabled.
# @exitcode 0 The settings were applied.
# @exitcode 64 The argument count is invalid or the value is not enabled or disabled.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of defaults.
# @example
#   mac.animation.set-finder
#   mac.animation.set-finder enabled
mac.animation.set-finder() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local state="${1:-disabled}"
  _mac.animation.require-state "${state}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  if [[ "${state}" == enabled ]]; then
    _mac.defaults.delete com.apple.finder DisableAllAnimations || return "$?"
    _mac.defaults.delete NSGlobalDomain NSBrowserColumnAnimationSpeedMultiplier || return "$?"
  else
    defaults write com.apple.finder DisableAllAnimations -bool true || return "$?"
    defaults write NSGlobalDomain NSBrowserColumnAnimationSpeedMultiplier -float 0 || return "$?"
  fi
  _mac.finder.restart
}

# @description Turn the reply and send animations of Mail on or off.
#
# Mail reads the setting when it opens again. Mail keeps its settings in a
# protected container, so without Full Disk Access macOS may refuse the change
# or Mail may not read it.
#
# @arg $1 string Optional enabled or disabled. Defaults to disabled.
# @stderr Where to change the setting when macOS refuses it.
# @exitcode 0 The settings were written.
# @exitcode 64 The argument count is invalid or the value is not enabled or disabled.
# @exitcode 69 The system is not macOS.
# @exitcode 77 macOS refused the setting, as without Full Disk Access.
# @example
#   mac.animation.set-mail
#   mac.animation.set-mail enabled
mac.animation.set-mail() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local state="${1:-disabled}" key=''
  _mac.animation.require-state "${state}" || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  for key in DisableReplyAnimations DisableSendAnimations; do
    if [[ "${state}" == enabled ]]; then
      _mac.defaults.delete com.apple.mail "${key}" 2>/dev/null && continue
    else
      defaults write com.apple.mail "${key}" -bool true 2>/dev/null && continue
    fi
    _console.write-error 'macOS refused the Mail setting; give Full Disk Access to this terminal app and run this again.'
    return 77
  done
}

# @description Apply the macOS settings and install Homebrew and Python, stopping at the first failure.
#
# The Command Line Tools are installed first from Software Update. When
# Software Update offers none for this macOS version, the setup stops before
# changing anything, opens the Software Update pane of System Settings, and
# asks to update macOS. sudo is then made passwordless for the current user
# and stays so after the setup. The setup registers ~/.env and writes the
# shell startup settings. Before installing Homebrew, the setup exports the
# system keychains' trusted CA certificates to ~/corp-ca.pem and sets that
# file as curl's CA bundle. Homebrew is told to install casks without
# quarantine and without asking for confirmation, installed, updated, and
# upgraded. wget is installed if missing, and Python is installed. Neither the Homebrew installer nor brew
# waits for Return or y.
# The host name is set from HOST_NAME or the terminal, where Enter keeps it,
# and Git is configured next, with .DS_Store, xcuserdata/, and DerivedData/
# in the global ignore file. Automatic system sleep and the automatic
# installation of macOS updates are turned off; the keyboard, Windows-like
# Japanese input keys, Dock, trackpad,
# pointer and scrolling speed, display, menu bar Sound, Finder, Finder menu
# shortcuts and Terminal tab bar settings follow. The bundled applications and the quarantine
# attributes below /Applications are then removed. Before the animations are
# turned off, the setup makes sure the terminal has Full Disk Access, which
# Mail needs: without it, the setup opens the setting and
# stops, because the terminal must be reopened. Gatekeeper is then disabled, and
# the Shortcuts app opens with the keyboard shortcuts to create.
# mac.setup-external installs the other applications and tools. Natural
# scrolling stays unchanged; the setup ends with a hint on the functions that
# turn it off or on. The setup stops at the first failed step; after fixing the
# cause, run it again, and the steps that already succeeded are repeated
# without duplicating settings.
#
# @noargs
# @stderr The failed step, System Settings steps, the keyboard shortcuts to create, and after every step succeeded, the natural scrolling hint and the HHKB hint.
# @exitcode 0 Every step succeeded.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of the first step that failed.
# @example
#   HOST_NAME=Workstation-01 GIT_EMAIL=alice@example.com GIT_USERNAME='Alice Example' mac.setup
mac.setup() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  # Homebrew and Git need the tools, and an outdated macOS is found before any change.
  _shell.command.run-step xcode.command-line-tools.install || return "$?"
  _shell.command.run-step security.sudo.passwordless.enable || return "$?"
  file.ensure "${HOME}/.env" 0600 || return "$?"
  _shell.command.run-step env.dotenv.register "${HOME}/.env" || return "$?"
  _shell.command.run-step shell.zsh.enable-interactive-comments || return "$?"
  _shell.command.run-step dir.ensure "${HOME}/.local/bin" || return "$?"
  _shell.command.run-step env.add-path "${HOME}/.local/bin" || return "$?"
  _shell.command.run-step shell.completion.enable-ignore-case || return "$?"
  _shell.command.run-step security.certificate.configure-curl || return "$?"
  _shell.command.run-step mac.homebrew.cask.disable-quarantine || return "$?"
  _shell.command.run-step mac.homebrew.disable-ask || return "$?"
  _shell.command.run-step mac.homebrew.install || return "$?"
  _shell.command.run-step mac.homebrew.update || return "$?"
  _shell.command.run-step mac.homebrew.upgrade || return "$?"
  if ! shell.command.exists wget; then
    _shell.command.run-step net.wget.install || return "$?"
  fi
  _shell.command.run-step python.install || return "$?"
  _shell.command.run-step system.set-host-name || return "$?"
  _shell.command.run-step git.config.setup || return "$?"
  _shell.command.run-step git.config.use-osx-keychain || return "$?"
  _shell.command.run-step git.global-ignore.add .DS_Store xcuserdata/ DerivedData/ || return "$?"
  _shell.command.run-step mac.power.wake-on-lan.enable || return "$?"
  _shell.command.run-step mac.power.sleep.disable || return "$?"
  _shell.command.run-step mac.system.software-update.disable-automatic-install || return "$?"
  _shell.command.run-step mac.keyboard.use-function-keys || return "$?"
  _shell.command.run-step mac.keyboard.disable-option-t || return "$?"
  _shell.command.run-step mac.keyboard.set-repeat || return "$?"
  _shell.command.run-step mac.keyboard.set-globe-key || return "$?"
  _shell.command.run-step mac.keyboard.use-windows-keys || return "$?"
  _shell.command.run-step mac.dock.set-autohide-instant || return "$?"
  _shell.command.run-step mac.pointer.smart-zoom.disable || return "$?"
  _shell.command.run-step mac.pointer.tap-to-click.enable || return "$?"
  _shell.command.run-step mac.pointer.set-tracking-speed || return "$?"
  _shell.command.run-step mac.pointer.set-scrolling-speed || return "$?"
  _shell.command.run-step display.set-mode || return "$?"
  _shell.command.run-step mac.menu-bar.show-sound || return "$?"
  _shell.command.run-step mac.dock.hide-recent-applications || return "$?"
  _shell.command.run-step mac.dock.set-minimize-effect || return "$?"
  _shell.command.run-step mac.dock.set-position || return "$?"
  _shell.command.run-step mac.finder.set-show-hidden-files || return "$?"
  _shell.command.run-step mac.finder.set-show-extensions || return "$?"
  _shell.command.run-step mac.finder.set-show-path-in-title || return "$?"
  _shell.command.run-step mac.finder.set-show-tab-bar || return "$?"
  _shell.command.run-step mac.finder.set-show-sidebar-tags || return "$?"
  _shell.command.run-step mac.finder.set-show-path-bar || return "$?"
  _shell.command.run-step mac.finder.set-show-status-bar || return "$?"
  _shell.command.run-step mac.finder.set-folders-first || return "$?"
  _shell.command.run-step mac.finder.set-search-scope || return "$?"
  _shell.command.run-step mac.finder.set-view-style || return "$?"
  _shell.command.run-step mac.finder.set-network-ds-store || return "$?"
  _shell.command.run-step mac.finder.set-usb-ds-store || return "$?"
  _shell.command.run-step mac.finder.set-extension-change-warning || return "$?"
  _shell.command.run-step mac.finder.set-open-shortcut || return "$?"
  _shell.command.run-step mac.finder.set-trash-shortcut || return "$?"
  _shell.command.run-step mac.finder.set-back-forward-shortcuts || return "$?"
  _shell.command.run-step mac.app.terminal.set-show-tab-bar || return "$?"
  _shell.command.run-step mac.app.remove-bundled || return "$?"
  _shell.command.run-step mac.security.quarantine.remove || return "$?"
  _shell.command.run-step mac.security.full-disk-access.show-hint || return "$?"
  # The Mail animations need Full Disk Access, so it is guided before the animations.
  _shell.command.run-step mac.security.full-disk-access.require || return "$?"
  _shell.command.run-step mac.animation.set-window || return "$?"
  _shell.command.run-step mac.animation.set-window-resize-time || return "$?"
  _shell.command.run-step mac.animation.set-scroll || return "$?"
  _shell.command.run-step mac.animation.set-quick-look || return "$?"
  _shell.command.run-step mac.animation.set-dock-launch || return "$?"
  _shell.command.run-step mac.animation.set-mission-control-duration || return "$?"
  _shell.command.run-step mac.animation.set-finder || return "$?"
  _shell.command.run-step mac.animation.set-mail || return "$?"
  _shell.command.run-step mac.security.gatekeeper.disable || return "$?"
  _shell.command.run-step mac.keyboard.add-shortcut || return "$?"
  _console.write-error 'Natural scrolling is unchanged: run mac.pointer.natural-scrolling.disable to turn it off, or mac.pointer.natural-scrolling.enable to turn it on.'
  _console.write-error 'HHKB with yuusakuri/qmk_firmware: run mac.setup-hhkb for the window keys.'
}

# @description Set the macOS keys for the HHKB with yuusakuri/qmk_firmware, stopping at the first failure.
#
# The window keys that the macOS layer of the firmware sends are assigned:
# Right Control + Fn + ; ' [ / place the front window on the left or right half,
# fill the screen with it, and return it to its previous size through Control +
# Option + Command and the arrows, and F11 enters and exits full screen. Control
# and the arrows keep the macOS defaults, which Right Control + Command + Fn + ;
# ' [ / send. The keys apply to every keyboard of the Mac, so the built-in
# keyboard uses them too; mac.setup leaves them out for a Mac without the HHKB.
# Applications opened before the setup get the keys when they open again. The
# setup stops at the first failed step; after fixing the cause, run it again.
#
# @noargs
# @stderr The failed step, and after every step succeeded, the HHKB layer keys and a note to reopen applications.
# @exitcode 0 Every step succeeded.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of the first step that failed.
# @example
#   mac.setup-hhkb
mac.setup-hhkb() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _shell.command.run-step mac.window.set-tiling-shortcuts || return "$?"
  _shell.command.run-step mac.window.set-full-screen-shortcut || return "$?"
  _console.write-error 'Open the applications again to use the new keys.'
  _console.write-error 'HHKB with yuusakuri/qmk_firmware: press Fn + E for the macOS layer, or Fn + W for the Windows/Linux layer.'
}

# @description Install Xcode and the external applications and tools on macOS, stopping at the first failure.
#
# Run mac.setup first, which installs Homebrew. sudo is made passwordless for
# the current user and stays so after the setup, and the editor of Bash and
# Zsh becomes code --wait. The App Store page of Xcode opens when Xcode is
# missing. The formulae, Node.js, a JDK, Ruby, Colima, Docker, Rancher
# Desktop, Go, Rust (rustup and the stable toolchain), the casks, VS Code,
# Android Studio, the Android SDK with its tools, the Emulator, and the newest
# SDK Platform, Flutter, OpenCode, Claude Code, Codex, Claude Desktop, the
# ChatGPT app, QMK, the Supabase CLI, Graphviz, PlantUML, UTM, Wireshark,
# the Samba client, and Chromium follow, each as its own step. Google Japanese Input is set so that Space types a
# half-width space and F10 cycles the case of half-width letters as on
# Windows, and it is enabled as an input source from the next login. Without Hypervisor.framework, as in a virtual machine
# without nested virtualization, Colima and the Docker CLI are installed but
# not started, and the setup continues. The quarantine attributes of the applications are
# removed again, the VS Code Extensions view opens, and VS Code, IINA,
# PicView (the images that Preview opens), and Keka (RAR, 7-Zip, LHA, and ZIPX) become the
# default applications. xcode.install runs last, because
# Xcode may still be downloading: it waits for Enter until Xcode is
# installed, selects it with xcode-select, accepts its license, and runs its
# first launch. The iOS Simulator runtime follows when none is installed. The
# setup stops at the first failed step; after fixing the cause, run it again.
#
# @noargs
# @stderr The failed step, what to do in the App Store, a note when Colima cannot start, and what to do while Xcode is missing.
# @exitcode 0 Every step succeeded.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of the first step that failed.
# @example
#   mac.setup-external
mac.setup-external() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _shell.command.run-step security.sudo.passwordless.enable || return "$?"
  # Zsh is the default macOS shell, so the editor also goes into .zshrc.
  _shell.command.run-step shell.editor.set-default 'code --wait' bash,zsh || return "$?"
  # Xcode downloads from the App Store while the other steps run.
  _shell.command.run-step _xcode.app-store.open || return "$?"
  _shell.command.run-step sqlite.install || return "$?"
  _shell.command.run-step postgresql.install || return "$?"
  _shell.command.run-step rust.install || return "$?"
  _shell.command.run-step ffmpeg.install || return "$?"
  _shell.command.run-step node.pnpm.install || return "$?"
  _shell.command.run-step dir.tree.install || return "$?"
  _shell.command.run-step file.ripgrep.install || return "$?"
  _shell.command.run-step path.fd.install || return "$?"
  _shell.command.run-step gh.install || return "$?"
  _shell.command.run-step shell.shellcheck.install || return "$?"
  _shell.command.run-step shell.shfmt.install || return "$?"
  _shell.command.run-step mac.font.udev-gothic.install || return "$?"
  _shell.command.run-step python.pipx.install || return "$?"
  _shell.command.run-step node.install || return "$?"
  _shell.command.run-step jdk.install || return "$?"
  _shell.command.run-step ruby.install || return "$?"
  _shell.command.run-step go.install || return "$?"
  if _mac.hypervisor.is-available; then
    _shell.command.run-step docker.colima.install || return "$?"
    _shell.command.run-step docker.install || return "$?"
  else
    # The Colima VM cannot boot without Hypervisor.framework, and docker.install
    # needs a running engine, so both are only installed here.
    _shell.command.run-step docker.colima.install --no-start || return "$?"
    _console.write-error 'Colima and Docker are installed but not started: Hypervisor.framework is unavailable.'
  fi
  _shell.command.run-step docker.rancher-desktop.install || return "$?"
  _shell.command.run-step chrome.install || return "$?"
  _shell.command.run-step chromium.install || return "$?"
  _shell.command.run-step brave.install || return "$?"
  _shell.command.run-step firefox.install || return "$?"
  _shell.command.run-step obs.install || return "$?"
  _shell.command.run-step zoom.install || return "$?"
  _shell.command.run-step webex.install || return "$?"
  _shell.command.run-step vscode.install || return "$?"
  _shell.command.run-step android.studio.install || return "$?"
  _android.setup-sdk || return "$?"
  _shell.command.run-step flutter.install || return "$?"
  _shell.command.run-step git.sourcetree.install || return "$?"
  _shell.command.run-step thunderbird.install || return "$?"
  _shell.command.run-step discord.install || return "$?"
  _shell.command.run-step google-drive.install || return "$?"
  _shell.command.run-step dropbox.install || return "$?"
  _shell.command.run-step megasync.install || return "$?"
  _shell.command.run-step onedrive.install || return "$?"
  _shell.command.run-step gimp.install || return "$?"
  _shell.command.run-step adobe-acrobat-reader.install || return "$?"
  _shell.command.run-step iina.install || return "$?"
  _shell.command.run-step picview.install || return "$?"
  _shell.command.run-step keka.install || return "$?"
  _shell.command.run-step keyboard.karabiner-elements.install || return "$?"
  _shell.command.run-step keyboard.google-japanese-input.install || return "$?"
  _shell.command.run-step keyboard.google-japanese-input.set-half-width-space || return "$?"
  _shell.command.run-step keyboard.google-japanese-input.use-windows-keys || return "$?"
  _shell.command.run-step keyboard.google-japanese-input.enable || return "$?"
  _shell.command.run-step marta.install || return "$?"
  _shell.command.run-step antigravity.install || return "$?"
  _shell.command.run-step antigravity.ide.install || return "$?"
  _shell.command.run-step opencode.install || return "$?"
  _shell.command.run-step claude-code.install || return "$?"
  _shell.command.run-step codex.install || return "$?"
  _shell.command.run-step claude-desktop.install || return "$?"
  _shell.command.run-step chatgpt.install || return "$?"
  _shell.command.run-step qmk.toolbox.install || return "$?"
  _shell.command.run-step qmk.cli.install || return "$?"
  _shell.command.run-step supabase.install || return "$?"
  _shell.command.run-step graphviz.install || return "$?"
  _shell.command.run-step plantuml.install || return "$?"
  _shell.command.run-step utm.install || return "$?"
  _shell.command.run-step wireshark.install || return "$?"
  _shell.command.run-step samba.client.install || return "$?"
  # The applications installed above can carry the quarantine attribute.
  _shell.command.run-step mac.security.quarantine.remove || return "$?"
  _shell.command.run-step vscode.show-extensions || return "$?"
  _shell.command.run-step vscode.set-default-app || return "$?"
  _shell.command.run-step iina.set-default-app || return "$?"
  _shell.command.run-step picview.set-default-app || return "$?"
  _shell.command.run-step keka.set-default-app || return "$?"
  # Xcode may still be downloading from the App Store, so it is prepared last.
  _shell.command.run-step xcode.install || return "$?"
  _shell.command.run-step ios.simulator.install
}

# @description Test whether this Mac provides Hypervisor.framework for virtual machines.
# @internal
_mac.hypervisor.is-available() {
  [[ "$#" -eq 0 ]] || return 64
  [[ "$(sysctl -n kern.hv_support 2>/dev/null)" == 1 ]]
}

# @description Run the Launch Services script that reads or sets default applications.
#
# A type that starts with a dot or contains no dot is a file name extension;
# any other type is a uniform type identifier. Extensions are turned into
# their preferred identifier as duti does. The output has one line per
# skipped or failed type, or the bundle identifier for get.
# @internal
_mac.app.default.launch-services() {
  [[ "$#" -ge 2 ]] || return 64
  _package.require-platform darwin || return "$?"
  shell.command.require osascript || return "$?"
  # shellcheck disable=SC2016
  osascript -l JavaScript -e '
function object(ref) {
  var value = ObjC.castRefToObject(ref);
  return value === undefined || value === null || value.isNil() ? null : value;
}
function identifier(type) {
  var extension = type.charAt(0) === "." ? type.slice(1) : type.indexOf(".") < 0 ? type : null, id = null;
  if (extension === null) return type;
  id = object($.UTTypeCreatePreferredIdentifierForTag($.kUTTagClassFilenameExtension, $(extension), null));
  return id === null ? "" : id.js;
}
function declared(id) {
  return id !== "" && id.indexOf("dyn.") !== 0 && object($.UTTypeCopyDeclaration($(id))) !== null;
}
function run(argv) {
  ObjC.import("CoreServices");
  var lines = [], id = "", handler = null, status = 0, i = 0;
  if (argv[0] === "get") {
    id = identifier(argv[1]);
    handler = id === "" ? null : object($.LSCopyDefaultRoleHandlerForContentType($(id), $.kLSRolesAll));
    return handler === null ? "" : handler.js;
  }
  for (i = 2; i < argv.length; i++) {
    id = identifier(argv[i]);
    if (!declared(id)) {
      lines.push("skipped\t" + argv[i]);
      continue;
    }
    status = $.LSSetDefaultRoleHandlerForContentType($(id), $.kLSRolesAll, $(argv[1]));
    if (status !== 0) {
      lines.push("failed\t" + argv[i] + "\t" + status);
      break;
    }
  }
  return lines.join("\n");
}' "$@"
}

# @description Make an application the default for file types on macOS, without duti.
#
# Launch Services is called through osascript, as duti does. Each type is a
# file name extension, with or without the leading dot, or a uniform type
# identifier such as public.json; a type with a dot inside, such as
# public.json, is an identifier. The application opens files in every role.
# Types that this macOS does not declare, such as an extension that no
# installed application claims, are reported and skipped. The first type that
# Launch Services refuses stops the call.
#
# @arg $1 string Bundle identifier of the application, such as com.microsoft.VSCode.
# @arg $@ string File name extensions or uniform type identifiers.
# @stderr Each skipped type, and the type that Launch Services refused.
# @exitcode 0 The application opens every declared type.
# @exitcode 1 Launch Services refused a type.
# @exitcode 64 Fewer than two arguments were given, or an argument is empty.
# @exitcode 69 The system is not macOS or osascript is unavailable.
# @exitcode other The status of osascript.
# @example
#   mac.app.default.set com.microsoft.VSCode .md public.json
mac.app.default.set() {
  [[ "$#" -ge 2 ]] || { _arg.invalid; return 64; }
  local argument='' output='' line='' status=0
  for argument in "$@"; do
    [[ -n "${argument}" ]] || { _arg.invalid; return 64; }
  done
  output="$(_mac.app.default.launch-services set "$@")" || return "$?"
  while IFS=$'\t' read -r argument line status; do
    case "${argument}" in
      skipped) _console.write-error "Skipped ${line}, which this macOS does not declare as a file type." ;;
      failed)
        _console.write-error "Cannot make $1 the default for ${line}: Launch Services error ${status}."
        return 1
        ;;
    esac
  done <<<"${output}"
}

# @description Write the bundle identifier of the default application for a file type on macOS.
#
# The type is read like the types of mac.app.default.set.
#
# @arg $1 string A file name extension or a uniform type identifier.
# @stdout The bundle identifier, such as com.microsoft.VSCode.
# @exitcode 0 The identifier was written.
# @exitcode 1 No application is the default for the type.
# @exitcode 64 The argument count is wrong or the type is empty.
# @exitcode 69 The system is not macOS or osascript is unavailable.
# @exitcode other The status of osascript.
# @example
#   mac.app.default.get md
mac.app.default.get() {
  [[ "$#" -eq 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  local bundle=''
  bundle="$(_mac.app.default.launch-services get "$1")" || return "$?"
  [[ -n "${bundle}" ]] || return 1
  printf '%s\n' "${bundle}"
}

# @description Write the shortcuts that mac.keyboard.add-shortcut guides through, one per line.
#
# Each line holds the shortcut name, the action to add, and the key, separated
# by |, for example 'Lock Screen|Lock Screen|Control + L'. Add a line here to
# guide through a shortcut. The list is empty now: the HHKB firmware locks the
# screen instead.
# @internal
_mac.keyboard.shortcuts() {
  :
}

# @description Open the Shortcuts app and guide through the keyboard shortcuts to create.
#
# The shortcuts are created by hand, because macOS stores their keys in the
# Shortcuts database, which has no public interface. For each shortcut in the
# list, the steps name the action to add and the key to press; a shortcut that
# already exists with the same name is marked so that only its key is checked.
# With an empty list, nothing opens and nothing is written.
#
# @noargs
# @stderr The steps and the shortcuts to create, with their actions and keys.
# @exitcode 0 The Shortcuts app was opened, or the list is empty.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of open.
# @example
#   mac.keyboard.add-shortcut
mac.keyboard.add-shortcut() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  local list='' existing='' name='' action='' key='' note=''
  list="$(_mac.keyboard.shortcuts)" || return "$?"
  [[ -n "${list}" ]] || return 0
  # The list only marks existing shortcuts, so the guide still appears without it.
  existing="$(shortcuts list 2>/dev/null)" || existing=''
  open -b com.apple.shortcuts || return "$?"
  _console.write-error 'In Shortcuts, create each shortcut below:'
  _console.write-error '  1. Choose File > New Shortcut, search for the action, and add it.'
  _console.write-error '  2. Name the shortcut, open its details (i), choose Add Keyboard Shortcut, and press the key.'
  while IFS='|' read -r name action key; do
    note=''
    if grep -Fqx -- "${name}" <<<"${existing}"; then
      note=' (exists; check its key)'
    fi
    _console.write-error "  ${name}: action ${action}, key ${key}${note}"
  done <<<"${list}"
}

# @description Disable the Option+T key binding on macOS.
#
# @noargs
# @exitcode 0 Option+T no longer types a character.
# @exitcode 64 An argument was given.
# @exitcode 65 The existing DefaultKeyBinding.dict is not a valid property list.
# @exitcode 69 The system is not macOS, or plutil is unavailable.
# @exitcode 74 The property list could not be written.
# @example
#   mac.keyboard.disable-option-t
mac.keyboard.disable-option-t() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  mac.plist.set "${HOME}/Library/KeyBindings/DefaultKeyBinding.dict" '~t' 'noop:'
}

# @description Install Homebrew with the official installer when it is missing.
#
# The installer runs with NONINTERACTIVE=1, so it does not wait for Return.
# sudo is validated first and asks for a password only when one is needed.
# The new Zsh sessions read brew shellenv from .zshrc, and the current
# process finds brew on PATH afterwards. Homebrew lives in /opt/homebrew.
#
# @noargs
# @exitcode 0 Homebrew is installed.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode 74 The installer could not be downloaded.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of the official installer.
# @example
#   mac.homebrew.install
#   brew --version
mac.homebrew.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  command -v brew >/dev/null 2>&1 && return 0
  local prefix='' directory='' status=0
  prefix="$(_mac.homebrew.prefix)" || return "$?"
  if [[ ! -x "${prefix}/bin/brew" ]]; then
    directory="$(_package.temporary-directory)" || return "$?"
    _package.download https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh \
      "${directory}/install.sh" || status="$?"
    # The installer checks sudo with -n when noninteractive, so the credentials are cached first.
    [[ "${status}" -ne 0 ]] || shell.command.run-as-root true || status="$?"
    [[ "${status}" -ne 0 ]] || env -u INTERACTIVE NONINTERACTIVE=1 /bin/bash "${directory}/install.sh" ||
      status="$?"
    rm -rf -- "${directory}"
    [[ "${status}" -eq 0 ]] || return "${status}"
  fi

  [[ -x "${prefix}/bin/brew" ]] || return 69
  file.ensure "${HOME}/.zshrc" || return "$?"
  file.replace-text-or-append "${HOME}/.zshrc" '^.*brew shellenv.*$' \
    "eval \"\$(${prefix}/bin/brew shellenv)\"" || return "$?"
  case ":${PATH:-}:" in *":${prefix}/sbin:"*) ;; *) PATH="${prefix}/sbin${PATH:+:${PATH}}" ;; esac
  case ":${PATH:-}:" in *":${prefix}/bin:"*) ;; *) PATH="${prefix}/bin${PATH:+:${PATH}}" ;; esac
  export PATH
}

# @description Refresh the Homebrew package lists.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   mac.homebrew.update
mac.homebrew.update() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require brew || return "$?"
  brew update
}

# @description Upgrade the installed Homebrew packages.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   mac.homebrew.upgrade
mac.homebrew.upgrade() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require brew || return "$?"
  brew upgrade
}

# @description Write the Homebrew installation directory on Apple silicon.
# @internal
_mac.homebrew.prefix() {
  printf '/opt/homebrew\n'
}

# @description Install Homebrew casks without the quarantine attribute from now on.
#
# HOMEBREW_CASK_OPTS=--no-quarantine is written to the Bash and Zsh startup files
# and exported to the current process.
#
# @noargs
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode 74 A startup file could not be written.
# @example
#   mac.homebrew.cask.disable-quarantine
mac.homebrew.cask.disable-quarantine() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  env.set-variable HOMEBREW_CASK_OPTS --no-quarantine
}

# @description Let Homebrew install and upgrade without asking for confirmation from now on.
#
# Homebrew asks before brew install, reinstall, and upgrade by default.
# HOMEBREW_NO_ASK=1 is written to the Bash and Zsh startup files and exported
# to the current process.
#
# @noargs
# @exitcode 0 The setting was written.
# @exitcode 64 An argument was given.
# @exitcode 74 A startup file could not be written.
# @example
#   mac.homebrew.disable-ask
mac.homebrew.disable-ask() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  env.set-variable HOMEBREW_NO_ASK 1
}

# @description Set a string value for one top-level key in a macOS property list.
#
# The file is created as an empty dictionary when it does not exist or is
# empty, and is validated with plutil before and after the change. A file in
# the OpenStep format, which plutil can read but not write, is rewritten as XML.
#
# @arg $1 string Property list file. A symbolic link is refused.
# @arg $2 string Top-level key without a dot.
# @arg $3 string String value.
# @exitcode 0 The value was written.
# @exitcode 64 The arguments are invalid.
# @exitcode 65 The file is not a valid property list.
# @exitcode 66 The path is not a regular file.
# @exitcode 69 plutil is unavailable.
# @exitcode 74 The file could not be created or changed.
# @example
#   mac.plist.set "${HOME}/Library/Preferences/com.example.app.plist" Theme dark
mac.plist.set() {
  [[ "$#" -eq 3 && -n "$1" && -n "$2" && "$2" != *.* && ! -L "$1" ]] || { _arg.invalid; return 64; }
  shell.command.require plutil || return "$?"
  # An empty file holds no settings, so it is treated like a missing one.
  if [[ ! -e "$1" || ( -f "$1" && ! -s "$1" ) ]]; then
    mkdir -p -- "$(path.directory-name "$1")" || return 74
    file.write-text "$1" '<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict/>
</plist>
' || return "$?"
  fi
  [[ -f "$1" ]] || return 66
  plutil -lint -s "$1" || return 65
  if ! plutil -replace "$2" -string "$3" "$1" 2>/dev/null; then
    # Old DefaultKeyBinding.dict files use the OpenStep format, which plutil cannot write.
    plutil -convert xml1 "$1" && plutil -replace "$2" -string "$3" "$1" || return 74
  fi
  plutil -lint -s "$1" || return 65
}

# @description Install Rosetta when it is missing, accepting its license.
#
# A Mac that already runs x86_64 code succeeds without changes.
#
# @noargs
# @exitcode 0 Rosetta is installed or was already installed.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS or softwareupdate is unavailable.
# @exitcode other The status of softwareupdate.
# @example
#   mac.rosetta.install
mac.rosetta.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  [[ "$(system.operating-system)" == darwin ]] || return 69
  if /usr/bin/arch -x86_64 /usr/bin/true >/dev/null 2>&1; then
    return 0
  fi
  _docker.run-command softwareupdate --install-rosetta --agree-to-license
}

# @description Install UDEV Gothic with Homebrew on macOS.
#
# @arg $1 string Optional package version. Only the current Homebrew cask release is available.
# @exitcode 0 UDEV Gothic is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform, version, or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   mac.font.udev-gothic.install
mac.font.udev-gothic.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask font-udev-gothic "${1:-}"
}
