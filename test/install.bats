#!/usr/bin/env bats

bats_require_minimum_version 1.5.0
load test_helper

# @description Supply the built distribution at the curl boundary and isolate all installation paths.
prepare_install() {
  export INSTALL_HOME="${BATS_TEST_TMPDIR}/home with spaces"
  export INSTALL_SOURCE="${PROJECT_ROOT}/dist/bashstock.sh"
  export INSTALL_SCRIPT="${PROJECT_ROOT}/install.sh"
  export INSTALL_CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
  mkdir -p "${INSTALL_HOME}" "${BATS_TEST_TMPDIR}/bin"
  cat >"${BATS_TEST_TMPDIR}/bin/curl" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"${INSTALL_CURL_LOG}"
url="${*: -1}"
while [[ "$#" -gt 0 ]]; do
  if [[ "$1" == --output ]]; then output="$2"; shift 2; else shift; fi
 done
if [[ "${INSTALL_FAIL:-0}" != 0 ]]; then
  printf 'partial download\n' >"${output}"
  if [[ "${INSTALL_FAIL}" == 60 ]]; then
    printf 'curl: (60) SSL certificate problem\n' >&2
  fi
  exit "${INSTALL_FAIL}"
fi
case "${url}" in
  https://raw.githubusercontent.com/yuusakuri/bashstock/main/install.sh)
    if [[ -n "${INSTALL_FIRST_RESPONSE:-}" && -f "${INSTALL_FIRST_RESPONSE}" ]]; then
      mv "${INSTALL_FIRST_RESPONSE}" "${output}"
    else
      cp "${INSTALL_SCRIPT}" "${output}"
    fi
    ;;
  *) cp "${INSTALL_SOURCE}" "${output}" ;;
esac
SH
  chmod +x "${BATS_TEST_TMPDIR}/bin/curl"
  export PATH="${BATS_TEST_TMPDIR}/bin:${PATH}"
}

# @description Run the installer with an isolated home and no machine-wide writes.
run_install() {
  env HOME="${INSTALL_HOME}" XDG_DATA_HOME="${INSTALL_HOME}/data" ZDOTDIR="${INSTALL_HOME}/zsh" \
    bash "${PROJECT_ROOT}/install.sh" "$@"
}

@test "one-command installation works through a pipe and the installed Bash and Zsh libraries are callable" {
  prepare_install
  run bash -c 'cat "$1" | env HOME="$2" XDG_DATA_HOME="$2/data" ZDOTDIR="$2/zsh" bash' \
    _ "${PROJECT_ROOT}/install.sh" "${INSTALL_HOME}"
  [ "${status}" -eq 0 ]
  [[ "${output}" == *'Open a new terminal'* ]]
  run env HOME="${INSTALL_HOME}" bash --noprofile -ic 'string.upper installed'
  [ "${status}" -eq 0 ]
  [[ "${output}" == *INSTALLED ]]
  run env HOME="${INSTALL_HOME}" bash -lc 'string.upper login'
  [ "${status}" -eq 0 ]
  [ "${output}" = LOGIN ]
  local pattern='^string\.(lower|upper)$' expected=$'string.lower\nstring.upper'
  run env HOME="${INSTALL_HOME}" bash -lc 'bashstock.help.search "$1"' bash "${pattern}"
  [ "${status}" -eq 0 ]
  [ "${output}" = "${expected}" ]
  if command -v zsh >/dev/null; then
    # Test the generated user startup file independently of global completion settings.
    run env HOME="${INSTALL_HOME}" ZDOTDIR="${INSTALL_HOME}/zsh" zsh -d -ic 'string.upper installed'
    [ "${status}" -eq 0 ]
    [ "${output}" = INSTALLED ]
    run env HOME="${INSTALL_HOME}" ZDOTDIR="${INSTALL_HOME}/zsh" zsh -d -ic 'bashstock.help.search "$1"' zsh "${pattern}"
    [ "${status}" -eq 0 ]
    [ "${output}" = "${expected}" ]
  fi
  [[ "$(<"${INSTALL_CURL_LOG}")" == *'/releases/latest/download/bashstock.sh' ]]
}

