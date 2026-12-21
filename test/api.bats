#!/usr/bin/env bats

load test_helper

@test "every selected public function is implemented" {
  local expected=''
  local function_name=''
  expected="$(
    {
      awk '/^## 採用する関数$/{on=1; next} /^## 採用しない名前付き関数$/{on=0} on' \
        "${PROJECT_ROOT}/docs/explanation/function-selection/pure-bash-bible.md"
      awk '/^## 採用するモジュール$/{on=1; next} /^## 採用しないモジュール$/{on=0} on' \
        "${PROJECT_ROOT}/docs/explanation/function-selection/lobash.md"
      awk '/^## 採用する関数$/{on=1; next} /^## 対応環境の検証$/{on=0} on' \
        "${PROJECT_ROOT}/docs/explanation/function-selection/bash-commons.md"
      awk '/^## 採用する関数$/{on=1; next} /^## /{on=0} on' \
        "${PROJECT_ROOT}/docs/explanation/function-selection/util-scripts.md"
    } |
      # The second column names the functions. Other columns also quote dotted
      # file names, hosts, and configuration keys, which are not functions.
      python3 -c '
import re, sys
for line in sys.stdin:
    cells = line.split("|")
    if len(cells) > 3:
        for name in re.findall(r"`([a-z][a-z0-9-]*(?:\.[a-z0-9][a-z0-9-]*)+)[ `]", cells[2]):
            print(name)
' |
      sort -u
  )"

  [ -n "${expected}" ]

  while IFS= read -r function_name; do
    [ -n "${function_name}" ]
    declare -F "${function_name}" >/dev/null
  done <<<"${expected}"
}

@test "regular expression functions use the regex namespace" {
  declare -F regex.is-match >/dev/null
  declare -F regex.capture-group >/dev/null
  declare -F regex.capture-groups >/dev/null

  ! declare -F string.is-match >/dev/null || false
  ! declare -F string.capture-group >/dev/null || false
  ! declare -F string.capture-groups >/dev/null
}

@test "the library loads every standard module by default" {
  declare -F aws.instance-id >/dev/null
  declare -F aws.auto-scaling-group >/dev/null
  declare -F git.commit.edit >/dev/null
  declare -F net.ip.set-static >/dev/null
}

@test "Git editing and base branch commands use their public operation names" {
  declare -F git.commit.edit >/dev/null
  declare -F git.pull-base >/dev/null
  declare -F git.rebase-base >/dev/null

  ! declare -F git.commit.edit-via-rebase >/dev/null || false
  ! declare -F git.pull-base-branch >/dev/null || false
  ! declare -F git.rebase-base-branch >/dev/null || false
}

@test "public mutation names do not encode mandatory administrator execution" {
  declare -F file.append-text >/dev/null
  declare -F file.replace-text >/dev/null
  declare -F file.replace-all-text >/dev/null
  declare -F file.replace-text-in-files >/dev/null
  declare -F file.replace-all-text-in-files >/dev/null
  declare -F file.replace-text-or-append >/dev/null
  declare -F user.create-system >/dev/null
  declare -F user.create-login >/dev/null
  declare -F path.change-owner-recursively >/dev/null

  declare -F file.append-text-as-root >/dev/null
  declare -F file.replace-text-as-root >/dev/null
  declare -F file.replace-all-text-as-root >/dev/null
  declare -F file.replace-text-in-files-as-root >/dev/null
  declare -F file.replace-all-text-in-files-as-root >/dev/null
  ! declare -F file.replace-all-text-or-append >/dev/null || false
  ! declare -F user.create-system-as-root >/dev/null || false
  ! declare -F user.create-login-as-root >/dev/null || false
  ! declare -F path.change-owner-recursively-as-root >/dev/null
}
