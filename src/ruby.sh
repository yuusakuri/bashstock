#!/usr/bin/env bash
# @file ruby
# @brief Ruby installation and versions.
# @description Ruby is installed with rbenv.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Write stable Ruby versions that rbenv can install in ascending order.
#
# @noargs
# @stdout One version per line, oldest first.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 rbenv is unavailable.
# @exitcode 74 rbenv could not list the versions.
# @example
#   ruby.version.list | tail -n 5
ruby.version.list() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local rbenv='' versions='' version=''
  rbenv="$(_ruby.rbenv-command)" || return "$?"
  versions="$("${rbenv}" install --list-all 2>/dev/null)" || return 74
  while IFS= read -r version; do
    version="${version#"${version%%[![:space:]]*}"}"
    # if keeps a non-version last line from becoming the loop's status under pipefail.
    if ( [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ); then printf '%s\n' "${version}"; fi
  done <<<"${versions}" | _package.sort-versions
}

# @description Write the newest stable Ruby version that rbenv can install.
#
# @noargs
# @stdout The newest version, such as 3.3.5.
# @exitcode 0 The version was written.
# @exitcode 1 No stable version was found.
# @exitcode 64 An argument was given.
# @example
#   ruby.version.latest
ruby.version.latest() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  ruby.version.list | _package.latest-stable-version
}

# @description Write the rbenv root directory.
# @internal
_ruby.rbenv-root() {
  [[ "$#" -eq 0 ]] || return 64
  printf '%s\n' "${RBENV_ROOT:-${HOME}/.rbenv}"
}

# @description Install rbenv and ruby-build.
# @internal
_ruby.install-rbenv() {
  [[ "$#" -eq 0 ]] || return 64
  local platform='' root=''
  platform="$(_package.platform)" || return "$?"
  if [[ "${platform}" == 'darwin' ]]; then
    local outdated='' formula=''
    _package.install rbenv ruby-build || return "$?"
    # brew upgrade fails when a named formula is already current.
    outdated="$(brew outdated --formula --quiet rbenv ruby-build)" || return 74
    while IFS= read -r formula; do
      [[ -z "${formula}" ]] || brew upgrade "${formula}" || return "$?"
    done <<<"${outdated}"
    return 0
  fi
  shell.command.require git || return "$?"
  root="$(_ruby.rbenv-root)"
  if [[ -d "${root}/.git" ]]; then
    git -C "${root}" pull --ff-only || return "$?"
  else
    git clone https://github.com/rbenv/rbenv.git "${root}" || return "$?"
  fi
  if [[ -d "${root}/plugins/ruby-build/.git" ]]; then
    git -C "${root}/plugins/ruby-build" pull --ff-only
  else
    git clone https://github.com/rbenv/ruby-build.git "${root}/plugins/ruby-build"
  fi
}

# @description Write the rbenv command path.
# @internal
_ruby.rbenv-command() {
  [[ "$#" -eq 0 ]] || return 64
  if command -v rbenv >/dev/null 2>&1; then
    command -v rbenv
    return 0
  fi
  local candidate=''
  candidate="$(_ruby.rbenv-root)/bin/rbenv"
  [[ -x "${candidate}" ]] || return 69
  printf '%s\n' "${candidate}"
}

# @description Configure Bash and Zsh startup files to initialize rbenv and apply it to this shell.
# @noargs
# @exitcode 0 The shell was configured.
# @exitcode 64 An argument was given.
# @exitcode other The status of the file operation.
# @example
#   ruby.rbenv.configure-shell
ruby.rbenv.configure-shell() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local shell='' startup='' root=''
  root="$(_ruby.rbenv-root)"
  for shell in bash zsh; do
    startup="${HOME}/.${shell}rc"
    [[ -e "${startup}" ]] || : >"${startup}" || return 74
    if [[ -d "${root}/bin" ]]; then
      file.replace-text-or-append "${startup}" '^export PATH=.*\.rbenv/bin.*$' \
        "export PATH=\"${root}/bin:\${PATH}\"" || return "$?"
    fi
    file.replace-text-or-append "${startup}" '^.*rbenv init.*$' "eval \"\$(rbenv init - ${shell})\"" || return "$?"
  done
  [[ ! -d "${root}/bin" || ":${PATH}:" == *":${root}/bin:"* ]] || PATH="${root}/bin:${PATH}"
  [[ ":${PATH}:" == *":${root}/shims:"* ]] || PATH="${root}/shims:${PATH}"
  export PATH
}

# @description Install rbenv, configure the shell, and install a Ruby version globally.
#
# @arg $1 string Optional Ruby version such as 3.4.7. Defaults to ruby.version.latest.
# @exitcode 0 Ruby is installed and selected with rbenv global.
# @exitcode 64 The version is not major.minor.patch.
# @exitcode 69 rbenv is unavailable after installation.
# @exitcode other The status of the package manager, git, or rbenv install.
# @example
#   ruby.install 3.4.7
#   ruby --version
ruby.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local version="${1:-}"
  ( [[ -z "${version}" || "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  ruby.rbenv.install || return "$?"
  ruby.rbenv.configure-shell || return "$?"
  if [[ -z "${version}" ]]; then
    version="$(ruby.version.latest)" || return "$?"
  fi
  ruby.install-version "${version}" || return "$?"
  ruby.set-default-version "${version}"
}

# @description Install rbenv, ruby-build, and the necessary build dependencies.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   ruby.rbenv.install
ruby.rbenv.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    ubuntu)
      _package.install build-essential autoconf bison libssl-dev libreadline-dev \
        zlib1g-dev libyaml-dev libffi-dev || return "$?"
      ;;
    fedora)
      _package.install gcc gcc-c++ make autoconf bison openssl-devel readline-devel \
        zlib-devel libyaml-devel libffi-devel || return "$?"
      ;;
  esac
  _ruby.install-rbenv
}

# @description Install a particular Ruby version using rbenv.
#
# @arg $1 string Ruby version.
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   ruby.install-version 3.4.7
ruby.install-version() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  local rbenv=''
  rbenv="$(_ruby.rbenv-command)" || return "$?"
  "${rbenv}" install --skip-existing "$1"
}

# @description Select an installed Ruby version as the global default.
#
# @arg $1 string Ruby version.
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   ruby.set-default-version 3.4.7
ruby.set-default-version() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  local rbenv=''
  rbenv="$(_ruby.rbenv-command)" || return "$?"
  "${rbenv}" global "$1" || return "$?"
  "${rbenv}" rehash
}
