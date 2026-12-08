#!/usr/bin/env bash
# @file mozc
# @brief Mozc input method installation and settings.
# @description Mozc is installed from the platform package source.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Open the Mozc settings dialog on a Linux desktop.
#
# @noargs
# @exitcode 0 The dialog was closed.
# @exitcode 64 An argument was given.
# @exitcode 69 mozc_tool is unavailable.
# @exitcode other The status of mozc_tool.
# @example
#   mozc.config.open
mozc.config.open() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local tool=''
  for tool in /usr/lib/mozc/mozc_tool /usr/libexec/mozc/mozc_tool /usr/lib64/mozc/mozc_tool; do
    if [[ -x "${tool}" ]]; then
      "${tool}" --mode=config_dialog
      return
    fi
  done
  command.require mozc_tool || return "$?"
  mozc_tool --mode=config_dialog
}

# @description Write the platform package name for a Mozc component.
# @internal
_mozc.package-name() {
  [[ "$#" -eq 1 ]] || return 64
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}:$1" in
    ubuntu:server) printf 'mozc-server\n' ;;
    ubuntu:ibus) printf 'ibus-mozc\n' ;;
    ubuntu:tool) printf 'mozc-utils-gui\n' ;;
    fedora:server) printf 'mozc\n' ;;
    fedora:ibus) printf 'ibus-mozc\n' ;;
    fedora:tool) printf 'mozc\n' ;;
    *)
      _console.write-error "Mozc packages are unavailable on ${platform}."
      return 69
      ;;
  esac
}

# @description Write Mozc server versions provided for the running operating-system release.
#
# @noargs
# @stdout Mozc server package versions, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported.
# @example
#   mozc.server.versions
mozc.server.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local package=''
  package="$(_mozc.package-name server)" || return "$?"
  _package.versions "${package}"
}

# @description Install the Mozc server, defaulting to the newest version for the running release.
#
# @arg $1 string Optional version from mozc.server.versions. Defaults to the newest one.
# @exitcode 0 The Mozc server is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode other The status of the package manager.
# @example
#   mozc.server.install
mozc.server.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local package='' version="${1:-}"
  package="$(_mozc.package-name server)" || return "$?"
  if [[ -z "${version}" ]]; then
    version="$(_package.latest-version "${package}")" || return "$?"
  fi
  _package.install "${package}=${version}"
}

# @description Write IBus Mozc versions provided for the running operating-system release.
#
# @noargs
# @stdout IBus Mozc package versions, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported.
# @example
#   mozc.ibus.versions
mozc.ibus.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local package=''
  package="$(_mozc.package-name ibus)" || return "$?"
  _package.versions "${package}"
}

# @description Install IBus Mozc and the Mozc server of the same version.
#
# @arg $1 string Optional version from mozc.ibus.versions. Defaults to the newest one.
# @exitcode 0 IBus Mozc, and the server of the same version when provided, are installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode other The status of the package manager.
# @example
#   mozc.ibus.install
mozc.ibus.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local package='' server='' version="${1:-}"
  package="$(_mozc.package-name ibus)" || return "$?"
  server="$(_mozc.package-name server)" || return "$?"
  if [[ -z "${version}" ]]; then
    version="$(_package.latest-version "${package}")" || return "$?"
  fi
  if _package.versions "${server}" 2>/dev/null | grep -Fqx -- "${version}"; then
    _package.install "${package}=${version}" "${server}=${version}"
  else
    _package.install "${package}=${version}"
  fi
}

