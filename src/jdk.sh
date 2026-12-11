#!/usr/bin/env bash
# @file jdk
# @brief JDK installation and versions.
# @description The JDK is installed from the platform package source.

# shellcheck disable=SC2119,SC2120

# @description Write JDK feature release numbers available to the current platform.
#
# @noargs
# @stdout JDK feature release numbers such as 17 and 21, one per line, oldest first.
# @exitcode 0 The numbers were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported, or the package tool is missing.
# @exitcode 74 The package list could not be read.
# @example
#   jdk.version.list
jdk.version.list() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local platform='' versions='' name=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      versions="$(_package.brew-formula-versions openjdk)" || return "$?"
      while IFS= read -r name; do
        if [[ -n "${name}" ]]; then printf '%s\n' "${name%%.*}"; fi
      done <<<"${versions}" | _package.sort-versions
      ;;
    ubuntu)
      shell.command.require apt-cache || return "$?"
      versions="$(apt-cache pkgnames openjdk- 2>/dev/null)" || return 74
      while IFS= read -r name; do
        if [[ "${name}" =~ ^openjdk-([0-9]+)-jdk$ ]]; then
          printf '%s\n' "${BASH_REMATCH[1]}"
        fi
      done <<<"${versions}" | _package.sort-versions
      ;;
    fedora)
      shell.command.require dnf || return "$?"
      versions="$(dnf repoquery --quiet --queryformat $'%{name} %{version}\n' \
        'java-*-openjdk-devel' 2>/dev/null)" || return 74
      # shellcheck disable=SC2030 # The second field is discarded, so nothing reads _ later.
      while IFS=' ' read -r name _; do
        if [[ "${name}" =~ ^java-([0-9]+)-openjdk-devel$ ]]; then
          printf '%s\n' "${BASH_REMATCH[1]}"
        fi
      done <<<"${versions}" | _package.sort-versions
      ;;
  esac
}

# @description Write the newest JDK feature release number available to the current platform.
#
# @noargs
# @stdout The newest JDK feature release number.
# @exitcode 0 The number was written.
# @exitcode 1 No JDK is available.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported, or the package tool is missing.
# @example
#   jdk.install "$(jdk.version.latest)"
jdk.version.latest() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  jdk.version.list | _package.latest-stable-version
}

# @description Install a JDK, select it as the default Java, and persist JAVA_HOME and PATH.
#
# @arg $1 string Optional feature release number such as 21. Defaults to jdk.version.latest.
# @exitcode 0 The JDK is installed and JAVA_HOME and PATH point to it.
# @exitcode 64 The version is not a number.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode 74 java is missing from the selected JDK.
# @exitcode other The status of the package manager or the alternatives tool.
# @example
#   jdk.install 21
#   java -version
jdk.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local version=''
  version="$(_jdk.resolve-version "${1:-}")" || return "$?"
  jdk.install-package "${version}" || return "$?"
  jdk.select "${version}" || return "$?"
  jdk.set-java-home "${version}" || return "$?"
  jdk.register-path "${version}"
}

# @description Resolve an optional JDK version to a numeric feature release.
# @internal
_jdk.resolve-version() {
  [[ "$#" -eq 1 ]] || return 64
  if [[ -z "$1" ]]; then
    jdk.version.latest
  elif ( [[ "$1" =~ ^[0-9]+$ ]] ); then
    printf '%s\n' "$1"
  else
    _arg.invalid
    return 64
  fi
}

# @description Write the Homebrew formula for an OpenJDK feature release.
# @internal
_jdk.darwin-formula() {
  [[ "$#" -eq 1 ]] || return 64
  local stable=''
  stable="$(_package.brew-formula-stable-version openjdk)" || return "$?"
  if [[ "${stable%%.*}" == "$1" ]]; then printf 'openjdk\n'; else printf 'openjdk@%s\n' "$1"; fi
}

