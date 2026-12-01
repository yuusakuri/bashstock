#!/usr/bin/env bats

load test_helper

@test "help.show formats the shdoc comment of a function" {
  run help.show string.trim
  [ "${status}" -eq 0 ]
  [ "${lines[0]}" = 'NAME' ]
  [ "${lines[1]}" = '    string.trim' ]
  [[ "${output}" == *$'DESCRIPTION\n    Remove leading and trailing whitespace.'* ]]
  [[ "${output}" == *$'ARGUMENTS\n    $1 string Value to trim.'* ]]
  [[ "${output}" == *$'EXIT CODES\n    0 The value was written.\n    64 The argument count is not one.'* ]]
  [[ "${output}" == *$'EXAMPLE\n    string.trim \'  hello world  \'\n    # hello world'* ]]
}

@test "help.show lists options and joins continued description lines" {
  run help.show adb.device.reboot
  [ "${status}" -eq 0 ]
  [[ "${output}" == *$'OPTIONS\n    --serial <SERIAL> Device serial. ADB chooses the device when omitted.'* ]]
  [[ "${output}" == *'The function returns after the device has disconnected and connected again.'* ]]
}

@test "help.show reads the documentation of a function loaded from a path with spaces" {
  local file="${BATS_TEST_TMPDIR}/library directory/bash stock.sh"
  mkdir -p "${file%/*}"
  cp "${PROJECT_ROOT}/dist/bashstock.sh" "${file}"

  run bash -c 'source "$1" && help.show number.is-integer' _ "${file}"
  [ "${status}" -eq 0 ]
  [[ "${output}" == *'Test whether a value is a signed or unsigned decimal integer.'* ]]
}

@test "help.show reports unknown and undocumented functions" {
  run help.show missing.function
  [ "${status}" -eq 1 ]
  [[ "${output}" == *'No function is named missing.function.'* ]]

  sample.undocumented() { :; }
  run help.show sample.undocumented
  [ "${status}" -eq 66 ]
  [[ "${output}" == *'sample.undocumented has no documentation.'* ]]

  run help.show
  [ "${status}" -eq 64 ]
  run help.show string.trim extra
  [ "${status}" -eq 64 ]
}

@test "help.show completes public function names" {
  run _help.show-args
  [ "${status}" -eq 0 ]
  [[ $'\n'"${output}"$'\n' == *$'\nstring.trim\n'* ]]
  [[ $'\n'"${output}"$'\n' != *$'\n_'* ]]
}

@test "every public library function has documentation for help.show" {
  local name='' missing=()
  while IFS= read -r name; do
    help.show "${name}" >/dev/null 2>&1 || missing+=("${name}")
  done < <(_help.show-args)
  [ "${#missing[@]}" -eq 0 ] || { printf '%s\n' "${missing[@]}" >&2; false; }
}

@test "help.location writes the file and the line of a function definition" {
  run help.location string.trim
  [ "${status}" -eq 0 ]
  [[ "${output}" == *bashstock.sh:[0-9]* ]]
  local file="${output%:*}" line="${output##*:}"
  [ "$(sed -n "${line}p" "${file}")" = 'string.trim() {' ]

  run help.location no.such-function
  [ "${status}" -eq 1 ]
  run help.location
  [ "${status}" -eq 64 ]
}

@test "help.source shows the location, the comment, and the whole definition" {
  run help.source string.trim
  [ "${status}" -eq 0 ]
  [[ "${lines[0]}" == '# '*bashstock.sh:[0-9]* ]]
  [ "${lines[1]}" = '# @description Remove leading and trailing whitespace.' ]
  [[ "${output}" == *$'string.trim() {\n'* ]]
  [ "${lines[${#lines[@]}-1]}" = '}' ]
  # Only one definition is shown.
  [ "$(grep -cE '^[A-Za-z_][A-Za-z0-9_.:-]*\(\) *\{' <<<"${output}")" -eq 1 ]

  # A brace at the start of a line inside an embedded script does not end the function.
  run help.source _display.set-mode.darwin
  [ "${status}" -eq 0 ]
  [ "${lines[${#lines[@]}-2]}" = "}' \"\$1\" >/dev/null" ]
  [ "${lines[${#lines[@]}-1]}" = '}' ]

  # Top-level code after the last function of the library is not part of it.
  run help.source _bashstock.main
  [ "${status}" -eq 0 ]
  [ "${lines[${#lines[@]}-1]}" = '}' ]
  local file="${lines[0]#\# }" body_lines=''
  file="${file%:*}"
  body_lines="$(bash -c 'source "$1" && declare -f _bashstock.main' _ "${file}" | wc -l | tr -d ' ')"
  [ "${#lines[@]}" -lt "$((body_lines + 40))" ]

  # A one-line function is one line after its comment.
  run help.source git.config.use-osx-keychain
  [ "${status}" -eq 0 ]
  [[ "${lines[${#lines[@]}-1]}" == 'git.config.use-osx-keychain() {'*'}' ]]

  run help.source no.such-function
  [ "${status}" -eq 1 ]
  run help.source a b
  [ "${status}" -eq 64 ]
}
