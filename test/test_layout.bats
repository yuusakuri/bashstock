#!/usr/bin/env bats

load test_helper
bats_require_minimum_version 1.5.0

@test "every integration test states its needs before it changes the machine" {
  local file='' first='' second='' failures=''
  for file in "${PROJECT_ROOT}"/test/integration/*.sh; do
    # The first two commands after set load the checks and run them.
    first="$(awk '/^set -/ { found = 1; next } found && !/^[[:space:]]*(#|$)/ { print; exit }' "${file}")"
    second="$(awk '/^set -/ { found = 1; next } found && !/^[[:space:]]*(#|$)/ { if (++count == 2) { print; exit } }' "${file}")"
    [[ "${first}" == 'source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"' && "${second}" == 'integration.require '* ]] ||
      failures+="${file##*/}"$'\n'
  done
  [ -z "${failures}" ]
}

@test "every container test that runs apt prepares it for an unreachable Ubuntu archive" {
  local file='' missing=''
  for file in "${PROJECT_ROOT}"/test/integration/*.sh; do
    # Runner tests use the runner's own mirror; container tests reach the Ubuntu archive.
    # Tests that run as the sudo user use a container that boot-systemd-container.sh prepared as root.
    grep -Eq '^integration\.require .*\bcontainer\b.*\broot\b' "${file}" || continue
    grep -q 'apt-get' "${file}" || continue
    grep -q '^integration\.prepare-apt$' "${file}" || missing+="${file##*/}"$'\n'
  done
  # The device-name test builds its Ubuntu image with apt as well.
  grep -q 'integration.prepare-apt' "${PROJECT_ROOT}/test/integration/host-name-containers.sh" ||
    missing+=host-name-containers.sh$'\n'
  [ -z "${missing}" ]
}

@test "every test script that a workflow runs exists" {
  local name='' missing=''
  while IFS= read -r name; do
    [[ -f "${PROJECT_ROOT}/test/integration/${name}" ]] || missing+="${name}"$'\n'
  done < <(grep -ohE '(integration/|bash )[a-z0-9-]+\.sh\b' "${PROJECT_ROOT}"/.github/workflows/*.yml |
    sed -E 's/^(integration\/|bash )//' | sort -u)
  while IFS= read -r name; do
    [[ -f "${PROJECT_ROOT}/${name}" ]] || missing+="${name}"$'\n'
  done < <(grep -ohE '\bscripts/[a-z0-9-]+' "${PROJECT_ROOT}"/.github/workflows/*.yml | sort -u)
  [ -z "${missing}" ]
}

@test "an integration test reports every missing need and changes nothing" {
  local script="${BATS_TEST_TMPDIR}/needs.sh"
  cp "${PROJECT_ROOT}/test/integration/lib.bash" "${BATS_TEST_TMPDIR}/lib.bash"
  cat >"${script}" <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require command=bashstock-missing-command variable=BASHSTOCK_MISSING_VARIABLE
touch "${BATS_TEST_TMPDIR}/changed"
SCRIPT
  run --separate-stderr env -u BASHSTOCK_MISSING_VARIABLE bash "${script}"
  [ "${status}" -eq 69 ]
  [[ "${output}" == 'integration: needs.sh on '* ]]
  [[ "${stderr}" == *'  - the bashstock-missing-command command'*'  - the BASHSTOCK_MISSING_VARIABLE environment variable'* ]]
  [ ! -e "${BATS_TEST_TMPDIR}/changed" ]

  run bash -c 'source "$1"; integration.require unknown-need' bash "${BATS_TEST_TMPDIR}/lib.bash"
  [ "${status}" -eq 64 ]
}

@test "CI uses one macOS runner for each run" {
  # macOS runners are scarce, so each extra macOS job adds another long wait.
  local count=0
  count="$(grep -vE '^[[:space:]]*#' "${PROJECT_ROOT}/.github/workflows/ci.yml" | grep -cE '\bmacos-(latest|[0-9]+)')"
  [ "${count}" -eq 1 ]
}
