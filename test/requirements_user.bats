#!/usr/bin/env bats

load test_helper
bats_require_minimum_version 1.5.0

@test "command existence handles commands functions and unknown names" {
  sample.command() {
    :
  }
  shell.command.exists printf
  shell.command.exists sample.command
  ! shell.command.exists command-that-does-not-exist || false

  run shell.command.exists ''
  [ "${status}" -eq 64 ]
}

@test "command requirement returns unavailable status with a diagnosis" {
  run shell.command.require command-that-does-not-exist
  [ "${status}" -eq 69 ]
  [[ "${output}" == *'Required command is unavailable'* ]]
}

@test "run-as-root validates an empty command" {
  run shell.command.run-as-root
  [ "${status}" -eq 64 ]
}

@test "root variants pass exact argument values to the standalone file" {
  shell.command.run-as-root() {
    printf '%s\n' "$@"
  }

  run file.append-text-as-root '/protected file' $'text\nvalue'
  [ "${status}" -eq 0 ]
  [[ "${output}" == *$'append-text\n/protected file\ntext\nvalue' ]]

  run file.replace-text-as-root '/protected file' '^name=' 'name=value'
  [[ "${output}" == *$'replace-text\n/protected file\n^name=\nname=value' ]]

  run file.replace-text-in-files-as-root '^name=' 'name=value' '/first file' '/second file'
  [[ "${output}" == *$'replace-text-in-files\n^name=\nname=value\n/first file\n/second file' ]]

  run file.replace-or-append-text-as-root '/protected file' '^name=' 'name=value'
  [[ "${output}" == *$'replace-or-append-text\n/protected file\n^name=\nname=value' ]]
}

@test "JSON and option requirements enforce one selected value" {
  json.require-present Field value
  json.require-present Field false
  option.require-single First value Second ''

  run json.require-present Field null
  [ "${status}" -eq 64 ]
  run option.require-single First '' Second ''
  [ "${status}" -eq 64 ]
  run option.require-single First value
  [ "${status}" -eq 64 ]
}

@test "user queries return the effective account" {
  run user.name
  [ "${status}" -eq 0 ]
  [ -n "${output}" ]

  run user.primary-group
  [ "${status}" -eq 0 ]
  [ -n "${output}" ]

  user.exists "$(id -un)"
  ! user.exists bashstock-user-that-does-not-exist || false

  if [[ "${EUID}" -eq 0 ]]; then
    user.is-root
  else
    ! user.is-root || false
  fi
}

@test "user creation functions validate account types before escalation" {
  run user.create-system service
  [ "${status}" -eq 64 ]
  run user.create-login _service 'Service Account'
  [ "${status}" -eq 64 ]
  run user.create-login user 'Bad:Name'
  [ "${status}" -eq 64 ]
}

@test "valid user creation requests dispatch to the operating-system provider" {
  user.exists() {
    return 1
  }
  terminal.is-available() {
    return 0
  }
  shell.command.run-as-root() {
    printf '%s\n' "$@"
  }

  run user.create-system _service
  [ "${status}" -eq 0 ]
  [[ "${output}" == *$'create-system-user\n_service' ]]

  run --separate-stderr user.create-login developer 'Developer Name'
  [ "${status}" -eq 0 ]
  [[ "${output}" == *$'create-login-user\ndeveloper\nDeveloper Name' ]]
}

@test "recursive ownership validates the path before escalation" {
  run path.change-owner-recursively \
    "${BATS_TEST_TMPDIR}/missing" "$(id -un)"
  [ "${status}" -eq 66 ]
}

@test "login creation explains missing arguments invalid names and existing accounts before escalation" {
  _bashstock.run-as-root() { touch "${BATS_TEST_TMPDIR}/escalated"; }
  run user.create-login
  [ "${status}" -eq 64 ]
  [[ "${output}" == *"Usage: user.create-login NAME FULL_NAME"* ]]
  run user.create-login alice
  [ "${status}" -eq 64 ]
  [[ "${output}" == *"Usage: user.create-login NAME FULL_NAME"* ]]
  run user.create-login alice 'Alice Example' extra
  [ "${status}" -eq 64 ]
  [[ "${output}" == *"Usage: user.create-login NAME FULL_NAME"* ]]
  run user.create-login Alice 'Alice Example'
  [ "${status}" -eq 64 ]
  [[ "${output}" == *'The login name must start with a lowercase letter'* ]]
  run user.create-login alice 'Bad:Name'
  [ "${status}" -eq 64 ]
  [[ "${output}" == *'The full name must be nonempty'* ]]
  user.exists() { return 0; }
  run user.create-login alice 'Alice Example'
  [ "${status}" -eq 73 ]
  [[ "${output}" == *'The account already exists: alice'* ]]
  [ ! -e "${BATS_TEST_TMPDIR}/escalated" ]
}

@test "login creation reports missing terminals success and root helper failures" {
  user.exists() { return 1; }
  terminal.is-available() { return 1; }
  _bashstock.run-as-root() { touch "${BATS_TEST_TMPDIR}/escalated"; }
  run user.create-login alice 'Alice Example'
  [ "${status}" -eq 66 ]
  [[ "${output}" == *'A controlling terminal is required'* ]]
  [ ! -e "${BATS_TEST_TMPDIR}/escalated" ]

  terminal.is-available() { return 0; }
  run user.create-login alice 'Alice Example'
  [ "${status}" -eq 0 ]
  [[ "${output}" == *'Created administrator account: alice'* ]]

  _bashstock.run-as-root() { return 77; }
  run user.create-login alice 'Alice Example'
  [ "${status}" -eq 77 ]
  [[ "${output}" == *'Account creation failed with status 77: alice'* ]]
  [[ "${output}" != *'Created administrator account:'* ]]
}
