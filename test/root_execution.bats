#!/usr/bin/env bats

load test_helper

@test "file operation names preserve argument boundaries and literal values" {
  file.append-text() { printf '<%s>' "$@"; }
  file.replace-text() { printf '<%s>' "$@"; }
  file.replace-text-in-files() { printf '<%s>' "$@"; }
  file.replace-or-append-text() { printf '<%s>' "$@"; }
  file.replace-matches() { printf '<%s>' "$@"; }

  run _bashstock.dispatch-root append-text '/protected file' $'text\nvalue'
  [ "${status}" -eq 0 ]
  [ "${output}" = $'</protected file><text\nvalue>' ]

  run _bashstock.dispatch-root replace-text '/protected file' '^name=' ''
  [ "${status}" -eq 0 ]
  [ "${output}" = '</protected file><^name=><>' ]

  run _bashstock.dispatch-root replace-text-in-files '^name=' '$(false); *' '/first file' '/second file'
  [ "${status}" -eq 0 ]
  [ "${output}" = '<^name=><$(false); *></first file></second file>' ]

  run _bashstock.dispatch-root replace-or-append-text '/protected file' '^name=' 'name=value'
  [ "${status}" -eq 0 ]
  [ "${output}" = '</protected file><^name=><name=value>' ]

  run _bashstock.dispatch-root replace-matches '/protected file' '^(name)=' '\1: '
  [ "${status}" -eq 0 ]
  [ "${output}" = '</protected file><^(name)=><\1: >' ]
}

@test "account and ownership operations validate inputs before reaching the provider" {
  user.exists() { return 1; }
  terminal.is-available() { return 0; }
  _platform.create-system-user() { printf '<%s>' "$@"; }
  _platform.create-login-user() { printf '<%s>' "$@"; }
  _platform.change-owner-recursively() { printf '<%s>' "$@"; }

  run _bashstock.dispatch-root create-system-user _service
  [ "${status}" -eq 0 ]
  [ "${output}" = '<_service>' ]

  run _bashstock.dispatch-root create-login-user developer 'Developer Name'
  [ "${status}" -eq 0 ]
  [ "${output}" = '<developer><Developer Name>' ]

  run _bashstock.dispatch-root change-owner-recursively "${BATS_TEST_TMPDIR}" developer staff
  [ "${status}" -eq 0 ]
  [ "${output}" = "<${BATS_TEST_TMPDIR}><developer><staff>" ]

  run _bashstock.dispatch-root create-system-user invalid
  [ "${status}" -eq 64 ]
  [ "${output}" = '' ]

  run _bashstock.dispatch-root create-login-user developer 'Bad:Name'
  [ "${status}" -eq 64 ]
  [[ "${output}" == *'The full name must be nonempty'* ]]

  run _bashstock.dispatch-root change-owner-recursively "${BATS_TEST_TMPDIR}/missing" developer
  [ "${status}" -eq 66 ]
  [ "${output}" = '' ]
}

@test "the operation dispatcher rejects unknown names and missing arguments" {
  run _bashstock.dispatch-root unknown-operation
  [ "${status}" -eq 64 ]
  run _bashstock.dispatch-root file.append-text '/protected file' text
  [ "${status}" -eq 64 ]
  run _bashstock.dispatch-root
  [ "${status}" -eq 64 ]
  run _bashstock.dispatch-root create-system-user
  [ "${status}" -eq 64 ]
  run _bashstock.dispatch-root create-login-user
  [ "${status}" -eq 64 ]
}

@test "direct execution rejects missing or unknown modes and operations" {
  run bash "${PROJECT_ROOT}/dist/bashstock.sh"
  [ "${status}" -eq 64 ]
  run bash "${PROJECT_ROOT}/dist/bashstock.sh" append-text "${BATS_TEST_TMPDIR}/file" text
  [ "${status}" -eq 64 ]
  run bash "${PROJECT_ROOT}/dist/bashstock.sh" --internal-root
  [ "${status}" -eq 64 ]
  run bash "${PROJECT_ROOT}/dist/bashstock.sh" --internal-root unknown-operation
  [ "${status}" -eq 64 ]
  [ ! -e "${BATS_TEST_TMPDIR}/file" ]
}

@test "direct execution enforces root privileges and ignores inherited loader state" {
  local file="${BATS_TEST_TMPDIR}/standalone file.sh"
  local target="${BATS_TEST_TMPDIR}/target file"
  cp "${PROJECT_ROOT}/dist/bashstock.sh" "${file}"
  chmod 644 "${file}"

  run env BASHSTOCK_ROOT=/missing _BASHSTOCK_FILE=/missing _BASHSTOCK_LOADED=1 \
    bash "${file}" --internal-root append-text "${target}" $'first\nsecond'
  if [[ "${EUID}" -eq 0 ]]; then
    [ "${status}" -eq 0 ]
    [ "$(<"${target}")" = $'first\nsecond' ]
  else
    [ "${status}" -eq 77 ]
    [ ! -e "${target}" ]
  fi
  [ "${output}" = '' ]
}

@test "root callers can perform file operations using only the standalone file" {
  [[ "${EUID}" -eq 0 ]] || skip 'requires a root test process'
  local file="${BATS_TEST_TMPDIR}/standalone file.sh"
  local target="${BATS_TEST_TMPDIR}/target file"
  cp "${PROJECT_ROOT}/dist/bashstock.sh" "${file}"
  chmod 644 "${file}"

  run bash -euo pipefail -c '
    source "$1"
    file.append-text-as-root "$2" "name=old"
    file.replace-text-as-root "$2" "old" "new"
    file.replace-or-append-text-as-root "$2" "^other=" "other=value"
    file.replace-text-in-files-as-root "value" "updated" "$2"
  ' _ "${file}" "${target}"
  [ "${status}" -eq 0 ]
  [ "$(<"${target}")" = $'name=new\nother=updated' ]
}

@test "privilege escalation without a controlling terminal never requests password input" {
  [[ "${EUID}" -ne 0 ]] || skip 'requires an unprivileged test process'
  terminal.is-available() { return 1; }
  sudo() { printf '<%s>' "$@" >>"${BATS_TEST_TMPDIR}/sudo-args"; }

  shell.command.run-as-root printf '%s' value </dev/null
  [ "$(<"${BATS_TEST_TMPDIR}/sudo-args")" = '<-n><--><true><-n><--><printf><%s><value>' ]

  sudo() { return 1; }
  run shell.command.run-as-root printf '%s' value </dev/null
  [ "${status}" -eq 77 ]
  [[ "${output}" == *'sudo authentication is required.'* ]]
}
