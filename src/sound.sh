#!/usr/bin/env bash
# @file sound
# @brief Sound output and input settings.
# @description The sound settings of macOS and GNOME are opened after the current devices are reported.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Write the default output and input devices of macOS from system_profiler.
# @internal
_sound.devices.darwin() {
  command -v system_profiler >/dev/null 2>&1 || return 69
  # Device names are the lines that end with a colon above their properties.
  system_profiler SPAudioDataType 2>/dev/null | awk '
    /^ +[^ ].*:$/ { name = $0; sub(/^ +/, "", name); sub(/:$/, "", name); next }
    /^ +Default Output Device: Yes$/ { output = name }
    /^ +Default Input Device: Yes$/ { input = name }
    END {
      if (output != "") print "Output: " output
      if (input != "") print "Input: " input
    }
  '
}

# @description Write the description of one default PipeWire node from wpctl.
# @internal
_sound.pipewire.description() {
  wpctl inspect "$1" 2>/dev/null | awk -F' = ' '
    $1 ~ /node\.description$/ { value = $2; gsub(/^"|"$/, "", value); print value; exit }
  '
}

# @description Write the default output and input devices of PipeWire from wpctl.
# @internal
_sound.devices.pipewire() {
  command -v wpctl >/dev/null 2>&1 || return 69
  local output='' input=''
  output="$(_sound.pipewire.description @DEFAULT_AUDIO_SINK@)" || output=''
  input="$(_sound.pipewire.description @DEFAULT_AUDIO_SOURCE@)" || input=''
  [[ -z "${output}" ]] || printf 'Output: %s\n' "${output}"
  [[ -z "${input}" ]] || printf 'Input: %s\n' "${input}"
}

# @description Open the sound settings, after reporting the current output and input devices.
#
# The names of the default output and input devices are written first, with a
# reminder that applications such as Zoom, Teams, and browsers choose their own
# devices. On macOS, System Settings opens at the output or input section, or at
# the top of Sound without an argument; System Settings is restarted so that an
# open window does not stay on another page. On Ubuntu and Fedora, the GNOME
# Sound settings open; output and input are on the same page there. The settings
# still open when the devices cannot be read.
#
# @arg $1 string Optional section: output or input. Defaults to the top of the sound settings.
# @stderr The current output and input devices, and the reminder about application settings.
# @exitcode 0 The sound settings were opened.
# @exitcode 64 The argument is not output or input, or more than one was given.
# @exitcode 69 The system is not macOS, Ubuntu, or Fedora, or gnome-control-center is unavailable.
# @exitcode other The status of open.
# @example
#   sound.open-settings
#   sound.open-settings output
#   sound.open-settings input
sound.open-settings() {
  if [[ "$#" -gt 1 ]] || [[ "$#" -eq 1 && "$1" != output && "$1" != input ]]; then
    _arg.invalid
    return 64
  fi
  local platform='' devices='' line=''
  _package.require-platform darwin ubuntu fedora || return "$?"
  platform="$(_package.platform)" || return "$?"
  if [[ "${platform}" != darwin ]]; then
    shell.command.require gnome-control-center || return "$?"
  fi

  if [[ "${platform}" == darwin ]]; then
    devices="$(_sound.devices.darwin)" || devices=''
  else
    devices="$(_sound.devices.pipewire)" || devices=''
  fi
  while IFS= read -r line; do
    [[ -z "${line}" ]] || _console.write-error "${line}"
  done <<<"${devices}"
  _console.write-error 'Apps such as Zoom, Teams, and browsers choose their own devices; check their settings too.'

  if [[ "${platform}" == darwin ]]; then
    killall 'System Settings' >/dev/null 2>&1 || true
    sleep 1
    open "x-apple.systempreferences:com.apple.Sound-Settings.extension${1:+?$1}"
  else
    # gnome-control-center keeps running until its window is closed, and the
    # subshell keeps an interactive shell from reporting the background job.
    (gnome-control-center sound >/dev/null 2>&1 &)
  fi
}
