#!/usr/bin/env bats

load test_helper

@test "bashstock.version writes the version of the loaded library" {
  local expected=''
  expected="$(sed -nE "s/^readonly BASHSTOCK_VERSION='([^']*)'$/\1/p" "${PROJECT_ROOT}/src/settings.sh")"
  [ -n "${expected}" ]
  run bashstock.version
  [ "${status}" -eq 0 ]
  [ "${output}" = "${expected}" ]

  run bashstock.version extra
  [ "${status}" -eq 64 ]
}