# @description Install the OpenJDK package for a feature release.
#
# @arg $1 string Optional feature release, such as 21. Defaults to the latest one.
# @exitcode 0 The JDK package was installed.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 A platform or release is unavailable.
# @exitcode other The status of the package manager.
# @example
#   jdk.install-package 21
jdk.install-package() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local version='' platform='' formula=''
  version="$(_jdk.resolve-version "${1:-}")" || return "$?"
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      formula="$(_jdk.darwin-formula "${version}")" || return "$?"
      _package.install "${formula}" >&2
      ;;
    ubuntu) _package.install "openjdk-${version}-jdk" >&2 ;;
    fedora) _package.install "java-${version}-openjdk-devel" >&2 ;;
  esac
}

# @description Write the Java home of the specified installed JDK.
# @internal
_jdk.home() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  local platform='' home='' architecture='' formula='' prefix=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      shell.command.require brew || return "$?"
      formula="$(_jdk.darwin-formula "$1")" || return "$?"
      prefix="$(brew --prefix)" || return 74
      home="${prefix}/opt/${formula}/libexec/openjdk.jdk/Contents/Home"
      ;;
    ubuntu)
      architecture="$(_package.deb-architecture)" || return "$?"
      home="/usr/lib/jvm/java-$1-openjdk-${architecture}"
      ;;
    fedora)
      shell.command.require readlink || return "$?"
      home="$(readlink -f "/usr/lib/jvm/java-$1-openjdk")" || return 74
      ;;
  esac
  [[ -x "${home}/bin/java" ]] || return 74
  printf '%s\n' "${home}"
}

# @description Select the Java and Java compiler alternatives below a Java home.
# @internal
_jdk.select-alternatives() {
  [[ "$#" -eq 2 && -d "$2" ]] || return 64
  local tool=''
  shell.command.require "$1" || return "$?"
  for tool in java javac; do
    [[ -x "$2/bin/${tool}" ]] || return 74
    shell.command.run-as-root "$1" --set "${tool}" "$2/bin/${tool}" >&2 || return "$?"
  done
}

# @description Register an installed JDK on macOS or select the Java alternatives on Linux.
#
# @arg $1 string Installed JDK feature release.
# @exitcode 0 The JDK was registered or selected.
# @exitcode 64 The version is invalid.
# @exitcode 69 The platform or a required command is unavailable.
# @exitcode 74 The JDK was not found or could not be registered.
# @exitcode other The status of the utilities that change the default Java.
# @example
#   jdk.select 21
jdk.select() {
  local platform='' home='' destination=''
  home="$(_jdk.home "$@")" || return "$?"
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      destination="/Library/Java/JavaVirtualMachines/openjdk-$1.jdk"
      [[ "$(readlink "${destination}")" != "${home%/Contents/Home}" ]] || return 0
      if [[ ! -d /Library/Java/JavaVirtualMachines ]]; then
        shell.command.run-as-root mkdir -p /Library/Java/JavaVirtualMachines || return "$?"
      fi
      shell.command.run-as-root ln -sfn "${home%/Contents/Home}" "${destination}" >&2 || return 74
      ;;
    ubuntu) _jdk.select-alternatives update-alternatives "${home}" ;;
    fedora) _jdk.select-alternatives alternatives "${home}" ;;
  esac
}

# @description Set JAVA_HOME to an installed JDK in this shell and shell startup files.
#
# @arg $1 string Installed JDK feature release.
# @exitcode 0 JAVA_HOME was set.
# @exitcode 64 The version is invalid.
# @exitcode 69 The platform or a required command is unavailable.
# @exitcode 74 The JDK was not found.
# @exitcode other The status of the file operation.
# @example
#   jdk.set-java-home 21
jdk.set-java-home() {
  local home=''
  home="$(_jdk.home "$@")" || return "$?"
  env.set-variable JAVA_HOME "${home}"
}

# @description Add an installed JDK's bin directory to this shell and shell startup files.
#
# @arg $1 string Installed JDK feature release.
# @exitcode 0 The JDK directory is on PATH.
# @exitcode 64 The version is invalid.
# @exitcode 69 The platform or a required command is unavailable.
# @exitcode 74 The JDK was not found.
# @exitcode other The status of the file operation.
# @example
#   jdk.register-path 21
jdk.register-path() {
  local home=''
  home="$(_jdk.home "$@")" || return "$?"
  env.add-path "${home}/bin"
}