# @description Install IBus Mozc on Ubuntu, or upgrade it when the release offers a newer version.
#
# The newest version from mozc.ibus.versions is installed through
# mozc.ibus.install, with the Mozc server of the same version when the
# release provides it. An installed version at least as new is kept, so a
# newer version is never downgraded. Fedora is not supported yet.
#
# @noargs
# @stderr A message when the release provides no IBus Mozc version.
# @exitcode 0 IBus Mozc was installed or upgraded, or is already up to date.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not Ubuntu, or the release provides no IBus Mozc version.
# @exitcode other The status of the package manager.
# @example
#   mozc.ibus.upgrade
mozc.ibus.upgrade() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform ubuntu || return "$?"
  local record='' installed='' versions='' latest=''
  record="$(dpkg-query -W -f='${Status}\t${Version}' ibus-mozc 2>/dev/null)" || record=''
  if [[ "${record}" == 'install ok installed'* ]]; then
    installed="${record#*$'\t'}"
  fi
  versions="$(mozc.ibus.versions)" || return "$?"
  latest="${versions##*$'\n'}"
  if [[ -z "${latest}" ]]; then
    _console.write-error 'This release provides no IBus Mozc version.'
    return 69
  fi
  if [[ -n "${installed}" ]] && dpkg --compare-versions "${installed}" ge "${latest}"; then
    return 0
  fi
  mozc.ibus.install "${latest}"
}

# @description Write Mozc GUI tool versions provided for the running operating-system release.
#
# @noargs
# @stdout Mozc GUI tool package versions, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported.
# @example
#   mozc.tool.versions
mozc.tool.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local package=''
  package="$(_mozc.package-name tool)" || return "$?"
  _package.versions "${package}"
}

# @description Install the Mozc GUI tools.
#
# @arg $1 string Optional version from mozc.tool.versions. Defaults to the newest one.
# @exitcode 0 The Mozc GUI tools are installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode other The status of the package manager.
# @example
#   mozc.tool.install
#   mozc.config.open
mozc.tool.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local package=''
  package="$(_mozc.package-name tool)" || return "$?"
  _package.install-version "${package}" "${1:-}"
}

