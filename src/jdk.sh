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
  local version='' platform='' formula=''
  version="$(_jdk.resolve-version "${1:-}")" || return "$?"
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      formula="$(_jdk.darwin-formula "${version}")" || return "$?"
      _package.install "${formula}" >&2 || return "$?"
      ;;
    ubuntu) _package.install "openjdk-${version}-jdk" >&2 || return "$?" ;;
    fedora) _package.install "java-${version}-openjdk-devel" >&2 || return "$?" ;;
  esac
  jdk.select "${version}"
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
  [[ -x "${home}/bin/java" && -x "${home}/bin/javac" ]] || return 74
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

# @description Select an installed JDK and set JAVA_HOME and PATH.
#
# macOS registers the JDK with the system and Linux selects its java and javac
# alternatives. The selected JDK takes priority in this shell and in new Bash
# and Zsh sessions.
#
# @arg $1 string Installed JDK feature release.
# @set JAVA_HOME The location of the selected JDK.
# @set PATH The selected JDK bin directory comes first.
# @exitcode 0 JAVA_HOME, java, and javac use the selected JDK.
# @exitcode 64 The version is invalid.
# @exitcode 69 The platform or a required command is unavailable.
# @exitcode 74 The JDK was not found or could not be registered.
# @exitcode other The status of a system or file operation.
# @example
#   jdk.select 21
#   java -version
jdk.select() {
  local platform='' home='' destination=''
  home="$(_jdk.home "$@")" || return "$?"
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      destination="/Library/Java/JavaVirtualMachines/openjdk-$1.jdk"
      if [[ "$(readlink "${destination}")" != "${home%/Contents/Home}" ]]; then
        if [[ ! -d /Library/Java/JavaVirtualMachines ]]; then
          shell.command.run-as-root mkdir -p /Library/Java/JavaVirtualMachines || return "$?"
        fi
        shell.command.run-as-root ln -sfn "${home%/Contents/Home}" "${destination}" >&2 || return 74
      fi
      ;;
    ubuntu) _jdk.select-alternatives update-alternatives "${home}" || return "$?" ;;
    fedora) _jdk.select-alternatives alternatives "${home}" || return "$?" ;;
  esac

  local previous_home="${JAVA_HOME:-}" rest='' entry='' java_path="${home}/bin" startup=''
  if [[ -n "${PATH:-}" ]]; then
    rest="${PATH}:"
    while [[ -n "${rest}" ]]; do
      entry="${rest%%:*}"
      rest="${rest#*:}"
      [[ "${entry}" != "${home}/bin" ]] || continue
      [[ -z "${previous_home}" || "${entry}" != "${previous_home}/bin" ]] || continue
      java_path+=":${entry}"
    done
  fi

  env.set-variable JAVA_HOME "${home}" || return "$?"
  for startup in "${HOME}/.bashrc" "${HOME}/.zshrc"; do
    # shellcheck disable=SC2016 # Expand JAVA_HOME when Bash or Zsh reads the startup file.
    file.replace-text-or-append "${startup}" '^.* # BashStock JDK PATH$' \
      'case "${PATH:-}" in "$JAVA_HOME/bin" | "$JAVA_HOME/bin:"*) ;; *) export PATH="$JAVA_HOME/bin${PATH:+:$PATH}" ;; esac # BashStock JDK PATH' ||
      return "$?"
  done
  export PATH="${java_path}"
}
