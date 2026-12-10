#!/usr/bin/env bash
# @file go
# @brief Go installation and versions.
# @description Go is installed from the official package source of the platform.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Write the stable Go versions the platform package source offers, oldest first.
#
# Ubuntu lists the versioned golang-X.Y packages, Fedora the golang package,
# and macOS the Homebrew go formulae. Each value is accepted by go.install.
#
# @noargs
# @stdout One version per line, oldest first.
# @exitcode 0 The versions were written.
# @exitcode 1 No version was found.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform or its package tool is unsupported or unavailable.
# @exitcode other The status of the package query that failed.
# @example
#   go.version.list
go.version.list() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local platform='' versions=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    ubuntu)
      shell.command.require apt-cache || return "$?"
      versions="$(apt-cache pkgnames golang- 2>/dev/null | sed -n 's/^golang-\([0-9][0-9]*\.[0-9][0-9]*\)$/\1/p')"
      ;;
    fedora)
      versions="$(_package.versions golang)" || return "$?"
      versions="$(printf '%s\n' "${versions}" | sed -n 's/^\([0-9][0-9]*\.[0-9][0-9.]*\)-.*$/\1/p')"
      ;;
    darwin)
      versions="$(_package.brew-formula-versions go)" || return "$?"
      ;;
  esac
  versions="$(printf '%s\n' "${versions}" | grep -E '^[0-9]+\.[0-9]+(\.[0-9]+)?$' | _package.sort-versions)"
  [[ -n "${versions}" ]] || return 1
  printf '%s\n' "${versions}"
}

# @description Write the newest stable Go version from go.version.list.
#
# @noargs
# @stdout The newest version, such as 1.23.
# @exitcode 0 The version was written.
# @exitcode 1 No version was found.
# @exitcode 64 An argument was given.
# @exitcode other The status of go.version.list.
# @example
#   go.install "$(go.version.latest)"
go.version.latest() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local versions=''
  versions="$(go.version.list)" || return "$?"
  printf '%s\n' "${versions##*$'\n'}"
}

# @description Register the official Go package source for the current platform.
#
# Go comes from the distribution or Homebrew, so this only checks that the package tool is available.
#
# @noargs
# @exitcode 0 The package source is available.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported or its package tool is unavailable.
# @example
#   go.repository.register
go.repository.register() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  case "$(_package.platform)" in
    darwin) shell.command.require brew ;;
    ubuntu) shell.command.require apt-get ;;
    fedora) shell.command.require dnf ;;
    *) return 69 ;;
  esac
}

# @description Point /usr/local/bin/go and gofmt at an Ubuntu golang-VERSION package, or remove those links.
#
# Ubuntu installs golang-VERSION under /usr/lib/go-VERSION without putting it
# on PATH, and /usr/local/bin comes before /usr/bin, where the golang package
# links its default version. Only links that point into /usr/lib/go-* are removed.
# @internal
# @arg $1 string Optional version; an empty value removes the links.
_go.select-ubuntu-version() {
  [[ "$#" -eq 1 ]] || return 64
  local tool=''
  if [[ -n "$1" && ! -x "/usr/lib/go-$1/bin/go" ]]; then
    _console.write-error "golang-$1 did not install /usr/lib/go-$1/bin/go."
    return 69
  fi
  for tool in go gofmt; do
    if [[ -n "$1" ]]; then
      shell.command.run-as-root ln -sfn "/usr/lib/go-$1/bin/${tool}" "/usr/local/bin/${tool}" || return 74
    elif [[ "$(readlink "/usr/local/bin/${tool}" 2>/dev/null)" == /usr/lib/go-*/bin/"${tool}" ]]; then
      shell.command.run-as-root rm -f -- "/usr/local/bin/${tool}" || return 74
    fi
  done
  hash -r
}

# @description Install Go from the platform package source.
#
# On Ubuntu a given version installs golang-VERSION and becomes the go and
# gofmt of every user through links in /usr/local/bin; an omitted version
# installs the golang package and removes those links, so its default version
# answers again. On Fedora an omitted version installs the newest version,
# which also replaces an older one installed earlier.
#
# @arg $1 string Optional version from go.version.list. Defaults to the package source default.
# @exitcode 0 Go was installed.
# @exitcode 64 More than one argument was given.
# @exitcode 69 The platform is unsupported or the version is not offered.
# @exitcode 74 The links in /usr/local/bin could not be changed.
# @exitcode other The status of the package installation.
# @example
#   go.install "$(go.version.latest)"
go.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  go.repository.register || return "$?"
  local platform='' version="${1:-}"
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin) _package.install-version go "${version}" ;;
    ubuntu)
      if [[ -n "${version}" ]]; then
        _package.install "golang-${version}" || return "$?"
      else
        _package.install golang || return "$?"
      fi
      _go.select-ubuntu-version "${version}"
      ;;
    fedora)
      # dnf install keeps an installed older golang, so the newest version is named explicitly.
      [[ -n "${version}" ]] || version="$(go.version.latest)" || return "$?"
      _package.install-version golang "${version}"
      ;;
  esac
}
