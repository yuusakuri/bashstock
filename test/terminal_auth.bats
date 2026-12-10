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
# Without SUDO_NOPASSWD=1, sudo -n fails as if a password were needed.
if [[ "$1" == -n ]]; then [[ "${SUDO_NOPASSWD:-0}" == 1 ]] || exit 1; shift; fi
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
    _bashstock shell.command.run-as-root printf "<%s>" "literal value"
  ' _ "${PROJECT_ROOT}/dist/bashstock.sh"
  [ "${status}" -eq 0 ]
  [ "${output}" = '<literal value>' ]
  [ "$(<"${SUDO_LOG}")" = $'<-n><--><true>\n<-v>\n<--><printf><<%s>><literal value>' ]
}

@test "failed terminal authentication does not execute the protected command" {
  prepare_sudo
  export SUDO_VALIDATION_STATUS=1
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" bash -c '
    source "$1"
    shell.command.run-as-root touch "$2"
  ' _ "${PROJECT_ROOT}/dist/bashstock.sh" "${BATS_TEST_TMPDIR}/protected"
  [ "${status}" -eq 77 ]
  [[ "${output}" == *'sudo authentication failed'* ]]
  [ "$(<"${SUDO_LOG}")" = $'<-n><--><true>\n<-v>' ]
  [ ! -e "${BATS_TEST_TMPDIR}/protected" ]
}

@test "redirected input still allows sudo authentication through the controlling terminal" {
  prepare_sudo
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" bash -c '
    source "$1"
    shell.command.run-as-root printf "%s" value </dev/null
  ' _ "${PROJECT_ROOT}/dist/bashstock.sh"
  [ "${status}" -eq 0 ]
  [ "${output}" = value ]
  [ "$(<"${SUDO_LOG}")" = $'<-n><--><true>\n<-v>\n<--><printf><%s><value>' ]
}

@test "a passwordless sudo rule skips sudo -v, which would still ask for a password" {
  prepare_sudo
  export SUDO_NOPASSWD=1
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" bash -c '
    source "$1"
    shell.command.run-as-root printf "%s" value
  ' _ "${PROJECT_ROOT}/dist/bashstock.sh"
  [ "${status}" -eq 0 ]
  [ "${output}" = value ]
  [ "$(<"${SUDO_LOG}")" = $'<-n><--><true>\n<--><printf><%s><value>' ]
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
    security.certificate.install-ca "$2" "$3"
  ' _ "${PROJECT_ROOT}/dist/bashstock.sh" "${certificate}" "${keychain}"
  [ "${status}" -eq 0 ]
  [ "$(sed -n 2p "${SUDO_LOG}")" = '<-v>' ]
  [ "$(<"${SUDO_LOG}.security")" = "add-trusted-cert -d -r trustRoot -k ${keychain} ${certificate}" ]
}

@test "parent-shell sudo authentication is not required by a child with its own authentication scope" {
  prepare_sudo
  cat >"${BATS_TEST_TMPDIR}/bin/sudo" <<'SH'
#!/usr/bin/env bash
printf '<%s>' "$@" >>"${SUDO_LOG}"
printf '\n' >>"${SUDO_LOG}"
if [[ "$1" == -v ]]; then touch "${SUDO_LOG}.${PPID}"; exit 0; fi
[[ -f "${SUDO_LOG}.${PPID}" ]] || exit 1
[[ "$1" != -n ]] || shift
[[ "$1" != -- ]] || shift
exec "$@"
SH
  run python3 "${PROJECT_ROOT}/test/run-with-terminal.py" bash -c '
    sudo -v
    bash -c '\''source "$1"; shell.command.run-as-root printf "%s" scoped'\'' _ "$1" </dev/null
  ' _ "${PROJECT_ROOT}/dist/bashstock.sh"
  [ "${status}" -eq 0 ]
  [ "${output}" = scoped ]
  [ "$(grep -c '^<-v>$' "${SUDO_LOG}")" -eq 2 ]
}

@test "keep-alive renews credentials while the Zsh caller runs, not only its own Bash process" {
  local log="${BATS_TEST_TMPDIR}/kill.log"
  shell.command.require() { return 0; }
  shell.command.run-as-root() { return 0; }
  kill() { printf '%s\n' "$*" >>"${log}"; return 1; }
  BASHSTOCK_CALLER_PID=4242 security.sudo.start-keep-alive
  wait
  [ "$(<"${log}")" = '-0 4242' ]
  : >"${log}"
  security.sudo.start-keep-alive
  wait
  [ "$(<"${log}")" = "-0 $$" ]
}

@test "administrator operations share the root runner and keep-alive propagates denied authentication" {
  shell.command.require() { return 0; }
  shell.command.run-as-root() { printf '<%s>' "$@"; return 77; }
  run system.enable-sleep
  [ "${status}" -eq 77 ]
  [[ "${output}" == *'<pmset>'* || "${output}" == *'<systemctl>'* ]]
  run security.sudo.start-keep-alive
  [ "${status}" -eq 77 ]
  [ "${output}" = '<true>' ]
  tcpdump() { return 1; }
  run net.capture-host example.invalid
  [ "${status}" -eq 77 ]
  [[ "${output}" == '<tcpdump><-i><any><host><example.invalid>' ]]
}