# @description Make sure the Mozc IBus configuration lists Mozc's engines.
#
# Mozc 2.26 and later read their IBus engines from ibus_config.textproto, and
# a file without an engines block leaves IBus with no Mozc engine at all. Such
# a file, or a missing one, is replaced with the defaults that Mozc writes when
# its IBus component lists engines through a command, or with the same defaults
# for older Mozc, whose engines are fixed in the component and which has no
# such command.
# @internal
# @arg $1 string Configuration file.
# @arg $2 string Optional IBus component file. Defaults to /usr/share/ibus/component/mozc.xml.
_mozc.ibus.ensure-engines() {
  [[ ( "$#" -eq 1 || "$#" -eq 2 ) && -n "$1" ]] || return 64
  local file="$1" component="${2:-/usr/share/ibus/component/mozc.xml}" command=''
  local words=()
  # Text format allows engines {, engines: {, engines <, and engines: <.
  if [[ -f "${file}" ]] && grep -Eq '^[[:space:]]*engines[[:space:]]*:?[[:space:]]*[{<]' "${file}"; then
    return 0
  fi
  rm -f -- "${file}" || return 74
  # Older Mozc would start as an engine and wait instead of answering --xml.
  command="$(sed -n 's/.*<engines[[:space:]][[:space:]]*exec="\([^"]*\)".*/\1/p' "${component}" 2>/dev/null | head -n 1)"
  if [[ -n "${command}" ]]; then
    read -r -a words <<<"${command}"
    if [[ -x "${words[0]}" ]]; then
      "${words[@]}" >/dev/null 2>&1 || true
    fi
  fi
  [[ -f "${file}" ]] && return 0
  # shellcheck disable=SC2016 # Mozc's own comment quotes the commands literally.
  file.write-text "${file}" '# `ibus write-cache; ibus restart` might be necessary to apply changes.
engines {
  name : "mozc-jp"
  longname : "Mozc"
  layout : "default"
  layout_variant : ""
  layout_option : ""
  rank : 80
}
active_on_launch: False
'
}

# @description Write the directory where Mozc keeps the user's settings.
#
# Mozc before 2.26 always uses ~/.mozc. Later Mozc keeps using ~/.mozc when it
# exists, and otherwise uses $XDG_CONFIG_HOME/mozc, or ~/.config/mozc when
# XDG_CONFIG_HOME is unset or empty. The Mozc version is read from the Ubuntu
# package; other platforms have Mozc 2.26 or later.
# @internal
_mozc.profile-directory() {
  [[ "$#" -eq 0 ]] || return 64
  local version=''
  if [[ ! -d "${HOME}/.mozc" ]] && command.exists dpkg-query; then
    version="$(dpkg-query -W -f='${Version}' mozc-server 2>/dev/null)" || version=''
  fi
  if [[ -d "${HOME}/.mozc" ]] || { [[ -n "${version}" ]] && dpkg --compare-versions "${version}" lt 2.26; }; then
    printf '%s\n' "${HOME}/.mozc"
  else
    printf '%s\n' "${XDG_CONFIG_HOME:-${HOME}/.config}/mozc"
  fi
}

# @description Write the path of the Mozc configuration file, config1.db in Mozc's settings directory.
# @internal
_mozc.config-file() {
  [[ "$#" -eq 0 ]] || return 64
  local directory=''
  directory="$(_mozc.profile-directory)" || return "$?"
  printf '%s\n' "${directory}/config1.db"
}

# @description Set integer and text fields of a Mozc configuration file, keeping its other fields.
#
# The file is a serialized protocol buffer (mozc.config.Config). Earlier
# values of each field are dropped and the new ones are appended; the other
# fields are copied byte for byte. A missing file gets only these fields, and
# Mozc uses its defaults for the rest.
# @internal
# @arg $1 string Configuration file.
# @arg $@ string FIELD=INTEGER pairs of field numbers and non-negative integers, or FIELD:TEXT pairs of field numbers and UTF-8 text.
_mozc.config.set-fields() {
  [[ "$#" -ge 2 && -n "$1" ]] || return 64
  local file="$1" pair=''
  for pair in "${@:2}"; do
    ( [[ "${pair}" =~ ^[1-9][0-9]*(=[0-9]+$|:) ]] ) || return 64
  done
  mkdir -p -- "$(path.directory-name "${file}")" || return 74
  python.run -c '
import os
import sys
path = sys.argv[1]
fields = {}
for pair in sys.argv[2:]:
    number, separator, value = pair.partition(":")
    if separator and "=" not in number:
        fields[int(number)] = value.encode("utf-8")
    else:
        number, value = pair.split("=")
        fields[int(number)] = int(value)
try:
    with open(path, "rb") as stream:
        data = stream.read()
except FileNotFoundError:
    data = b""
def varint(position):
    value = shift = 0
    while True:
        if position >= len(data):
            raise ValueError
        byte = data[position]
        position += 1
        value |= (byte & 0x7F) << shift
        shift += 7
        if byte < 0x80:
            return value, position
def encode(value):
    out = bytearray()
    while True:
        byte = value & 0x7F
        value >>= 7
        if value:
            out.append(byte | 0x80)
        else:
            out.append(byte)
            return bytes(out)
kept = bytearray()
position = 0
try:
    while position < len(data):
        start = position
        key, position = varint(position)
        wire = key & 7
        if wire == 0:
            _, position = varint(position)
        elif wire == 1:
            position += 8
        elif wire == 2:
            length, position = varint(position)
            position += length
        elif wire == 5:
            position += 4
        else:
            raise ValueError
        if position > len(data) or key >> 3 == 0:
            raise ValueError
        if key >> 3 not in fields:
            kept += data[start:position]
except ValueError:
    sys.exit(65)
for number, value in sorted(fields.items()):
    if isinstance(value, bytes):
        kept += encode(number << 3 | 2) + encode(len(value)) + value
    else:
        kept += encode(number << 3) + encode(value)
temporary = path + ".bashstock"
try:
    with open(temporary, "wb") as stream:
        stream.write(kept)
    os.replace(temporary, path)
except OSError:
    sys.exit(74)
' "${file}" "${@:2}"
}

# @description Make Space type a half-width space in Mozc, and Shift+Space a full-width one.
#
# This is the space input setting of Mozc (space_character_form) set to
# half-width, stored in config1.db in Mozc's settings directory
# (~/.config/mozc, or ~/.mozc when it exists or Mozc is older than 2.26).
# Mozc's key maps insert the
# other width with Shift+Space. The other settings in the file stay as they
# are; a missing file gets only this setting, and Mozc uses its defaults for
# the rest. The Mozc server is stopped so that it reads the file when it
# starts again.
#
# @noargs
# @exitcode 0 Space types a half-width space from the next Mozc start.
# @exitcode 64 An argument was given.
# @exitcode 65 The existing file is not a Mozc configuration.
# @exitcode 69 Python 3 is unavailable.
# @exitcode 74 The file could not be written.
# @example
#   mozc.config.set-half-width-space
mozc.config.set-half-width-space() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  # Field 47 is space_character_form, and 2 is FUNDAMENTAL_HALF_WIDTH.
  local file=''
  file="$(_mozc.config-file)" || return "$?"
  _mozc.config.set-fields "${file}" 47=2 || return "$?"
  pkill -x mozc_server >/dev/null 2>&1 || true
}

# @description Write Mozc's MS-IME key settings with Convert turning Mozc on and Nonconvert turning it off.
#
# The rows are Mozc's MS-IME key map, which has not changed since Mozc 2.26
# apart from command names. The older names are used because every later
# Mozc still accepts them. Henkan and Muhenkan follow Mozc's own overlay for
# these keys (overlay_henkan_muhenkan_to_ime_on_off.tsv), which was added to
# Mozc in 2023, so older Mozc does not have it.
# @internal
_mozc.config.ime-keymap() {
  [[ "$#" -eq 0 ]] || return 64
  cat <<'KEYMAP'
status	key	command
Composition	ASCII	InsertCharacter
Composition	Backspace	Backspace
Composition	Ctrl a	MoveCursorToBeginning
Composition	Ctrl Backspace	Backspace
Composition	Ctrl d	MoveCursorRight
Composition	Ctrl Down	MoveCursorToEnd
Composition	Ctrl e	MoveCursorToBeginning
Composition	Ctrl Enter	Commit
Composition	Ctrl f	MoveCursorToEnd
Composition	Ctrl g	Delete
Composition	Ctrl h	Backspace
Composition	Ctrl i	ConvertToFullKatakana
Composition	Ctrl k	MoveCursorLeft
Composition	Ctrl l	MoveCursorRight
Composition	Ctrl Left	MoveCursorToBeginning
Composition	Ctrl m	Commit
Composition	Ctrl n	MoveCursorToEnd
Composition	Ctrl o	ConvertToHalfWidth
Composition	Ctrl p	ConvertToFullAlphanumeric
Composition	Ctrl Right	MoveCursorToEnd
Composition	Ctrl s	MoveCursorLeft
Composition	Ctrl Shift Space	InsertFullSpace
Composition	Ctrl Space	InsertHalfSpace
Composition	Ctrl t	ConvertToHalfAlphanumeric
Composition	Ctrl u	ConvertToHiragana
Composition	Ctrl Up	MoveCursorToBeginning
Composition	Ctrl x	MoveCursorToEnd
Composition	Ctrl z	Cancel
Composition	Delete	Delete
Composition	Down	MoveCursorToEnd
Composition	Eisu	ToggleAlphanumericMode
Composition	End	MoveCursorToEnd
Composition	Enter	Commit
Composition	ESC	Cancel
Composition	F10	ConvertToHalfAlphanumeric
Composition	F2	ConvertWithoutHistory
Composition	F6	ConvertToHiragana
Composition	F7	ConvertToFullKatakana
Composition	F8	ConvertToHalfWidth
Composition	F9	ConvertToFullAlphanumeric
Composition	Hankaku/Zenkaku	IMEOff
Composition	Henkan	IMEOn
Composition	Hiragana	InputModeHiragana
Composition	Home	MoveCursorToBeginning
Composition	Kanji	IMEOff
Composition	Katakana	InputModeFullKatakana
Composition	Left	MoveCursorLeft
Composition	Muhenkan	IMEOff
Composition	OFF	IMEOff
Composition	ON	IMEOn
Composition	Right	MoveCursorRight
Composition	Shift Backspace	Backspace
Composition	Shift ESC	Cancel
Composition	Shift Left	MoveCursorLeft
Composition	Shift Muhenkan	ConvertToFullAlphanumeric
Composition	Shift Right	MoveCursorRight
Composition	Shift Space	Convert
Composition	Space	Convert
Composition	Tab	PredictAndConvert
Composition	VirtualLeft	MoveCursorLeft
Composition	VirtualRight	MoveCursorRight
Composition	VirtualEnter	Commit
Conversion	Backspace	Cancel
Conversion	Ctrl a	SegmentFocusFirst
Conversion	Ctrl Backspace	Cancel
Conversion	Ctrl d	SegmentFocusRight
Conversion	Ctrl Down	CommitOnlyFirstSegment
Conversion	Ctrl e	ConvertPrev
Conversion	Ctrl Enter	Commit
Conversion	Ctrl f	SegmentFocusLast
Conversion	Ctrl g	Cancel
Conversion	Ctrl h	Cancel
Conversion	Ctrl i	ConvertToFullKatakana
Conversion	Ctrl k	SegmentWidthShrink
Conversion	Ctrl l	SegmentWidthExpand
Conversion	Ctrl Left	SegmentFocusFirst
Conversion	Ctrl m	Commit
Conversion	Ctrl n	CommitOnlyFirstSegment
Conversion	Ctrl o	ConvertToHalfWidth
Conversion	Ctrl p	ConvertToFullAlphanumeric
Conversion	Ctrl Right	SegmentFocusLast
Conversion	Ctrl s	SegmentFocusLeft
Conversion	Ctrl Shift Space	InsertFullSpace
Conversion	Ctrl Space	InsertHalfSpace
Conversion	Ctrl t	ConvertToHalfAlphanumeric
Conversion	Ctrl u	ConvertToHiragana
Conversion	Ctrl Up	ConvertPrev
Conversion	Ctrl x	ConvertNext
Conversion	Ctrl z	Cancel
Conversion	Delete	Cancel
Conversion	Down	ConvertNext
Conversion	Eisu	ToggleAlphanumericMode
Conversion	End	SegmentFocusLast
Conversion	Enter	Commit
Conversion	ESC	Cancel
Conversion	F1	ReportBug
Conversion	F10	ConvertToHalfAlphanumeric
Conversion	F3	ReportBug
Conversion	F6	ConvertToHiragana
Conversion	F7	ConvertToFullKatakana
Conversion	F8	ConvertToHalfWidth
Conversion	F9	ConvertToFullAlphanumeric
Conversion	Hankaku/Zenkaku	IMEOff
Conversion	Henkan	IMEOn
Conversion	Hiragana	InputModeHiragana
Conversion	Home	SegmentFocusFirst
Conversion	Kanji	IMEOff
Conversion	Katakana	InputModeFullKatakana
Conversion	Left	SegmentFocusLeft
Conversion	Muhenkan	IMEOff
Conversion	OFF	IMEOff
Conversion	ON	IMEOn
Conversion	PageDown	ConvertNextPage
Conversion	PageUp	ConvertPrevPage
Conversion	Right	SegmentFocusRight
Conversion	Shift Backspace	Cancel
Conversion	Shift Down	ConvertNextPage
Conversion	Shift ESC	Cancel
Conversion	Shift Henkan	ConvertPrev
Conversion	Shift Left	SegmentWidthShrink
Conversion	Shift Muhenkan	ConvertToFullAlphanumeric
Conversion	Shift Right	SegmentWidthExpand
Conversion	Shift Space	ConvertPrev
Conversion	Shift Tab	ConvertPrev
Conversion	Shift Up	ConvertPrevPage
Conversion	Space	ConvertNext
Conversion	Tab	PredictAndConvert
Conversion	Up	ConvertPrev
Conversion	VirtualLeft	SegmentWidthShrink
Conversion	VirtualRight	SegmentWidthExpand
Conversion	VirtualEnter	CommitOnlyFirstSegment
DirectInput	Eisu	IMEOn
DirectInput	F13	IMEOn
DirectInput	Hankaku/Zenkaku	IMEOn
DirectInput	Henkan	IMEOn
DirectInput	Hiragana	IMEOn
DirectInput	Kanji	IMEOn
DirectInput	Katakana	IMEOn
DirectInput	ON	IMEOn
Precomposition	ASCII	InsertCharacter
Precomposition	Backspace	Revert
Precomposition	Ctrl Backspace	Undo
Precomposition	Ctrl Shift Space	InsertFullSpace
Precomposition	Eisu	ToggleAlphanumericMode
Precomposition	Hankaku/Zenkaku	IMEOff
Precomposition	Hiragana	InputModeHiragana
Precomposition	Henkan	IMEOn
Precomposition	Kanji	IMEOff
Precomposition	Katakana	InputModeFullKatakana
Precomposition	Muhenkan	IMEOff
Precomposition	OFF	IMEOff
Precomposition	ON	IMEOn
Precomposition	Shift Muhenkan	ToggleAlphanumericMode
Precomposition	Shift Space	InsertAlternateSpace
Precomposition	Space	InsertSpace
Prediction	Ctrl Delete	DeleteSelectedCandidate
Suggestion	Down	PredictAndConvert
Suggestion	Shift Enter	CommitFirstSuggestion
KEYMAP
}

# @description Make Convert turn Mozc on and Nonconvert turn it off.
#
# Mozc's MS-IME key settings, which Linux uses by default, reconvert text on
# Convert and switch between Hiragana and Katakana on Nonconvert. This
# function stores those key settings as custom key settings in config1.db
# in Mozc's settings directory (~/.config/mozc, or ~/.mozc when it exists or
# Mozc is older than 2.26), with Convert (Henkan) turning Mozc on and
# Nonconvert (Muhenkan) turning it off, in every input state. This matches
# the setting that newer Mozc offers for these keys. Custom key settings
# chosen earlier are replaced, and the other settings stay as they are. The
# Mozc server is stopped so that it reads the file when it starts again.
#
# GNOME shortcuts on the same keys, such as gnome.input-source.setup-ime-keys,
# take the keys before Mozc does, so the keys reach Mozc only without them.
#
# @noargs
# @exitcode 0 Convert turns Mozc on and Nonconvert turns it off from the next Mozc start.
# @exitcode 64 An argument was given.
# @exitcode 65 The existing file is not a Mozc configuration.
# @exitcode 69 Python 3 is unavailable.
# @exitcode 74 The file could not be written.
# @example
#   mozc.config.set-ime-keys
mozc.config.set-ime-keys() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local file='' keymap=''
  file="$(_mozc.config-file)" || return "$?"
  keymap="$(_mozc.config.ime-keymap)" || return "$?"
  # Field 41 is session_keymap, 0 is CUSTOM, and field 42 is custom_keymap_table.
  _mozc.config.set-fields "${file}" 41=0 "42:${keymap}"$'\n' || return "$?"
  pkill -x mozc_server >/dev/null 2>&1 || true
}