@test "Zsh functions change exported variables and the directory as Bash functions do" {
  command -v zsh >/dev/null || skip 'Zsh is unavailable.'
  prepare_install
  run_install
  local work="${BATS_TEST_TMPDIR}/work"
  mkdir -p "${work}/sub"
  printf 'FOO=from_env\nBAR="two words"\n' >"${work}/.env"
  run env HOME="${INSTALL_HOME}" ZDOTDIR="${INSTALL_HOME}/zsh" TMPDIR="${BATS_TEST_TMPDIR}" zsh -d -ic '
    cd "$1" || exit
    export GONE=1
    env.dotenv.import .env || exit
    android.device.set-default emulator-5554 || exit
    _bashstock unset GONE
    _bashstock cd sub
    print -r -- "$FOO|$BAR|$ANDROID_SERIAL|${GONE-unset}|${PWD:t}|$(string.upper out)"
    string.upper 2>/dev/null
    print -r -- "status=$?"
    # Variables named like those of the wrapper do not reach it.
    printf "_bashstock_changes=%s\n_bashstock_status=9\n" "$1/.env" >wrapper.env
    env.dotenv.import wrapper.env
    print -r -- "wrapper=$?|$(<"$1/.env")"
    # A background process that the function starts does not hold up the call.
    SECONDS=0
    _bashstock eval "sleep 5 >/dev/null 2>&1 &"
    print -r -- "waited=$(( SECONDS >= 4 ))"
  ' zsh "${work}"
  [ "${status}" -eq 0 ]
  [ "${output}" = "from_env|two words|emulator-5554|unset|sub|OUT
status=64
wrapper=0|FOO=from_env
BAR=\"two words\"
waited=0" ]
  # The temporary file that carries the changes is removed after each call.
  [ -z "$(find "${BATS_TEST_TMPDIR}" -maxdepth 1 -name 'bashstock.*')" ]
}

@test "the Zsh runner records changed, new, and removed exported variables and the directory" {
  local changes="${BATS_TEST_TMPDIR}/changes"
  mkdir "${BATS_TEST_TMPDIR}/sub dir"
  export KEEP=same GONE=1
  # @description Change the shell state in the ways that the Zsh wrapper applies.
  change() {
    export NEW=$'two\nlines' KEEP=same
    unset GONE
    cd "${BATS_TEST_TMPDIR}/sub dir" || return
    return 3
  }
  run _bashstock.run-for-zsh "${changes}" change
  [ "${status}" -eq 3 ]
  ! grep -q KEEP "${changes}" || false
  run bash -c 'export GONE=1; source "$1"; printf "%s|%s|%s" "${NEW}" "${GONE-unset}" "${PWD}"' _ "${changes}"
  [ "${output}" = "two
lines|unset|${BATS_TEST_TMPDIR}/sub dir" ]
  run _bashstock.run-for-zsh "${changes}"
  [ "${status}" -eq 64 ]
}

@test "the Zsh runner keeps its report intact when a dotenv file sets IFS or its own variables" {
  local changes="${BATS_TEST_TMPDIR}/changes" sentinel="${BATS_TEST_TMPDIR}/sentinel"
  printf 'keep\n' >"${sentinel}"
  printf 'IFS=:\nFOO=bar\n' >"${BATS_TEST_TMPDIR}/ifs.env"
  run _bashstock.run-for-zsh "${changes}" env.dotenv.import "${BATS_TEST_TMPDIR}/ifs.env"
  [ "${status}" -eq 0 ]
  grep -Fqx 'export FOO=bar' "${changes}"
  grep -Fqx 'export IFS=:' "${changes}"
  # The runner's own file path cannot be replaced, so the whole file is refused.
  printf '__bashstock_file=%s\nFOO=other\n' "${sentinel}" >"${BATS_TEST_TMPDIR}/path.env"
  run _bashstock.run-for-zsh "${changes}" env.dotenv.import "${BATS_TEST_TMPDIR}/path.env"
  [ "${status}" -eq 65 ]
  [ "$(<"${sentinel}")" = keep ]
  [ ! -s "${changes}" ]
}

@test "Zsh functions still work with an earlier library that has no Zsh runner" {
  command -v zsh >/dev/null || skip 'Zsh is unavailable.'
  prepare_install
  INSTALL_SOURCE="${BATS_TEST_TMPDIR}/earlier.sh"
  sed 's/_bashstock\.run-for-zsh/_bashstock.earlier-name/g' "${PROJECT_ROOT}/dist/bashstock.sh" >"${INSTALL_SOURCE}"
  run_install --version 0.3.0
  run env HOME="${INSTALL_HOME}" ZDOTDIR="${INSTALL_HOME}/zsh" zsh -d -ic 'string.upper earlier'
  [ "${status}" -eq 0 ]
  [ "${output}" = EARLIER ]
}

@test "installation accepts a release from before the namespace reorganization and rejects a library without either name" {
  prepare_install
  INSTALL_SOURCE="${BATS_TEST_TMPDIR}/earlier.sh"
  # Releases before the reorganization name these functions command.run-as-root and help.show.
  sed -e 's/shell\.command\.run-as-root/command.run-as-root/g' -e 's/bashstock\.help\.show/help.show/g' \
    "${PROJECT_ROOT}/dist/bashstock.sh" >"${INSTALL_SOURCE}"
  run grep -c 'shell\.command\.run-as-root\|bashstock\.help\.show' "${INSTALL_SOURCE}"
  [ "${output}" = 0 ]
  run run_install --version 0.8.0
  [ "${status}" -eq 0 ]

  sed -e 's/command\.run-as-root/command.missing-name/g' "${INSTALL_SOURCE}" >"${BATS_TEST_TMPDIR}/neither.sh"
  INSTALL_SOURCE="${BATS_TEST_TMPDIR}/neither.sh"
  run run_install --version 0.8.0
  [ "${status}" -ne 0 ]
}

@test "reinstallation updates the library without duplicating startup lines and preserves existing settings" {
  prepare_install
  printf '# personal shell settings\n' >"${INSTALL_HOME}/.bashrc"
  printf '# existing login settings\n' >"${INSTALL_HOME}/.bash_login"
  run run_install
  [ "${status}" -eq 0 ]
  run run_install --version v0.3.0
  [ "${status}" -eq 0 ]
  [ "$(grep -c '^source ' "${INSTALL_HOME}/.bashrc")" -eq 1 ]
  [ "$(grep -c '^source ' "${INSTALL_HOME}/.bash_login")" -eq 1 ]
  [ "$(grep -c '^source ' "${INSTALL_HOME}/zsh/.zshrc")" -eq 1 ]
  grep -Fqx '# personal shell settings' "${INSTALL_HOME}/.bashrc"
  grep -Fqx '# existing login settings' "${INSTALL_HOME}/.bash_login"
  [ ! -e "${INSTALL_HOME}/.bash_profile" ]
  [[ "$(tail -n 1 "${INSTALL_CURL_LOG}")" == *'/releases/download/v0.3.0/bashstock.sh' ]]
  cmp "${INSTALL_SOURCE}" "${INSTALL_HOME}/data/bashstock/bashstock.sh"
}

@test "bashstock.update installs the latest release in the configured directory from Bash and Zsh" {
  prepare_install
  run_install
  local version="42.1.2" directory="${INSTALL_HOME}/data/bashstock"
  export HOME="${INSTALL_HOME}" XDG_DATA_HOME="${INSTALL_HOME}/data" ZDOTDIR="${INSTALL_HOME}/zsh"
  export INSTALL_SOURCE="${BATS_TEST_TMPDIR}/release.sh"
  sed "s/^readonly BASHSTOCK_VERSION=.*/readonly BASHSTOCK_VERSION='${version}'/" \
    "${PROJECT_ROOT}/dist/bashstock.sh" >"${INSTALL_SOURCE}"
  run bash -c 'source "$HOME/.bashrc" && bashstock.update'
  [ "${status}" -eq 0 ]
  run bash -c 'source "$HOME/.bashrc" && bashstock.version'
  [ "${output}" = "${version}" ]
  if command -v zsh >/dev/null; then
    run zsh -d -ic 'bashstock.update && bashstock.version'
    [ "${status}" -eq 0 ]
    [[ "${output}" == *"${version}" ]]
  fi
  grep -Fq 'https://raw.githubusercontent.com/yuusakuri/bashstock/main/install.sh' "${INSTALL_CURL_LOG}"
  [[ "$(tail -n 1 "${INSTALL_CURL_LOG}")" == *'/releases/latest/download/bashstock.sh' ]]
  [ "$(grep -c '^source ' "${HOME}/.bashrc")" -eq 1 ]
  [ "$(grep -c '^source ' "${ZDOTDIR}/.zshrc")" -eq 1 ]
  cmp "${INSTALL_SOURCE}" "${directory}/bashstock.sh"
}

@test "bashstock.update retries an HTML response and installs the release in the same call" {
  prepare_install
  run_install
  export HOME="${INSTALL_HOME}" XDG_DATA_HOME="${INSTALL_HOME}/data" ZDOTDIR="${INSTALL_HOME}/zsh"
  export INSTALL_FIRST_RESPONSE="${BATS_TEST_TMPDIR}/first-response.html"
  printf '<html>Temporary error</html>\n' >"${INSTALL_FIRST_RESPONSE}"
  INSTALL_SOURCE="${BATS_TEST_TMPDIR}/release.sh"
  sed "s/^readonly BASHSTOCK_VERSION=.*/readonly BASHSTOCK_VERSION='42.1.2'/" \
    "${PROJECT_ROOT}/dist/bashstock.sh" >"${INSTALL_SOURCE}"
  if command -v zsh >/dev/null; then
    run --separate-stderr zsh -d -ic 'bashstock.update'
  else
    run --separate-stderr bash -c 'source "$HOME/.bashrc" && bashstock.update'
  fi
  [ "${status}" -eq 0 ]
  [ "${output}" = 'BashStock update complete. Open a new terminal to use it.' ]
  [ -z "${stderr}" ]
  [ "$(grep -c 'raw.githubusercontent.com' "${INSTALL_CURL_LOG}")" -eq 2 ]
  cmp "${INSTALL_SOURCE}" "${XDG_DATA_HOME}/bashstock/bashstock.sh"
}

@test "bashstock.update rejects a standalone library and preserves the installed copy on download failure" {
  prepare_install
  export HOME="${INSTALL_HOME}" XDG_DATA_HOME="${INSTALL_HOME}/data" ZDOTDIR="${INSTALL_HOME}/zsh"
  export TMPDIR="${BATS_TEST_TMPDIR}"
  run bashstock.update extra
  [ "${status}" -eq 64 ]
  run bashstock.update
  [ "${status}" -eq 66 ]
  [ ! -e "${INSTALL_CURL_LOG}" ]

  run_install
  export INSTALL_FAIL=60
  run --separate-stderr bash -c 'source "$HOME/.bashrc" && bashstock.update'
  [ "${status}" -eq 60 ]
  [ -z "${output}" ]
  [ "${stderr}" = $'curl: (60) SSL certificate problem\nbashstock: Update failed. Could not download the installer.' ]
  [ "$(grep -c 'raw.githubusercontent.com' "${INSTALL_CURL_LOG}")" -eq 1 ]
  unset INSTALL_FAIL
  INSTALL_SCRIPT="${BATS_TEST_TMPDIR}/invalid-installer.sh"
  printf '<html>Sign in</html>\n' >"${INSTALL_SCRIPT}"
  run --separate-stderr bash -c 'source "$HOME/.bashrc" && bashstock.update'
  [ "${status}" -eq 65 ]
  [ -z "${output}" ]
  [ "${stderr}" = 'bashstock: Update failed after 3 download attempts. The download did not contain the BashStock installer.' ]
  [ "$(grep -c 'raw.githubusercontent.com' "${INSTALL_CURL_LOG}")" -eq 4 ]
  printf '#!/usr/bin/env bash\nif\n' >"${INSTALL_SCRIPT}"
  run --separate-stderr bash -c 'source "$HOME/.bashrc" && bashstock.update'
  [ "${status}" -eq 65 ]
  [ -z "${output}" ]
  [ "${stderr}" = 'bashstock: Update failed after 3 download attempts. The downloaded installer contains invalid Bash syntax.' ]
  : >"${INSTALL_SCRIPT}"
  run --separate-stderr bash -c 'source "$HOME/.bashrc" && bashstock.update'
  [ "${status}" -eq 65 ]
  [ -z "${output}" ]
  [ "${stderr}" = 'bashstock: Update failed after 3 download attempts. The installer download was empty.' ]
  cmp "${INSTALL_SOURCE}" "${XDG_DATA_HOME}/bashstock/bashstock.sh"
  [ -z "$(find "${TMPDIR}" -maxdepth 1 -name 'bashstock-update.*')" ]
}

@test "bashstock.update reports an invalid release download without printing its HTML" {
  prepare_install
  run_install
  export HOME="${INSTALL_HOME}" XDG_DATA_HOME="${INSTALL_HOME}/data" ZDOTDIR="${INSTALL_HOME}/zsh"
  INSTALL_SOURCE="${BATS_TEST_TMPDIR}/invalid-release.sh"
  printf '<html>Sign in</html>\n' >"${INSTALL_SOURCE}"
  run --separate-stderr bash -c 'source "$HOME/.bashrc" && bashstock.update'
  [ "${status}" -eq 65 ]
  [ -z "${output}" ]
  [ "${stderr}" = $'bashstock-install: The release download did not contain the BashStock library.\nbashstock: Update failed. Could not install the release.' ]
  cmp "${PROJECT_ROOT}/dist/bashstock.sh" "${XDG_DATA_HOME}/bashstock/bashstock.sh"
}

@test "failed empty and invalid downloads preserve the installed library and shell configuration" {
  prepare_install
  run_install
  local directory="${INSTALL_HOME}/data/bashstock" broken="${BATS_TEST_TMPDIR}/broken.sh"
  cp "${directory}/bashstock.sh" "${BATS_TEST_TMPDIR}/saved.sh"
  cp "${INSTALL_HOME}/.bashrc" "${BATS_TEST_TMPDIR}/saved.bashrc"
  export INSTALL_FAIL=60
  run run_install
  [ "${status}" -eq 60 ]
  unset INSTALL_FAIL
  : >"${broken}"
  export INSTALL_SOURCE="${broken}"
  run run_install
  [ "${status}" -eq 65 ]
  printf '#!/usr/bin/env bash\ninvalid syntax() {\n' >"${broken}"
  run run_install
  [ "${status}" -eq 65 ]
  [ "${output}" = 'bashstock-install: The downloaded library contains invalid Bash syntax.' ]
  cmp "${BATS_TEST_TMPDIR}/saved.sh" "${directory}/bashstock.sh"
  cmp "${BATS_TEST_TMPDIR}/saved.bashrc" "${INSTALL_HOME}/.bashrc"
  [ -z "$(find "${directory}" -name '.install.*' -print)" ]
}

@test "installer validates options and paths before downloading" {
  prepare_install
  run run_install --version '../other'
  [ "${status}" -eq 64 ]
  run run_install --unknown
  [ "${status}" -eq 64 ]
  run run_install --version
  [ "${status}" -eq 64 ]
  run env HOME="${INSTALL_HOME}" XDG_DATA_HOME=relative bash "${PROJECT_ROOT}/install.sh"
  [ "${status}" -eq 64 ]
  [ ! -e "${INSTALL_CURL_LOG}" ]
}

@test "Bash login retains an existing POSIX profile without putting Bash code into it" {
  prepare_install
  printf 'export RETAINED_PROFILE_VALUE=retained\n' >"${INSTALL_HOME}/.profile"
  cp "${INSTALL_HOME}/.profile" "${BATS_TEST_TMPDIR}/profile.saved"
  run run_install
  [ "${status}" -eq 0 ]
  cmp "${INSTALL_HOME}/.profile" "${BATS_TEST_TMPDIR}/profile.saved"
  run env HOME="${INSTALL_HOME}" bash -lc 'printf "%s|" "$RETAINED_PROFILE_VALUE"; string.upper installed'
  [ "${status}" -eq 0 ]
  [ "${output}" = 'retained|INSTALLED' ]
}

@test "a new Bash login profile loads the settings that BashStock writes to .bashrc" {
  prepare_install
  run run_install
  [ "${status}" -eq 0 ]
  run env HOME="${INSTALL_HOME}" bash -c 'source "$1" && env.set-variable SAVED_IN_BASHRC saved' \
    _ "${INSTALL_HOME}/data/bashstock/bashstock.sh"
  [ "${status}" -eq 0 ]
  run env HOME="${INSTALL_HOME}" bash -lc 'printf "%s|" "${SAVED_IN_BASHRC-unset}"; string.upper login'
  [ "${status}" -eq 0 ]
  [ "${output}" = 'saved|LOGIN' ]
  run run_install
  [ "$(grep -c 'source ' "${INSTALL_HOME}/.bash_profile")" -eq 2 ]
}

@test "a new Bash login profile does not load .bashrc twice when .profile already loads it" {
  prepare_install
  printf 'printf "bashrc|"\n' >"${INSTALL_HOME}/.bashrc"
  printf '[ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"\n' >"${INSTALL_HOME}/.profile"
  run run_install
  [ "${status}" -eq 0 ]
  run env HOME="${INSTALL_HOME}" bash -lc 'string.upper login'
  [ "${status}" -eq 0 ]
  [ "${output}" = 'bashrc|LOGIN' ]
}

@test "a new Bash login profile loads .bashrc when .profile only mentions it" {
  prepare_install
  printf '# Interactive settings are maintained in .bashrc\n' >"${INSTALL_HOME}/.profile"
  run run_install
  [ "${status}" -eq 0 ]
  run env HOME="${INSTALL_HOME}" bash -c 'source "$1" && env.set-variable SAVED_IN_BASHRC saved' \
    _ "${INSTALL_HOME}/data/bashstock/bashstock.sh"
  [ "${status}" -eq 0 ]
  run env HOME="${INSTALL_HOME}" bash -lc 'printf "%s|" "${SAVED_IN_BASHRC-unset}"; string.upper login'
  [ "${status}" -eq 0 ]
  [ "${output}" = 'saved|LOGIN' ]
}
