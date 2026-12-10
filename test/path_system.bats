#!/usr/bin/env bats

load test_helper

@test "base name and directory name handle lexical paths" {
  run path.directory-name '/one/two/'
  [ "${output}" = '/one' ]
  run path.directory-name 'name'
  [ "${output}" = '.' ]
  run path.directory-name '/'
  [ "${output}" = '/' ]

  run path.base-name '/one/two/'
  [ "${output}" = 'two' ]
  run path.base-name 'archive.tar.gz' '.gz'
  [ "${output}" = 'archive.tar' ]
  run path.base-name '/'
  [ "${output}" = '/' ]
}

@test "path predicates distinguish file types and permissions" {
  local directory="${BATS_TEST_TMPDIR}/directory"
  local file="${BATS_TEST_TMPDIR}/file"
  local link="${BATS_TEST_TMPDIR}/link"
  mkdir "${directory}"
  printf 'value' >"${file}"
  chmod 700 "${file}"
  ln -s "${file}" "${link}"

  path.is-directory "${directory}"
  path.is-empty-directory "${directory}"
  path.is-regular-file "${file}"
  path.is-executable "${file}"
  path.is-executable-file "${file}"
  path.is-readable "${file}"
  path.is-writable "${file}"
  path.is-symbolic-link "${link}"

  printf 'entry' >"${directory}/.hidden"
  ! path.is-empty-directory "${directory}"
}

@test "path mode is a portable octal value" {
  local file="${BATS_TEST_TMPDIR}/file"
  printf 'value' >"${file}"
  chmod 640 "${file}"

  run path.mode "${file}"
  [ "${status}" -eq 0 ]
  [ "${output}" = '640' ]

  run path.mode "${BATS_TEST_TMPDIR}/missing"
  [ "${status}" -eq 66 ]

  run path.mode
  [ "${status}" -eq 64 ]
}

@test "path extension handles hidden files and multiple dots" {
  run path.extension 'archive.tar.gz'
  [ "${output}" = '.gz' ]
  run path.extension '.profile'
  [ -z "${output}" ]
  run path.extension '.config.json'
  [ "${output}" = '.json' ]
  run path.extension 'name.'
  [ "${output}" = '.' ]
}

@test "normalize and relative are lexical and portable" {
  run path.normalize '/one//two/../three/.'
  [ "${output}" = '/one/three' ]
  run path.normalize '../../one/../two'
  [ "${output}" = '../../two' ]

  run path.relative '/one/two' '/one/three/four'
  [ "${output}" = '../three/four' ]
  run path.relative 'one/two' 'one/two'
  [ "${output}" = '.' ]
  run path.relative '/one' 'one'
  [ "${status}" -eq 64 ]
}

@test "configuration home follows XDG rules" {
  XDG_CONFIG_HOME='/custom config'
  run path.config-home
  [ "${output}" = '/custom config' ]

  unset XDG_CONFIG_HOME
  HOME='/Users/example'
  run path.config-home
  [ "${output}" = '/Users/example/.config' ]

  XDG_CONFIG_HOME='relative'
  run path.config-home
  [ "${status}" -eq 64 ]
}

@test "system functions report the current environment" {
  run system.operating-system
  [ "${status}" -eq 0 ]
  [[ "${output}" = 'darwin' || "${output}" = 'linux' ]]

  HOSTNAME='stale-host'
  hostname() { printf 'fixed-host\n'; }
  run system.host-name
  [ "${output}" = 'fixed-host' ]
}

@test "sleep controls use the platform root helper" {
  local operating_system='linux'
  system.operating-system() { printf '%s\n' "${operating_system}"; }
  shell.command.require() { [[ "$1" == systemctl || "$1" == pmset ]]; }
  shell.command.run-as-root() { printf '%s\n' "$*" >>"${BATS_TEST_TMPDIR}/root-commands"; }

  run system.disable-sleep
  [ "${status}" -eq 0 ]
  [ "$(<"${BATS_TEST_TMPDIR}/root-commands")" = 'systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target' ]

  : >"${BATS_TEST_TMPDIR}/root-commands"
  run system.enable-sleep
  [ "${status}" -eq 0 ]
  [ "$(<"${BATS_TEST_TMPDIR}/root-commands")" = 'systemctl unmask sleep.target suspend.target hibernate.target hybrid-sleep.target' ]

  operating_system='darwin'
  : >"${BATS_TEST_TMPDIR}/root-commands"
  run system.disable-sleep
  [ "${status}" -eq 0 ]
  [ "$(<"${BATS_TEST_TMPDIR}/root-commands")" = 'pmset -a sleep 0' ]

  run system.disable-sleep unexpected
  [ "${status}" -eq 64 ]
}

@test "shell and terminal predicates validate arguments" {
  sample.function() {
    :
  }
  shell.is-function-defined sample.function
  ! shell.is-function-defined printf || false

  run shell.is-function-defined
  [ "${status}" -eq 64 ]

  run terminal.is-available unexpected
  [ "${status}" -eq 64 ]
}
