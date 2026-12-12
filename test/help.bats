#!/usr/bin/env bats

load test_helper

@test "bashstock.help.show formats the shdoc comment of a function" {
  run bashstock.help.show string.trim
  [ "${status}" -eq 0 ]
  [ "${lines[0]}" = 'NAME' ]
  [ "${lines[1]}" = '    string.trim' ]
  [[ "${output}" == *$'DESCRIPTION\n    Remove leading and trailing whitespace.'* ]]
  [[ "${output}" == *$'ARGUMENTS\n    $1 string Value to trim.'* ]]
  [[ "${output}" == *$'EXIT CODES\n    0 The value was written.\n    64 The argument count is not one.'* ]]
  [[ "${output}" == *$'EXAMPLE\n    string.trim \'  hello world  \'\n    # hello world'* ]]
}

@test "bashstock.help.show lists options and joins continued description lines" {
  run bashstock.help.show android.device.reboot
  [ "${status}" -eq 0 ]
  [[ "${output}" == *$'OPTIONS\n    --serial <SERIAL> Device serial. ADB chooses the device when omitted.'* ]]
  [[ "${output}" == *'The function returns after the device has disconnected and connected again.'* ]]
}

@test "bashstock.help.show reads the documentation of a function loaded from a path with spaces" {
  local file="${BATS_TEST_TMPDIR}/library directory/bash stock.sh"
  mkdir -p "${file%/*}"
  cp "${PROJECT_ROOT}/dist/bashstock.sh" "${file}"

  run bash -c 'source "$1" && bashstock.help.show number.is-integer' _ "${file}"
  [ "${status}" -eq 0 ]
  [[ "${output}" == *'Test whether a value is a signed or unsigned decimal integer.'* ]]
}

@test "bashstock.help.show reports unknown and undocumented functions" {
  run bashstock.help.show missing.function
  [ "${status}" -eq 1 ]
  [[ "${output}" == *'No function is named missing.function.'* ]]

  sample.undocumented() { :; }
  run bashstock.help.show sample.undocumented
  [ "${status}" -eq 66 ]
  [[ "${output}" == *'sample.undocumented has no documentation.'* ]]

  run bashstock.help.show
  [ "${status}" -eq 64 ]
  run bashstock.help.show string.trim extra
  [ "${status}" -eq 64 ]
}

@test "bashstock.help.show completes public function names" {
  run _bashstock.help.show-args
  [ "${status}" -eq 0 ]
  [[ $'\n'"${output}"$'\n' == *$'\nstring.trim\n'* ]]
  [[ $'\n'"${output}"$'\n' != *$'\n_'* ]]
}

@test "every public library function has documentation for bashstock.help.show" {
  local name='' missing=()
  while IFS= read -r name; do
    bashstock.help.show "${name}" >/dev/null 2>&1 || missing+=("${name}")
  done < <(_bashstock.help.show-args)
  [ "${#missing[@]}" -eq 0 ] || { printf '%s\n' "${missing[@]}" >&2; false; }
}

@test "bashstock.help.search matches only defined public names in order" {
  sample.custom() { :; }
  run bashstock.help.search -- '^string\.(lower|trim|upper)$'
  [ "${status}" -eq 0 ]
  [ "${output}" = $'string.lower\nstring.trim\nstring.upper' ]

  run bashstock.help.search 'trim$'
  [ "${status}" -eq 0 ]
  [[ $'\n'"${output}"$'\n' == *$'\nstring.trim\n'* ]]

  run bashstock.help.search
  [ "${status}" -eq 0 ]
  [[ $'\n'"${output}"$'\n' == *$'\nbashstock.help.search\n'* ]]
  [[ $'\n'"${output}"$'\n' != *$'\nsample.custom\n'* ]]
  [[ $'\n'"${output}"$'\n' != *$'\n_'* ]]
  [ "${output}" = "$(LC_ALL=C sort -u <<<"${output}")" ]

  run bashstock.help.search '^no\.matching-function$'
  [ "${status}" -eq 1 ]
  [ -z "${output}" ]

  run bashstock.help.search '['
  [ "${status}" -eq 64 ]
  [[ "${output}" == *'Invalid extended regular expression.'* ]]
  run bashstock.help.search one two
  [ "${status}" -eq 64 ]
}

@test "bashstock.help.search preserves matching options and works after changing directories" {
  shopt -s nocasematch
  [[ seed =~ (seed) ]]
  if bashstock.help.search '^STRING\.TRIM$' >"${BATS_TEST_TMPDIR}/matches"; then
    false
  else
    [ "$?" -eq 1 ]
  fi
  [ ! -s "${BATS_TEST_TMPDIR}/matches" ]
  [ "${BASH_REMATCH[1]}" = seed ]
  shopt -q nocasematch

  local directory="${BATS_TEST_TMPDIR}/library with spaces"
  mkdir -p "${directory}"
  cp "${PROJECT_ROOT}/dist/bashstock.sh" "${directory}/bash stock.sh"
  run bash -c 'cd "$1" && source "./bash stock.sh" && cd / && bashstock.help.search "^string\.trim$"' _ "${directory}"
  [ "${status}" -eq 0 ]
  [ "${output}" = string.trim ]
}

@test "bashstock.help.location writes the file and the line of a function definition" {
  run bashstock.help.location string.trim
  [ "${status}" -eq 0 ]
  [[ "${output}" == *bashstock.sh:[0-9]* ]]
  local file="${output%:*}" line="${output##*:}"
  [ "$(sed -n "${line}p" "${file}")" = 'string.trim() {' ]

  run bashstock.help.location no.such-function
  [ "${status}" -eq 1 ]
  run bashstock.help.location
  [ "${status}" -eq 64 ]
}

@test "bashstock.help.source shows the location, the comment, and the whole definition" {
  run bashstock.help.source string.trim
  [ "${status}" -eq 0 ]
  [[ "${lines[0]}" == '# '*bashstock.sh:[0-9]* ]]
  [ "${lines[1]}" = '# @description Remove leading and trailing whitespace.' ]
  [[ "${output}" == *$'string.trim() {\n'* ]]
  [ "${lines[${#lines[@]}-1]}" = '}' ]
  # Only one definition is shown.
  [ "$(grep -cE '^[A-Za-z_][A-Za-z0-9_.:-]*\(\) *\{' <<<"${output}")" -eq 1 ]

  # A brace at the start of a line inside an embedded script does not end the function.
  run bashstock.help.source _display.set-mode.darwin
  [ "${status}" -eq 0 ]
  [ "${lines[${#lines[@]}-2]}" = "}' \"\$1\" >/dev/null" ]
  [ "${lines[${#lines[@]}-1]}" = '}' ]

  # Top-level code after the last function of the library is not part of it.
  run bashstock.help.source _bashstock.main
  [ "${status}" -eq 0 ]
  [ "${lines[${#lines[@]}-1]}" = '}' ]
  local file="${lines[0]#\# }" body_lines=''
  file="${file%:*}"
  body_lines="$(bash -c 'source "$1" && declare -f _bashstock.main' _ "${file}" | wc -l | tr -d ' ')"
  [ "${#lines[@]}" -lt "$((body_lines + 40))" ]

  # A one-line function is one line after its comment.
  run bashstock.help.source git.config.use-osx-keychain
  [ "${status}" -eq 0 ]
  [[ "${lines[${#lines[@]}-1]}" == 'git.config.use-osx-keychain() {'*'}' ]]

  run bashstock.help.source no.such-function
  [ "${status}" -eq 1 ]
  run bashstock.help.source a b
  [ "${status}" -eq 64 ]
}