# @description Start Mozc in Hiragana mode and restart IBus.
#
# active_on_launch is set to True in ibus_config.textproto in Mozc's settings
# directory (~/.config/mozc, or ~/.mozc when it exists). A
# missing file, or one without Mozc's engine list, first gets Mozc's defaults,
# because IBus offers no Mozc engine without that list. The IBus cache is then
# rewritten so that IBus reads the engine list again.
#
# @noargs
# @exitcode 0 Mozc starts in Hiragana mode from now on.
# @exitcode 64 An argument was given.
# @exitcode 69 Python 3 or ibus-daemon is unavailable.
# @exitcode 74 The configuration file could not be created.
# @exitcode other The status of the settings update or ibus-daemon.
# @example
#   mozc.ibus.set-hiragana-as-default
mozc.ibus.set-hiragana-as-default() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local file=''
  file="$(_mozc.profile-directory)/ibus_config.textproto" || return "$?"
  mkdir -p -- "$(path.directory-name "${file}")" || return 74
  _mozc.ibus.ensure-engines "${file}" || return "$?"
  textproto.set-scalar "${file}" active_on_launch True || return "$?"
  command.require ibus-daemon || return "$?"
  # IBus caches the engine list that Mozc reported, so a list read from an
  # incomplete configuration stays until the cache is written again.
  if command.exists ibus; then
    ibus write-cache >/dev/null 2>&1 || return "$?"
  fi
  ibus-daemon -rd
}
