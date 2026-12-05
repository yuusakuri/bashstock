#!/usr/bin/env bash
# @file google-japanese-input
# @brief Google Japanese Input installation and settings on macOS.
# @description Google Japanese Input is installed with Homebrew (the google-japanese-ime cask). It is based on Mozc and keeps its settings in a Mozc configuration file.

# shellcheck disable=SC2119,SC2120

# @description Write the path of the installed Google Japanese Input input method.
# @internal
_google-japanese-input.app-path() {
  printf '%s\n' '/Library/Input Methods/GoogleJapaneseInput.app'
}

# @description Write the path of the Google Japanese Input configuration file.
# @internal
_google-japanese-input.config-file() {
  printf '%s\n' "${HOME}/Library/Application Support/Google/JapaneseInput/config1.db"
}

# @description Install Google Japanese Input with Homebrew on macOS.
#
# The input method goes to /Library/Input Methods. macOS registers it at the
# next login; google-japanese-input.enable then adds it to the input sources.
#
# @arg $1 string Optional Google Japanese Input version; only the current Homebrew version is accepted.
# @exitcode 0 Google Japanese Input is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The system is not macOS, or the version is not the current one.
# @exitcode other The status of brew.
# @example
#   google-japanese-input.install
google-japanese-input.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-cask google-japanese-ime "${1:-}"
}

# @description Set fields of the Google Japanese Input configuration and restart its converter.
# @internal
# @arg $@ string FIELD=VALUE pairs, as _mozc.config.set-fields takes them.
_google-japanese-input.config.set-fields() {
  [[ "$#" -ge 1 ]] || return 64
  _package.require-platform darwin || return "$?"
  _mozc.config.set-fields "$(_google-japanese-input.config-file)" "$@" || return "$?"
  # The converter reads the file when it starts.
  killall GoogleJapaneseInputConverter >/dev/null 2>&1 || true
}

# @description Make Space type a half-width space in Google Japanese Input, and Shift+Space a full-width one.
#
# This is the space input setting of Google Japanese Input set to half-width.
# The other settings stay as they are, and the converter restarts to read it.
#
# @noargs
# @exitcode 0 Space types a half-width space.
# @exitcode 64 An argument was given.
# @exitcode 65 The existing configuration file is not a Mozc configuration.
# @exitcode 69 The system is not macOS, or Python 3 is unavailable.
# @exitcode 74 The configuration file could not be written.
# @example
#   google-japanese-input.set-half-width-space
google-japanese-input.set-half-width-space() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  # Field 47 is space_character_form, and 2 is FUNDAMENTAL_HALF_WIDTH.
  _google-japanese-input.config.set-fields 47=2
}

# @description Use the key settings of Windows Japanese input (MS-IME) in Google Japanese Input.
#
# On macOS, Google Japanese Input starts with the key settings of the macOS
# Japanese input, where F10 shows the text in half-width letters only. With
# the MS-IME key settings, F10 converts the text to half-width letters and,
# pressed again, cycles through upper case, lower case, and a capital first
# letter. The other settings stay as they are, and the converter restarts to
# read them.
#
# @noargs
# @exitcode 0 The MS-IME key settings are used.
# @exitcode 64 An argument was given.
# @exitcode 65 The existing configuration file is not a Mozc configuration.
# @exitcode 69 The system is not macOS, or Python 3 is unavailable.
# @exitcode 74 The configuration file could not be written.
# @example
#   google-japanese-input.use-windows-keys
google-japanese-input.use-windows-keys() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  # Field 41 is session_keymap, and 2 is MSIME.
  _google-japanese-input.config.set-fields 41=2
}

# @description Enable Google Japanese Input as an input source.
#
# macOS keeps the enabled third-party input methods under
# AppleEnabledThirdPartyInputSources in com.apple.inputsources. The function
# adds Google Japanese Input and its Hiragana mode there, keeping the other
# entries, and restarts the input menu. macOS registers a newly installed input
# method only at the next login, so right after the installation it appears
# from the next login; the function says so every time.
#
# @noargs
# @stderr That Google Japanese Input appears after logging in again when it is still missing.
# @exitcode 0 Google Japanese Input is in the enabled input sources.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, Google Japanese Input is not installed, or Python 3 is unavailable.
# @exitcode 74 The setting could not be read or written.
# @example
#   google-japanese-input.enable
google-japanese-input.enable() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  if [[ ! -d "$(_google-japanese-input.app-path)" ]]; then
    _console.write-error 'Google Japanese Input is not installed; install it with google-japanese-input.install.'
    return 69
  fi
  local current='' updated=''
  # A missing domain exports nothing, and the entries start an empty one.
  current="$(defaults export com.apple.inputsources - 2>/dev/null)" || current=''
  updated="$(printf '%s' "${current}" | python.run -c '
import plistlib
import sys
data = sys.stdin.buffer.read()
try:
    settings = plistlib.loads(data) if data.strip() else {}
except Exception:
    sys.exit(74)
if not isinstance(settings, dict):
    sys.exit(74)
sources = settings.get("AppleEnabledThirdPartyInputSources", [])
for entry in (
    {"Bundle ID": "com.google.inputmethod.Japanese", "Input Mode": "com.apple.inputmethod.Japanese", "InputSourceKind": "Input Mode"},
    {"Bundle ID": "com.google.inputmethod.Japanese", "InputSourceKind": "Keyboard Input Method"},
):
    if entry not in sources:
        sources.append(entry)
settings["AppleEnabledThirdPartyInputSources"] = sources
sys.stdout.write(plistlib.dumps(settings).decode("utf-8"))
')" || return "$?"
  printf '%s\n' "${updated}" | defaults import com.apple.inputsources - || return 74
  killall TextInputMenuAgent >/dev/null 2>&1 || true
  _console.write-error 'Google Japanese Input appears in the input menu after macOS registers it; right after installing it, log out and in again.'
}
