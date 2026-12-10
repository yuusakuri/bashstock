#!/usr/bin/env bats

load test_helper
bats_require_minimum_version 1.5.0

demo.create() {
  local name=''
  local shell='/bin/bash'
  local force='false'

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --name)
        arg.require-next "$#" "$1" || return 1
        name=$2
        shift 2
        ;;
      --shell)
        arg.require-next "$#" "$1" || return 1
        shell=$2
        shift 2
        ;;
      --force)
        force='true'
        shift
        ;;
      *)
        arg.unknown "$1" || return 1
        ;;
    esac
  done

  arg.require --name "${name}" || return "$?"
  printf 'name=%s shell=%s force=%s\n' "${name}" "${shell}" "${force}"
}

_demo.create-args() {
  case "${1-}" in
    --shell)
      printf '%s\n' /bin/bash /bin/zsh
      ;;
    '')
      printf '%s\n' --name --shell --force
      ;;
  esac
}

@test "a public function that rejects its arguments writes its usage to stderr" {
  run --separate-stderr string.upper
  [ "${status}" -eq 64 ]
  [ -z "${output}" ]
  [ "${stderr}" = "bashstock: Invalid arguments for string.upper.
ARGUMENTS
    \$1 string Value to convert.
EXAMPLE
    string.upper 'Hello World'
    # HELLO WORLD
Run bashstock.help.show string.upper for details." ]

  run --separate-stderr git.config.enable-prune-fetch extra
  [ "${status}" -eq 64 ]
  [[ "${stderr}" == *$'ARGUMENTS\n    This function takes no arguments.\n'* ]]

  # A function that checks its argument with another public function names only itself.
  run --separate-stderr shell.command.require -x
  [ "${status}" -eq 64 ]
  [[ "${stderr}" == 'bashstock: Invalid arguments for shell.command.require.'* ]]
  [[ "${stderr}" != *shell.command.exists* ]]
}

@test "the usage falls back to the function name when it has no documentation" {
  demo.undocumented() { _arg.invalid; return 64; }
  run --separate-stderr demo.undocumented
  [ "${status}" -eq 64 ]
  [ "${stderr}" = 'bashstock: Invalid arguments for demo.undocumented.
Run bashstock.help.show demo.undocumented for details.' ]
}

@test "every public library function writes a message before it returns 64" {
  # Each return 64 follows _arg.invalid or a specific _console.write-error message.
  run awk '
    FNR == 1 { name = ""; previous = "" }
    /^[A-Za-z_][A-Za-z0-9_.:-]*\(\) *[{(]/ { name = $1; sub(/\(\).*/, "", name) }
    {
      line = $0
      sub(/^[[:space:]]+/, "", line)
      if (line ~ /^#/) next
      if (name !~ /^_/ && line ~ /return 64/) {
        before = line
        sub(/return 64.*/, "", before)
        if (before !~ /_arg\.invalid; $/ && before !~ /_console\.write-error/ &&
            !(line ~ /^return 64/ && previous ~ /^_arg\.invalid$|_console\.write-error/)) {
          print FILENAME ":" FNR ": " line
        }
      }
      if (line != "") previous = line
    }
  ' "${PROJECT_ROOT}"/src/*.sh
  [ "${status}" -eq 0 ]
  [ -z "${output}" ]
}

@test "arg.require-next accepts a value and rejects a trailing flag" {
  run arg.require-next 2 --name
  [ "${status}" -eq 0 ]

  run --separate-stderr arg.require-next 1 --name
  [ "${status}" -eq 64 ]
  [ "${stderr}" = 'bashstock: Option --name requires a value.' ]
}

@test "arg.require rejects an empty value" {
  run arg.require --name ''
  [ "${status}" -eq 64 ]

  run arg.require --name alice
  [ "${status}" -eq 0 ]
}

@test "arg.integer accepts integers and rejects other values" {
  run arg.integer --count '3'
  [ "${status}" -eq 0 ]

  run arg.integer --count '-3'
  [ "${status}" -eq 0 ]

  run arg.integer --count '3.5'
  [ "${status}" -eq 64 ]
}

@test "arg.one-of accepts a listed candidate and rejects others" {
  run arg.one-of -Level info info warn error
  [ "${status}" -eq 0 ]

  run arg.one-of -Level debug info warn error
  [ "${status}" -eq 64 ]
}

@test "arg.unknown always fails" {
  run --separate-stderr arg.unknown '--bogus'
  [ "${status}" -eq 64 ]
  [ "${stderr}" = 'bashstock: Unknown option: --bogus' ]
}

@test "a while/case function built on arg. accepts named arguments" {
  run demo.create --name alice --shell /bin/zsh --force
  [ "${status}" -eq 0 ]
  [ "${output}" = 'name=alice shell=/bin/zsh force=true' ]

  run demo.create --shell /bin/zsh
  [ "${status}" -ne 0 ]

  run demo.create -Unsupported value
  [ "${status}" -ne 0 ]
}

@test "the completion helper name derives from the public function name" {
  run _arg.completion.helper-name demo.create
  [ "${output}" = '_demo.create-args' ]

  run _arg.completion.helper-name 'git.stash.patch'
  [ "${output}" = '_git.stash.patch-args' ]

  run _arg.completion.helper-name 'noNamespace'
  [ "${status}" -eq 64 ]
}

@test "the completion target name derives from the helper name" {
  run _arg.completion.target-name '_demo.create-args'
  [ "${output}" = 'demo.create' ]

  run _arg.completion.target-name '_git.stash.patch-args'
  [ "${output}" = 'git.stash.patch' ]

  run _arg.completion.target-name 'demo.create'
  [ "${status}" -eq 64 ]
}

@test "dispatch writes flag names after the function name" {
  COMP_WORDS=(demo.create '')
  COMP_CWORD=1

  arg.completion.dispatch

  [ "${#COMPREPLY[@]}" -eq 3 ]
  [ "${COMPREPLY[0]}" = '--name' ]
  [ "${COMPREPLY[1]}" = '--shell' ]
  [ "${COMPREPLY[2]}" = '--force' ]
}

@test "dispatch writes value candidates only right after their flag" {
  COMP_WORDS=(demo.create --shell '')
  COMP_CWORD=2

  arg.completion.dispatch

  [ "${#COMPREPLY[@]}" -eq 2 ]
  [ "${COMPREPLY[0]}" = '/bin/bash' ]
  [ "${COMPREPLY[1]}" = '/bin/zsh' ]
}

@test "dispatch filters candidates by the current partial word" {
  COMP_WORDS=(demo.create --s)
  COMP_CWORD=1

  arg.completion.dispatch

  [ "${#COMPREPLY[@]}" -eq 1 ]
  [ "${COMPREPLY[0]}" = '--shell' ]
}

@test "dispatch does nothing for functions without a completion helper" {
  COMP_WORDS=(string.upper '')
  COMP_CWORD=1
  COMPREPLY=()

  arg.completion.dispatch

  [ "${#COMPREPLY[@]}" -eq 0 ]
}

@test "register-all registers the dispatcher for every completion helper" {
  arg.completion.register-all

  run complete -p demo.create
  [ "${status}" -eq 0 ]
  [[ "${output}" == *'arg.completion.dispatch'* ]]
}

@test "every library completion helper completes an existing public function and accepts its arguments" {
  local helper='' target='' option='' missing=()
  while IFS= read -r helper; do
    target="$(_arg.completion.target-name "${helper}")" || continue
    declare -F "${target}" >/dev/null || missing+=("${helper} has no ${target}")
    while IFS= read -r option; do
      # bashstock.help.show completes function names; every other helper lists named arguments.
      [[ "${option}" == --* ]] || continue
      # Each listed argument must appear in the function or in the parser it delegates to.
      [[ "$(declare -f "${target}" _net.ssh.key.generate _android.adb-run)" == *"${option}"* ]] || missing+=("${target} ${option}")
    done < <("${helper}")
  done < <(declare -F | awk '{ print $3 }' | grep -E '^_[a-z][a-z0-9-]*(\.[a-z0-9-]+)+-args$' | grep -v '^_demo\.')
  [ "${#missing[@]}" -eq 0 ] || { printf '%s\n' "${missing[@]}" >&2; false; }
}

@test "ADB functions complete --serial with the connected devices" {
  mkdir -p "${BATS_TEST_TMPDIR}/bin"
  printf '#!/bin/sh\nprintf "List of devices attached\\nemulator-5554\\tdevice\\nR58M\\tunauthorized\\n"\n' >"${BATS_TEST_TMPDIR}/bin/adb"
  chmod +x "${BATS_TEST_TMPDIR}/bin/adb"
  PATH="${BATS_TEST_TMPDIR}/bin:${PATH}"
  COMP_WORDS=(android.device.reboot --serial '')
  COMP_CWORD=2
  arg.completion.dispatch
  [ "${#COMPREPLY[@]}" -eq 1 ]
  [ "${COMPREPLY[0]}" = emulator-5554 ]

  COMP_WORDS=(android.device.select-and-pull --)
  COMP_CWORD=1
  arg.completion.dispatch
  [ "${COMPREPLY[*]}" = '--output-directory --serial' ]

  # Without adb there is no candidate; compgen then reports status 1, which Bash ignores.
  # PATH holds only an empty directory, because a real adb would start a server
  # that outlives the test.
  local saved_path="${PATH}"
  rm "${BATS_TEST_TMPDIR}/bin/adb"
  PATH="${BATS_TEST_TMPDIR}/bin"
  COMP_WORDS=(android.wake.lock --serial '')
  COMP_CWORD=2
  arg.completion.dispatch || true
  PATH="${saved_path}"
  [ "${#COMPREPLY[@]}" -eq 0 ]
}
