#!/usr/bin/env bats

load test_helper

# @description Replace only administrator execution and native naming commands with stateful fixtures.
prepare_names() {
  PLATFORM="$1"
  source "${PROJECT_ROOT}/src/os-${PLATFORM}.sh"
  _platform.identifier() { printf '%s\n' "${PLATFORM}"; }
  shell.command.run-as-root() { "$@"; }
  _bashstock.run-as-root() { _bashstock.dispatch-root "$@"; }
  export NAME_STATE="${BATS_TEST_TMPDIR}/names"
  mkdir -p "${NAME_STATE}"
  local key=''
  for key in ComputerName LocalHostName HostName static transient pretty; do
    printf 'old-%s\n' "${key}" >"${NAME_STATE}/${key}"
  done
  scutil() {
    case "$1" in
      --get)
        [[ "$2" != HostName || -s "${NAME_STATE}/$2" ]] || return 1
        cat "${NAME_STATE}/$2"
        ;;
      --set)
        [[ "${FAIL_KEY:-}" != "$2" || "$3" == old-* || -z "$3" ]] || return 1
        [[ "${IGNORE_KEY:-}" != "$2" ]] || return 0
        if [[ "${LOWER_KEY:-}" == "$2" && "$3" != old-* ]]; then
          printf '%s\n' workstation-01 >"${NAME_STATE}/$2"
        else
          printf '%s\n' "$3" >"${NAME_STATE}/$2"
        fi
        ;;
    esac
  }
  hostnamectl() {
    if [[ "$1" == set-hostname ]]; then
      local key=''
      [[ "${FAIL_SET:-0}" -eq 0 ]] || return 1
      for key in static transient pretty; do
        [[ "${IGNORE_KEY:-}" == "${key}" ]] || printf '%s\n' "$2" >"${NAME_STATE}/${key}"
      done
    elif [[ "$#" -eq 1 ]]; then
      cat "${NAME_STATE}/${1#--}"
    else
      if [[ "$3" != old-* ]]; then
        [[ "${FAIL_SET:-0}" -eq 0 ]] || return 1
        [[ "${IGNORE_KEY:-}" != "${1#--}" ]] || return 0
      fi
      if [[ "${LOWER_KEY:-}" == "${1#--}" && "$3" != old-* ]]; then
        printf '%s\n' workstation-01 >"${NAME_STATE}/${1#--}"
      else
        printf '%s\n' "$3" >"${NAME_STATE}/${1#--}"
      fi
    fi
  }
  # Unit tests never update the host's /etc/hosts.
  grep() { [[ "${*: -1}" != /etc/hosts ]] || return 1; command grep "$@"; }
}

@test "macOS preserves display case and sets lowercase network names on repeated calls" {
  prepare_names darwin
  local attempt='' name=''
  for name in workstation-01 Workstation-01 WORKSTATION-01; do
    for attempt in 1 2; do
      run system.set-host-name "${name}"
      [ "${status}" -eq 0 ]
      [ "$(<"${NAME_STATE}/ComputerName")" = "${name}" ]
      [ "$(<"${NAME_STATE}/LocalHostName")" = workstation-01 ]
      [ "$(<"${NAME_STATE}/HostName")" = workstation-01 ]
    done
  done
}

@test "Ubuntu and Fedora preserve pretty case and set lowercase static and transient names on repeated calls" {
  local platform='' attempt='' name=''
  for platform in ubuntu fedora; do
    prepare_names "${platform}"
    for name in workstation-01 Workstation-01 WORKSTATION-01; do
      for attempt in 1 2; do
        run system.set-host-name "${name}"
        [ "${status}" -eq 0 ]
        [ "$(<"${NAME_STATE}/pretty")" = "${name}" ]
        [ "$(<"${NAME_STATE}/static")" = workstation-01 ]
        [ "$(<"${NAME_STATE}/transient")" = workstation-01 ]
      done
    done
  done
}

@test "device naming rejects invalid names and argument counts before administrator execution" {
  _bashstock.run-as-root() { touch "${BATS_TEST_TMPDIR}/escalated"; }
  local name=''
  for name in '' -bad bad- 'bad name' Bad_Name 'host.example' $'bad\nname' '名前' 'café' \
    aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa; do
    run system.set-host-name "${name}"
    [ "${status}" -eq 64 ]
    [[ "${output}" == *'Use a host name of 1 to 63'* ]]
  done
  run system.set-host-name
  [ "${status}" -eq 64 ]
  run system.set-host-name valid extra
  [ "${status}" -eq 64 ]
  [ ! -e "${BATS_TEST_TMPDIR}/escalated" ]
}

