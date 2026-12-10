#!/usr/bin/env bash
# @file vscode
# @brief Visual Studio Code installation and settings.
# @description VS Code is installed from Microsoft's package source.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Remove the VS Code user data directory.
#
# VS Code is not checked for running instances.
#
# @arg $1 string Optional directory to remove. Defaults to the standard user data directory.
# @exitcode 0 The directory was removed.
# @exitcode 64 More than one argument was given.
# @exitcode 66 The directory does not exist, is /, or is a symbolic link.
# @exitcode 74 The directory could not be removed.
# @example
#   vscode.remove-user-data
vscode.remove-user-data() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local directory=''
  if [[ "$#" -eq 1 ]]; then
    directory="$1"
  elif [[ "$(system.operating-system)" == darwin ]]; then
    directory="${HOME}/Library/Application Support/Code"
  else
    directory="${HOME}/.config/Code"
  fi
  [[ -n "${directory}" && "${directory}" != / && -d "${directory}" && ! -L "${directory}" ]] || return 66
  rm -rf -- "${directory}" || return 74
}

# @description Set VS Code as the default application for text and source file types on macOS.
#
# The types are the uniform type identifiers that macOS declares for plain
# text, Markdown, data files such as JSON and CSV, logs, and source code and
# scripts. TypeScript's .ts shares its type with MPEG-2 transport stream
# video, so that type opens in VS Code too. Web pages, which belong to the
# web browser, and Unix executables,
# which belong to Terminal, are not among them, so macOS asks nothing. Files
# whose extension macOS declares no type for, such as .go, cannot be given a
# default; VS Code opens them when it is the only application that claims
# them. The types are set with mac.app.default.set, so duti is not needed.
#
# @noargs
# @exitcode 0 VS Code opens the listed types.
# @exitcode 1 Launch Services refused a type.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, or osascript is unavailable.
# @exitcode other The status of osascript.
# @example
#   vscode.set-default-app
vscode.set-default-app() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  local types=(
    public.plain-text net.daringfireball.markdown public.json public.yaml public.xml com.apple.log
    public.comma-separated-values-text public.tab-separated-values-text public.css
    com.netscape.javascript-source public.shell-script public.bash-script public.zsh-script
    public.python-script public.ruby-script public.php-script com.sun.java-source public.c-source
    public.c-header public.c-plus-plus-source public.c-plus-plus-header public.source-code
    public.mpeg-2-transport-stream
  )
  mac.app.default.set com.microsoft.VSCode "${types[@]}" || return "$?"
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
    -kill -r -domain local -domain system -domain user >/dev/null 2>&1
  killall Finder >/dev/null 2>&1 || true
}

# @description Register the Microsoft VS Code repository for the current Linux platform.
# @internal
_vscode.register-repository() {
  [[ "$#" -eq 1 ]] || return 64
  if [[ "$1" == 'ubuntu' ]]; then
    local architecture=''
    architecture="$(_package.deb-architecture)" || return "$?"
    # The code package adds its own definition of this repository. Current
    # packages honor the debconf answer; older ones, such as the 1.85 series for
    # Ubuntu 18.04, keep an existing vscode.list. That file therefore holds only
    # comments, which also replaces an earlier entry that would duplicate ours.
    printf 'code code/add-microsoft-repo boolean false\n' |
      shell.command.run-as-root debconf-set-selections || return 74
    file.write-text /etc/apt/sources.list.d/vscode.list \
      '# BashStock defines the VS Code repository in vscode.sources.'$'\n''# This file stops the code package from adding a second definition.'$'\n' || return "$?"
    _package.apt-register-repository vscode https://packages.microsoft.com/keys/microsoft.asc \
      https://packages.microsoft.com/repos/code stable main "${architecture}"
  else
    _package.dnf-register-repository vscode "[code]
name=Visual Studio Code
baseurl=https://packages.microsoft.com/yumrepos/vscode
enabled=1
autorefresh=1
type=rpm-md
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
"
  fi
}

# @description Write VS Code versions available to the current platform.
#
# @noargs
# @stdout VS Code versions, one per line; on Ubuntu only builds that the installed C library can run.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported.
# @exitcode 74 The repository index could not be downloaded.
# @example
#   vscode.versions | tail -n 1
vscode.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local platform='' architecture=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      _package.cask-versions visual-studio-code
      ;;
    ubuntu)
      architecture="$(_package.deb-architecture)" || return "$?"
      _package.deb-runnable-versions \
        "https://packages.microsoft.com/repos/code/dists/stable/main/binary-${architecture}/Packages.gz" \
        code
      ;;
    fedora)
      _package.rpm-repository-versions https://packages.microsoft.com/yumrepos/vscode code
      ;;
  esac
}

# @description Open the Extensions view in VS Code.
#
# @noargs
# @exitcode 0 VS Code opened the Extensions view.
# @exitcode 64 An argument was given.
# @exitcode 69 The code command is unavailable.
# @exitcode other The status of code.
# @example
#   vscode.show-extensions
vscode.show-extensions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  shell.command.require code || return "$?"
  code --command workbench.view.extensions
}

# @description Install VS Code from the Microsoft repository or Homebrew.
#
# On Ubuntu, a version is accepted only when the installed C library can run it,
# and an omitted version selects the newest such build.
#
# @arg $1 string Optional version from vscode.versions; on macOS only the current version. Defaults to the newest runnable one.
# @exitcode 0 VS Code is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable or cannot run here.
# @exitcode 74 The repository or its key could not be downloaded.
# @exitcode other The status of the package manager.
# @example
#   vscode.install
#   code --version
vscode.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local platform=''
  platform="$(_package.platform)" || return "$?"
  if [[ "${platform}" == 'darwin' ]]; then
    _package.install-cask visual-studio-code "${1:-}"
    return
  fi
  local version="${1:-}" versions=''
  if [[ "${platform}" == 'ubuntu' ]]; then
    # APT would pick the newest build even when the installed C library cannot run it.
    versions="$(vscode.versions)" || return "$?"
    version="$(_package.select-listed-version "${versions}" "${version}" 'VS Code')" || return "$?"
  fi
  _vscode.register-repository "${platform}" || return "$?"
  _package.install-version code "${version}"
}
