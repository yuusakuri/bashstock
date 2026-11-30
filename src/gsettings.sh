#!/usr/bin/env bash
# @file gsettings
# @brief GSettings string-array values.
# @description Values are parsed as GVariant text, so quoted commas and escapes are kept.

# shellcheck disable=SC2119,SC2120

# @description Write the elements of a GVariant string array, one per line.
#
# The value is parsed as GVariant text, so quoted commas and escapes are kept.
# @internal
_gsettings.parse-string-array() {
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
_gsettings.quote() {
  [[ "$#" -eq 1 && "$1" != *$'\n'* ]] || return 64
  python.run -c 'import sys; q=chr(39); b=chr(92); print(q+sys.argv[1].replace(b,b+b).replace(q,b+q)+q)' "$1"
}

# @description Write lines from standard input as a GVariant string array.
# @internal
_gsettings.format-string-array() {
  [[ "$#" -eq 0 ]] || return 64
  local line='' quoted='' result='' separator=''
  while IFS= read -r line; do
    quoted="$(_gsettings.quote "${line}")" || return "$?"
    result+="${separator}${quoted}"
    separator=', '
  done
  printf '[%s]\n' "${result}"
}

# @description Require a GSettings key to hold a string array.
# @internal
_gsettings.require-string-array() {
  [[ "$#" -eq 2 && -n "$1" && -n "$2" ]] || return 64
  command.require gsettings || return "$?"
  local range=''
  range="$(gsettings range "$1" "$2" 2>/dev/null)" || return 66
  [[ "${range}" == 'type as' ]] || return 65
}

# @description Write the elements of a GSettings string array, one per line.
# @internal
_gsettings.string-array-values() {
  [[ "$#" -eq 2 ]] || return 64
  _gsettings.require-string-array "$1" "$2" || return "$?"
  local value=''
  value="$(gsettings get "$1" "$2")" || return 74
  _gsettings.parse-string-array "${value}"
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
#   gsettings.string-array.add org.gnome.shell favorite-apps code.desktop
gsettings.string-array.add() {
  [[ "$#" -eq 3 && -n "$3" && "$3" != *$'\n'* ]] || { _arg.invalid; return 64; }
  local array_values='' array=''
  array_values="$(_gsettings.string-array-values "$1" "$2")" || return "$?"
  if [[ -n "${array_values}" ]] && printf '%s\n' "${array_values}" | grep -Fqx -- "$3"; then
    return 0
  fi
  array="$( (
    [[ -z "${array_values}" ]] || printf '%s\n' "${array_values}"
    printf '%s\n' "$3"
  ) | _gsettings.format-string-array)" || return "$?"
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
#   gsettings.string-array.remove org.gnome.shell favorite-apps firefox.desktop
gsettings.string-array.remove() {
  [[ "$#" -eq 3 && -n "$3" && "$3" != *$'\n'* ]] || { _arg.invalid; return 64; }
  local array_values='' value='' array=''
  array_values="$(_gsettings.string-array-values "$1" "$2")" || return "$?"
  array="$(while IFS= read -r value; do
    [[ -z "${array_values}" || "${value}" == "$3" ]] || printf '%s\n' "${value}"
  done <<<"${array_values}" | _gsettings.format-string-array)" || return "$?"
  gsettings set "$1" "$2" "${array}"
}

# @description Write the GSettings string value of one key without GVariant quotes.
# @internal
_gsettings.string-value() {
  [[ "$#" -eq 2 ]] || return 64
  command.require gsettings || return "$?"
  local value=''
  value="$(gsettings get "$1" "$2")" || return 74
  _gsettings.parse-string-array "[${value}]"
}