@test "device naming accepts the minimum and maximum name lengths and preserves argument boundaries" {
  _platform.identifier() { printf 'fedora\n'; }
  _bashstock.run-as-root() { printf '<%s>' "$@"; }
  local name=''
  for name in a A 0 aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa \
    AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA; do
    run system.set-host-name "${name}"
    [ "${status}" -eq 0 ]
    [ "${output}" = "<set-host-name><${name}>" ]
  done
}

@test "device naming reports unsupported platforms unavailable commands and denied privileges" {
  _platform.identifier() { printf 'unknown\n'; }
  run system.set-host-name workstation-01
  [ "${status}" -eq 69 ]
  prepare_names darwin
  shell.command.require() { return 69; }
  run system.set-host-name workstation-01
  [ "${status}" -eq 69 ]
  prepare_names ubuntu
  run system.set-host-name workstation-01
  [ "${status}" -eq 69 ]
  _bashstock.run-as-root() { return 77; }
  run system.set-host-name workstation-01
  [ "${status}" -eq 77 ]
}

@test "macOS restores all saved names after a rejected or silently ignored write" {
  prepare_names darwin
  FAIL_KEY=LocalHostName
  run system.set-host-name Workstation-01
  [ "${status}" -eq 74 ]
  local key=''
  for key in ComputerName LocalHostName HostName; do
    [ "$(<"${NAME_STATE}/${key}")" = "old-${key}" ]
  done
  FAIL_KEY=''
  IGNORE_KEY=HostName
  run system.set-host-name Workstation-01
  [ "${status}" -eq 74 ]
  for key in ComputerName LocalHostName HostName; do
    [ "$(<"${NAME_STATE}/${key}")" = "old-${key}" ]
  done
}

@test "Ubuntu and Fedora restore all saved names after a rejected or silently ignored write" {
  local platform='' key=''
  for platform in ubuntu fedora; do
    prepare_names "${platform}"
    FAIL_SET=1
    run system.set-host-name Workstation-01
    [ "${status}" -eq 74 ]
    FAIL_SET=0
    IGNORE_KEY=pretty
    run system.set-host-name Workstation-01
    [ "${status}" -eq 74 ]
    for key in static transient pretty; do
      [ "$(<"${NAME_STATE}/${key}")" = "old-${key}" ]
    done
    IGNORE_KEY=''
  done
}

@test "the privileged dispatcher validates device names before reaching the platform" {
  _platform.set-host-name() { touch "${BATS_TEST_TMPDIR}/called"; }
  run _bashstock.dispatch-root set-host-name 'bad;name'
  [ "${status}" -eq 64 ]
  [ ! -e "${BATS_TEST_TMPDIR}/called" ]
}

@test "Ubuntu local host entry replacement preserves aliases comments and other records" {
  prepare_names ubuntu
  local fixture="${BATS_TEST_TMPDIR}/hosts"
  printf '127.0.0.1 localhost\n127.0.1.1 old-name alias # comment\n192.0.2.1 server\n' >"${fixture}"
  # Redirect only the protected file boundary to the fixture.
  grep() { return 0; }
  file.replace-text() {
    _file.replace-text "${fixture}" "$2" "$3" 0
  }
  file.write-text() { printf '%s' "$2" >"${fixture}"; }
  run system.set-host-name Workstation-01
  [ "${status}" -eq 0 ]
  [ "$(<"${fixture}")" = $'127.0.0.1 localhost\n127.0.1.1 workstation-01 alias # comment\n192.0.2.1 server' ]
}

@test "Linux reads the current name through hostnamectl when hostname is not installed" {
  prepare_names fedora
  command() { [[ "$*" != '-v hostname' ]] || return 1; builtin command "$@"; }
  HOSTNAME=stale-name
  run system.host-name
  [ "${status}" -eq 0 ]
  [ "${output}" = old-transient ]
}

@test "macOS permits an initially unset HostName and restores it after a failed write" {
  prepare_names darwin
  : >"${NAME_STATE}/HostName"
  FAIL_KEY=LocalHostName
  run system.set-host-name workstation-01
  [ "${status}" -eq 74 ]
  [ "$(<"${NAME_STATE}/HostName")" = '' ]
  [ "$(<"${NAME_STATE}/ComputerName")" = old-ComputerName ]
}

@test "display case mismatches fail verification and restore saved names on every platform" {
  local platform='' key=''
  for platform in darwin ubuntu fedora; do
    prepare_names "${platform}"
    LOWER_KEY=pretty
    [[ "${platform}" != darwin ]] || LOWER_KEY=ComputerName
    run system.set-host-name Workstation-01
    [ "${status}" -eq 74 ]
    if [[ "${platform}" == darwin ]]; then
      for key in ComputerName LocalHostName HostName; do
        [ "$(<"${NAME_STATE}/${key}")" = "old-${key}" ]
      done
    else
      for key in static transient pretty; do
        [ "$(<"${NAME_STATE}/${key}")" = "old-${key}" ]
      done
    fi
  done
}
