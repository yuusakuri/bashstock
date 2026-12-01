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

# @description Mock the macOS commands that sound.open-settings runs and log what they receive.
mock_macos_sound() {
  use_platform darwin
  OPEN_LOG="${BATS_TEST_TMPDIR}/open.log"
  : >"${OPEN_LOG}"
  system_profiler() {
    [ "$1" = SPAudioDataType ] || return 99
    [[ "${PROFILER_STATUS:-0}" -eq 0 ]] || return "${PROFILER_STATUS}"
    cat <<'TEXT'
Audio:

    Devices:

        Built-in Microphone:

          Default Input Device: Yes
          Input Channels: 1
          Transport: Built-in

        External Display:

          Default Output Device: Yes
          Default System Output Device: Yes
          Output Channels: 2
          Transport: DisplayPort

        Built-in Speakers:

          Output Channels: 2
          Transport: Built-in
TEXT
  }
  killall() { printf 'killall %s\n' "$*" >>"${OPEN_LOG}"; }
  sleep() { :; }
  open() { printf 'open %s\n' "$*" >>"${OPEN_LOG}"; }
}

@test "sound settings on macOS report the devices and open the requested section" {
  mock_macos_sound
  run --separate-stderr sound.open-settings output
  [ "${status}" -eq 0 ]
  [ "${stderr}" = 'bashstock: Output: External Display
bashstock: Input: Built-in Microphone
bashstock: Apps such as Zoom, Teams, and browsers choose their own devices; check their settings too.' ]
  [ "$(<"${OPEN_LOG}")" = 'killall System Settings
open x-apple.systempreferences:com.apple.Sound-Settings.extension?output' ]

  : >"${OPEN_LOG}"
  run sound.open-settings input
  [ "${status}" -eq 0 ]
  [ "$(tail -n 1 "${OPEN_LOG}")" = 'open x-apple.systempreferences:com.apple.Sound-Settings.extension?input' ]

  # Without an argument, the top of the Sound settings opens.
  : >"${OPEN_LOG}"
  run sound.open-settings
  [ "${status}" -eq 0 ]
  [ "$(tail -n 1 "${OPEN_LOG}")" = 'open x-apple.systempreferences:com.apple.Sound-Settings.extension' ]
}

@test "sound settings on macOS still open when the devices cannot be read" {
  mock_macos_sound
  PROFILER_STATUS=1
  run --separate-stderr sound.open-settings
  [ "${status}" -eq 0 ]
  [ "${stderr}" = 'bashstock: Apps such as Zoom, Teams, and browsers choose their own devices; check their settings too.' ]
  [ "$(tail -n 1 "${OPEN_LOG}")" = 'open x-apple.systempreferences:com.apple.Sound-Settings.extension' ]
}

@test "sound settings refuse other sections and unsupported systems without opening anything" {
  mock_macos_sound
  run sound.open-settings speakers
  [ "${status}" -eq 64 ]
  run sound.open-settings Output
  [ "${status}" -eq 64 ]
  run sound.open-settings output input
  [ "${status}" -eq 64 ]
  [ ! -s "${OPEN_LOG}" ]

  use_platform ubuntu
  command.require() { return 69; }
  run sound.open-settings
  [ "${status}" -eq 69 ]
  [ ! -s "${OPEN_LOG}" ]
}

@test "sound settings on GNOME report the PipeWire devices and open the Sound panel" {
  local platform=''
  for platform in ubuntu fedora; do
    use_platform "${platform}"
    PANEL_LOG="${BATS_TEST_TMPDIR}/panel.log"
    rm -f "${PANEL_LOG}"
    wpctl() {
      [ "$1" = inspect ] || return 99
      case "$2" in
        @DEFAULT_AUDIO_SINK@) printf '  * node.description = "USB Speakers"\n    node.name = "alsa_output.usb"\n' ;;
        @DEFAULT_AUDIO_SOURCE@) printf '  * node.description = "USB Microphone"\n' ;;
        *) return 98 ;;
      esac
    }
    gnome-control-center() { printf '%s\n' "$*" >"${PANEL_LOG}"; }
    run --separate-stderr sound.open-settings input
    [ "${status}" -eq 0 ]
    [ "${stderr}" = 'bashstock: Output: USB Speakers
bashstock: Input: USB Microphone
bashstock: Apps such as Zoom, Teams, and browsers choose their own devices; check their settings too.' ]
    # The panel runs in the background.
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      [ ! -s "${PANEL_LOG}" ] || break
      command sleep 0.1
    done
    [ "$(<"${PANEL_LOG}")" = sound ]
  done

  # Without wpctl, the panel still opens.
  unset -f wpctl
  # Hide an installed wpctl without changing the rest of PATH.
  command() {
    [[ "$*" != '-v wpctl' ]] || return 1
    builtin command "$@"
  }
  rm -f "${PANEL_LOG}"
  run --separate-stderr sound.open-settings
  [ "${status}" -eq 0 ]
  [ "${stderr}" = 'bashstock: Apps such as Zoom, Teams, and browsers choose their own devices; check their settings too.' ]
}

@test "menu bar Sound is always shown with the current and the earlier Control Center keys" {
  use_platform darwin
  DEFAULTS_LOG="${BATS_TEST_TMPDIR}/defaults.log"
  defaults() { printf 'defaults %s\n' "$*" >>"${DEFAULTS_LOG}"; }
  killall() { printf 'killall %s\n' "$*" >>"${DEFAULTS_LOG}"; }
  run mac.menu-bar.show-sound
  [ "${status}" -eq 0 ]
  [ "$(<"${DEFAULTS_LOG}")" = 'defaults write com.apple.controlcenter NSStatusItem VisibleCC Sound -bool true
defaults -currentHost write com.apple.controlcenter Sound -int 18
killall ControlCenter' ]

  : >"${DEFAULTS_LOG}"
  defaults() { printf 'defaults %s\n' "$*" >>"${DEFAULTS_LOG}"; return 74; }
  run mac.menu-bar.show-sound
  [ "${status}" -eq 74 ]
  [ "$(wc -l <"${DEFAULTS_LOG}" | tr -d ' ')" -eq 1 ]

  run mac.menu-bar.show-sound extra
  [ "${status}" -eq 64 ]
  use_platform ubuntu
  : >"${DEFAULTS_LOG}"
  run mac.menu-bar.show-sound
  [ "${status}" -eq 69 ]
  [ ! -s "${DEFAULTS_LOG}" ]
}
