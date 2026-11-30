#!/usr/bin/env bats

load test_helper

# @description Put a sudo stub on PATH that records arguments and executes only the test's command.
prepare_sudo() {
  [[ "${EUID}" -ne 0 ]] || skip 'requires an unprivileged test process'
  export SUDO_LOG="${BATS_TEST_TMPDIR}/sudo.log"
  mkdir -p "${BATS_TEST_TMPDIR}/bin"
  cat >"${BATS_TEST_TMPDIR}/bin/sudo" <<'SH'
#!/usr/bin/env bash
printf '<%s>' "$@" >>"${SUDO_LOG}"
printf '\n' >>"${SUDO_LOG}"
if [[ "$1" == -v ]]; then exit "${SUDO_VALIDATION_STATUS:-0}"; fi
[[ "$1" != -n ]] || shift
[[ "$1" != -- ]] || shift
exec "$@"
SH
  chmod +x "${BATS_TEST_TMPDIR}/bin/sudo"
  export PATH="${BATS_TEST_TMPDIR}/bin:${PATH}"
}

@test "Zsh wrapper requests sudo authentication in its noninteractive Bash child" {
  command -v zsh >/dev/null || skip 'zsh is unavailable'
  prepare_sudo
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" zsh -f -c '
    _bashstock_file="$1"
    _bashstock() { bash -c '\''source "$1" && "${@:2}"'\'' bashstock "${_bashstock_file}" "$@"; }
    _bashstock command.run-as-root printf "<%s>" "literal value"
  ' _ "${PROJECT_ROOT}/dist/bashstock.sh"
  [ "${status}" -eq 0 ]
  [ "${output}" = '<literal value>' ]
  [ "$(<"${SUDO_LOG}")" = $'<-v>\n<--><printf><<%s>><literal value>' ]
}

@test "failed terminal authentication does not execute the protected command" {
  prepare_sudo
  export SUDO_VALIDATION_STATUS=1
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" bash -c '
    source "$1"
    command.run-as-root touch "$2"
  ' _ "${PROJECT_ROOT}/dist/bashstock.sh" "${BATS_TEST_TMPDIR}/protected"
  [ "${status}" -eq 77 ]
  [[ "${output}" == *'sudo authentication failed'* ]]
  [ "$(<"${SUDO_LOG}")" = '<-v>' ]
  [ ! -e "${BATS_TEST_TMPDIR}/protected" ]
}

@test "redirected input keeps sudo noninteractive even with a controlling terminal" {
  prepare_sudo
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" bash -c '
    source "$1"
    command.run-as-root printf "%s" value </dev/null
  ' _ "${PROJECT_ROOT}/dist/bashstock.sh"
  [ "${status}" -eq 0 ]
  [ "${output}" = value ]
  [ "$(<"${SUDO_LOG}")" = $'<-n><--><true>\n<-n><--><printf><%s><value>' ]
}

@test "terminal availability rejects a process without a controlling terminal" {
  run python3 - "${PROJECT_ROOT}/dist/bashstock.sh" <<'PY'
import subprocess
import sys
result = subprocess.call(["bash", "-c", 'source "$1"; terminal.is-available', "_", sys.argv[1]],
                         start_new_session=True, stdin=subprocess.DEVNULL)
sys.exit(result)
PY
  [ "${status}" -eq 1 ]
  [ "${output}" = '' ]
}

@test "CA installation requests sudo authentication without a preceding sudo -v" {
  prepare_sudo
  local keychain="${BATS_TEST_TMPDIR}/System.keychain" certificate="${BATS_TEST_TMPDIR}/trusted.crt"
  touch "${keychain}" "${certificate}"
  cat >"${BATS_TEST_TMPDIR}/bin/security" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >"${SUDO_LOG}.security"
SH
  chmod +x "${BATS_TEST_TMPDIR}/bin/security"
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" bash -c '
    source "$1"
    _platform.identifier() { printf "darwin\n"; }
    certificate.install-ca "$2" "$3"
  ' _ "${PROJECT_ROOT}/dist/bashstock.sh" "${certificate}" "${keychain}"
  [ "${status}" -eq 0 ]
  [ "$(head -n 1 "${SUDO_LOG}")" = '<-v>' ]
  [ "$(<"${SUDO_LOG}.security")" = "add-trusted-cert -d -r trustRoot -k ${keychain} ${certificate}" ]
}
