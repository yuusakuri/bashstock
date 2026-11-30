#!/usr/bin/env bats

load test_helper

@test "the selected platform provider defines every internal operation" {
  declare -F _platform.create-system-user >/dev/null
  declare -F _platform.create-login-user >/dev/null
  declare -F _platform.change-owner-recursively >/dev/null
}

@test "the Ubuntu provider creates a non-login system account" {
  source "${PROJECT_ROOT}/src/os-ubuntu.sh"
  useradd() {
    printf '%s\n' "$*"
  }

  run _platform.create-system-user _service
  [ "${status}" -eq 0 ]
  [ "${output}" = '--system --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin _service' ]
}

@test "the Fedora provider creates a non-login system account" {
  source "${PROJECT_ROOT}/src/os-fedora.sh"
  useradd() {
    printf '%s\n' "$*"
  }

  run _platform.create-system-user _service
  [ "${status}" -eq 0 ]
  [ "${output}" = '--system --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin _service' ]
}

@test "the macOS provider creates a role account in the reserved UID range" {
  source "${PROJECT_ROOT}/src/os-darwin.sh"
  dscl() {
    printf '_existing 451\n'
  }
  sysadminctl() {
    printf '%s\n' "$*" >"${BATS_TEST_TMPDIR}/sysadminctl-arguments"
  }

  run _platform.create-system-user _service
  [ "${status}" -eq 0 ]
  run command cat "${BATS_TEST_TMPDIR}/sysadminctl-arguments"
  [[ "${output}" == *'-addUser _service -UID 450'* ]]
  [[ "${output}" == *'-roleAccount'* ]]
}

@test "a macOS login account is an administrator with the invoking user's shell and Secure Token" {
  source "${PROJECT_ROOT}/src/os-darwin.sh"
  local fake_shell="${BATS_TEST_TMPDIR}/zsh"
  printf '#!/bin/sh\n' >"${fake_shell}"
  chmod +x "${fake_shell}"
  system.operating-system() { printf 'darwin\n'; }
  dscl() { [[ "$3" == '/Users/alice' && "$4" == 'UserShell' ]] && printf 'UserShell: %s\n' "${fake_shell}"; }
  dseditgroup() { [[ "$4" == 'alice' ]]; }
  sysadminctl() { printf 'Secure token is %s for user %s\n' "${TOKEN:-ENABLED}" "$2" >&2; }

  SUDO_USER=alice run _platform.login-user-options
  [ "${status}" -eq 0 ]
  [ "${output}" = "$(printf '%s\n' -shell "${fake_shell}" -admin -adminUser alice -adminPassword -)" ]

  # An administrator without a Secure Token cannot grant one.
  TOKEN=DISABLED SUDO_USER=alice run _platform.login-user-options
  [ "${output}" = "$(printf '%s\n' -shell "${fake_shell}" -admin)" ]

  # The account is an administrator even when the invoking user is not; an unusable shell falls back to zsh.
  SUDO_USER=bob run _platform.login-user-options
  [ "${output}" = $'-shell\n/bin/zsh\n-admin' ]

  # Without an invoking user, or when it is root, the account is still an administrator.
  SUDO_USER='' run _platform.login-user-options
  [ "${output}" = $'-shell\n/bin/zsh\n-admin' ]
  SUDO_USER=root run _platform.login-user-options
  [ "${output}" = $'-shell\n/bin/zsh\n-admin' ]
}

@test "Ubuntu and Fedora login accounts join the installer's administrator groups with the invoking user's shell" {
  local fake_shell="${BATS_TEST_TMPDIR}/zsh"
  printf '#!/bin/sh\n' >"${fake_shell}"
  chmod +x "${fake_shell}"
  USERADD_LOG="${BATS_TEST_TMPDIR}/useradd.log"
  system.operating-system() { printf 'linux\n'; }
  getent() {
    case "$1 $2" in
      'passwd alice') printf 'alice:x:1000:1000:Alice:/home/alice:%s\n' "${fake_shell}" ;;
      'group sudo' | 'group adm' | 'group users' | 'group wheel') printf '%s:x:27:\n' "$2" ;;
      *) return 2 ;;
    esac
  }
  useradd() { printf '%s\n' "$*" >"${USERADD_LOG}"; }
  # Password entry cannot run without a terminal, so the account is rolled back.
  passwd() { return 1; }
  userdel() { :; }

  source "${PROJECT_ROOT}/src/os-ubuntu.sh"
  SUDO_USER=alice run _platform.create-login-user developer 'Developer Name'
  [ "$(<"${USERADD_LOG}")" = "--create-home --home-dir /home/developer --shell ${fake_shell} --comment Developer Name --groups adm,sudo,users developer" ]
  SUDO_USER='' run _platform.create-login-user developer 'Developer Name'
  [ "$(<"${USERADD_LOG}")" = '--create-home --home-dir /home/developer --shell /bin/bash --comment Developer Name --groups adm,sudo,users developer' ]

  source "${PROJECT_ROOT}/src/os-fedora.sh"
  SUDO_USER=alice run _platform.create-login-user developer 'Developer Name'
  [ "$(<"${USERADD_LOG}")" = "--create-home --home-dir /home/developer --shell ${fake_shell} --comment Developer Name --groups wheel developer" ]
}

@test "macOS login creation verifies the account and administrator membership even when sysadminctl exits zero" {
  local script="${BATS_TEST_TMPDIR}/create-user.sh"
  cat >"${script}" <<'SH'
source "$1"
source "$2/src/os-darwin.sh"
_platform.login-user-options() { printf '%s\n' -shell /bin/zsh -admin; }
dscl() { :; }
user.exists() { [[ "${ACCOUNT_EXISTS}" == 1 ]]; }
id() { [[ "${ACCOUNT_EXISTS}" == 1 ]]; }
dseditgroup() { [[ "${IS_ADMIN}" == 1 ]]; }
sysadminctl() {
  case "$1" in
    -addUser) return 0 ;;
    -secureTokenStatus) printf 'Secure token is ENABLED\n' >&2 ;;
    -deleteUser) touch "${ROLLBACK_LOG}" ;;
  esac
}
_platform.create-login-user developer 'Developer Name'
SH
  export ACCOUNT_EXISTS=0 IS_ADMIN=0 ROLLBACK_LOG="${BATS_TEST_TMPDIR}/rolled-back"
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" bash "${script}" \
    "${PROJECT_ROOT}/dist/bashstock.sh" "${PROJECT_ROOT}"
  [ "${status}" -eq 73 ]
  [ ! -e "${ROLLBACK_LOG}" ]

  export ACCOUNT_EXISTS=1
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" bash "${script}" \
    "${PROJECT_ROOT}/dist/bashstock.sh" "${PROJECT_ROOT}"
  [ "${status}" -eq 73 ]
  [ -e "${ROLLBACK_LOG}" ]

  rm "${ROLLBACK_LOG}"
  export IS_ADMIN=1
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" bash "${script}" \
    "${PROJECT_ROOT}/dist/bashstock.sh" "${PROJECT_ROOT}"
  [ "${status}" -eq 0 ]
  [ ! -e "${ROLLBACK_LOG}" ]
}
