#!/usr/bin/env bash

set -euo pipefail

# @description Install the latest release and register it for Bash and Zsh.
# @arg $@ string Optional --version VERSION to install a specific release.
main() (
  local version=latest directory='' temporary='' login_file='' zsh_directory='' line='' status=0
  local release_url='https://github.com/yuusakuri/bashstock/releases'
  case "$#:${1-}" in
    0:) ;;
    2:--version)
      version="$2"
      [[ "${version}" != v* ]] || version="${version#v}"
      if ! ( [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.-]+)?$ ]] ); then
        printf 'bashstock-install: Invalid version: %s\n' "$2" >&2
        return 64
      fi
      ;;
    *) printf 'Usage: install.sh [--version VERSION]\n' >&2; return 64 ;;
  esac
  [[ "${HOME:-}" == /* && "${XDG_DATA_HOME:-${HOME}/.local/share}" == /* && "${ZDOTDIR:-${HOME}}" == /* ]] || {
    printf 'bashstock-install: HOME, XDG_DATA_HOME, and ZDOTDIR must be absolute paths.\n' >&2
    return 64
  }
  directory="${XDG_DATA_HOME:-${HOME}/.local/share}/bashstock"
  zsh_directory="${ZDOTDIR:-${HOME}}"
  mkdir -p -- "${directory}" "${zsh_directory}"
  temporary="$(mktemp -d "${directory}/.install.XXXXXX")"
  trap 'rm -rf -- "${temporary}"' EXIT
  if [[ "${version}" == latest ]]; then
    release_url+='/latest/download/bashstock.sh'
  else
    release_url+="/download/v${version}/bashstock.sh"
  fi
  curl --fail --silent --show-error --location --output "${temporary}/bashstock.sh" "${release_url}" || {
    status="$?"
    printf 'bashstock-install: Could not download the release library.\n' >&2
    return "${status}"
  }
  [[ -s "${temporary}/bashstock.sh" ]] || {
    printf 'bashstock-install: The downloaded library is empty.\n' >&2
    return 65
  }
  if ! IFS= read -r line <"${temporary}/bashstock.sh" || [[ "${line}" != '#!/usr/bin/env bash' ]]; then
    printf 'bashstock-install: The release download did not contain the BashStock library.\n' >&2
    return 65
  fi
  if ! bash -n "${temporary}/bashstock.sh" 2>/dev/null; then
    printf 'bashstock-install: The downloaded library contains invalid Bash syntax.\n' >&2
    return 65
  fi
  # Validate the expected library interface before replacing an existing install.
  # Releases before the namespace reorganization name them command.run-as-root and help.show.
  if ! bash -c 'source "$1" &&
    { declare -F shell.command.run-as-root >/dev/null || declare -F command.run-as-root >/dev/null; } &&
    { declare -F bashstock.help.show >/dev/null || declare -F help.show >/dev/null; }' \
    bashstock-install "${temporary}/bashstock.sh" >/dev/null 2>&1; then
    printf 'bashstock-install: The downloaded library could not be loaded or is missing required functions.\n' >&2
    return 65
  fi
  cat >"${temporary}/bashstock.zsh" <<'ZSH'
_bashstock_file="${${(%):-%x}:A:h}/bashstock.sh"
# Run a function in Bash, then apply its exported variables and working
# directory to this shell as Bash would. Bash writes those changes to a
# temporary file, which is removed even when the call is interrupted.
_bashstock() {
  local _bashstock_changes='' _bashstock_status=0 _bashstock_report=''
  _bashstock_changes="$(mktemp "${TMPDIR:-/tmp}/bashstock.XXXXXX")" || return 73
  {
    # A library installed with --version from an earlier release has no
    # runner, so its functions run without applying changes, as before.
    BASHSTOCK_CALLER_PID=$$ bash -c 'source "$1" || exit
      if declare -F _bashstock.run-for-zsh >/dev/null; then _bashstock.run-for-zsh "${@:2}"; else "${@:3}"; fi' \
      bashstock "${_bashstock_file}" "${_bashstock_changes}" "$@"
    _bashstock_status=$?
    _bashstock_report="$(<"${_bashstock_changes}")"
  } always {
    rm -f -- "${_bashstock_changes}"
  }
  # The report is applied only after the file is removed, and it never
  # names the variables of this function.
  eval "${_bashstock_report}"
  return "${_bashstock_status}"
}
() {
  local name
  for name in $(_bashstock declare -F); do
    [[ "${name}" != [a-z]*.* ]] || functions[$name]="_bashstock ${name} \"\$@\""
  done
}
ZSH
  chmod 644 "${temporary}/bashstock.sh" "${temporary}/bashstock.zsh"
  mv -f -- "${temporary}/bashstock.sh" "${directory}/bashstock.sh"
  mv -f -- "${temporary}/bashstock.zsh" "${directory}/bashstock.zsh"
  register "${HOME}/.bashrc" "${directory}/bashstock.sh"
  if [[ -f "${HOME}/.bash_profile" ]]; then
    login_file="${HOME}/.bash_profile"
  elif [[ -f "${HOME}/.bash_login" ]]; then
    login_file="${HOME}/.bash_login"
  else
    # A new .bash_profile hides .profile from Bash login shells, so it loads
    # .profile and then .bashrc, which keeps the settings that BashStock and
    # the user write there. .bashrc loads the library, so a loaded library
    # shows at login time that .profile has already loaded .bashrc.
    login_file="${HOME}/.bash_profile"
    if [[ -f "${HOME}/.profile" ]]; then
      register "${login_file}" "${HOME}/.profile"
    fi
    # shellcheck disable=SC2016 # The variable expands when the profile runs.
    printf -v line '[[ -n "${_BASHSTOCK_LOADED-}" ]] || source %q' "${HOME}/.bashrc"
    register-line "${login_file}" "${line}"
  fi
  register "${login_file}" "${directory}/bashstock.sh"
  register "${zsh_directory}/.zshrc" "${directory}/bashstock.zsh"
  printf 'BashStock installed in %s. Open a new terminal to use it.\n' "${directory}"
)

# @description Register one library source line without duplicating it.
# @arg $1 string Shell startup file.
# @arg $2 string Library file to source.
register() {
  local line=''
  printf -v line 'source %q' "$2"
  register-line "$1" "${line}"
}

# @description Append one startup line unless the file already has it.
# @arg $1 string Shell startup file.
# @arg $2 string Line to append.
register-line() {
  if [[ ! -f "$1" ]] || ! grep -Fqsx -- "$2" "$1"; then
    printf '\n# BashStock\n%s\n' "$2" >>"$1"
  fi
}

main "$@"
