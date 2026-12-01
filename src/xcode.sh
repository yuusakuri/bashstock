#!/usr/bin/env bash
# @file xcode
# @brief Xcode and the Xcode Command Line Tools.
# @description The Command Line Tools are installed and upgraded with softwareupdate, and Xcode comes from the App Store.

# shellcheck disable=SC2119,SC2120

# @description Write the newest Command Line Tools label offered by softwareupdate.
#
# The labels are compared with awk alone: on a Mac without the Command Line
# Tools, /usr/bin/python3 only asks to install them.
# @internal
_xcode.command-line-tools.latest-label() {
  [[ "$#" -eq 0 ]] || return 64
  command.require softwareupdate || return "$?"
  local listing='' labels=''
  # The listing is read on its own so that its failure is not taken for "no update".
  listing="$(softwareupdate --list 2>&1)" || return 74
  labels="$(printf '%s\n' "${listing}" |
    sed -n 's/^[[:space:]]*\*[[:space:]]*Label:[[:space:]]*\(Command Line Tools.*\)$/\1/p')" || return 74
  [[ -n "${labels}" ]] || return 1
  printf '%s\n' "${labels}" | awk '
    # Split the first dotted number of the last field, as in 26.6-26.6 or Xcode-16.10.
    function parts(label, numbers,    field, count) {
      field = label
      sub(/.*[[:space:]]/, "", field)
      if (!match(field, /[0-9]+(\.[0-9]+)*/)) return 0
      return split(substr(field, RSTART, RLENGTH), numbers, ".")
    }
    function newer(left, right,    a, b, n, m, i, x, y) {
      n = parts(left, a)
      m = parts(right, b)
      for (i = 1; i <= (n > m ? n : m); i++) {
        x = (i <= n ? a[i] + 0 : 0)
        y = (i <= m ? b[i] + 0 : 0)
        if (x != y) return x > y
      }
      return 0
    }
    NR == 1 || newer($0, best) { best = $0 }
    END { if (best != "") print best }
  '
}

# @description Print the file that makes softwareupdate offer the Command Line Tools.
#
# softwareupdate lists the tools for installation only while this file exists.
# @internal
_xcode.command-line-tools.marker() {
  printf '%s\n' /tmp/.com.apple.dt.CommandLineTools.installondemand.in-progress
}

# @description Open the Software Update pane of System Settings.
# @internal
_xcode.open-software-update() {
  open 'x-apple.systempreferences:com.apple.Software-Update-Settings.extension' >/dev/null 2>&1 || true
}

# @description Install the Xcode Command Line Tools from Software Update when they are missing.
#
# Apple offers the tools only for recent macOS releases (in December 2026,
# macOS 26.2 and later among the macOS 26 releases). When Software Update
# offers no tools for this macOS version, nothing is installed, the Software
# Update pane of System Settings opens, and the function asks to update macOS
# first.
#
# @noargs
# @stderr A message asking to update macOS when Software Update offers no tools.
# @exitcode 0 The tools are installed.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, xcode-select or softwareupdate is unavailable, or Software Update offers no tools for this macOS version.
# @exitcode 74 The marker file could not be created, softwareupdate could not list updates, or xcode-select finds no tools after the installation.
# @exitcode other The status of softwareupdate.
# @example
#   xcode.command-line-tools.install
#   git --version
xcode.command-line-tools.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  command.require xcode-select || return "$?"
  xcode-select -p >/dev/null 2>&1 && return 0
  local marker='' created=0 label='' found=0 status=0 version=''
  marker="$(_xcode.command-line-tools.marker)" || return 74
  if [[ ! -e "${marker}" ]]; then
    : >"${marker}" || return 74
    created=1
  fi
  label="$(_xcode.command-line-tools.latest-label)" || found="$?"
  if [[ "${found}" -eq 0 ]]; then
    command.run-as-root softwareupdate --install "${label}" || status="$?"
  fi
  [[ "${created}" -eq 0 ]] || rm -f -- "${marker}"
  if [[ "${found}" -eq 1 ]]; then
    version="$(sw_vers -productVersion 2>/dev/null)" || version=''
    _console.write-error "Software Update offers no Command Line Tools for macOS ${version:-of this version}. Apple provides them only for recent releases, so update macOS in System Settings and run this again."
    _xcode.open-software-update
    return 69
  fi
  [[ "${found}" -eq 0 ]] || return "${found}"
  [[ "${status}" -eq 0 ]] || return "${status}"
  xcode-select -p >/dev/null 2>&1 || return 74
}

# @description Update Xcode Command Line Tools without removing the installed tools.
#
# When softwareupdate offers no Command Line Tools update, nothing changes.
#
# @noargs
# @stdout The package information of the updated tools.
# @stderr A message when no update is available.
# @exitcode 0 The tools were updated, or no update is available.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, or softwareupdate or xcode-select is unavailable.
# @exitcode 74 softwareupdate could not list updates, or xcode-select finds no tools after the update.
# @exitcode other The status of softwareupdate or pkgutil.
# @example
#   xcode.command-line-tools.upgrade
#   clang --version
xcode.command-line-tools.upgrade() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  command.require xcode-select || return "$?"
  local label='' status=0
  label="$(_xcode.command-line-tools.latest-label)" || status="$?"
  if [[ "${status}" -eq 1 ]]; then
    _console.write-error 'No Command Line Tools update is available.'
    return 0
  fi
  [[ "${status}" -eq 0 ]] || return "${status}"
  command.run-as-root softwareupdate --install "${label}" || return "$?"
  xcode-select -p >/dev/null || return 74
  pkgutil --pkg-info=com.apple.pkg.CLTools_Executables
}

# @description Print the path where the App Store installs Xcode.
# @internal
_xcode.app-path() {
  printf '%s\n' /Applications/Xcode.app
}

# @description Open the App Store page of Xcode when Xcode is not installed.
#
# Xcode comes only from the App Store, which needs the user's Apple Account,
# so the download is left to the user. An installed Xcode is left unchanged.
#
# @noargs
# @stderr What to do in the App Store.
# @exitcode 0 Xcode is installed, or its App Store page opened.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of open.
# @example
#   xcode.install
xcode.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  [[ ! -d "$(_xcode.app-path)" ]] || return 0
  _console.write-error 'Click Get in the App Store to install Xcode.'
  open 'macappstore://apps.apple.com/app/id497799835'
}

# @description Write the developer directory of the App Store Xcode, which xcode-select selects.
# @internal
_xcode.developer-path() {
  printf '%s/Contents/Developer\n' "$(_xcode.app-path)"
}

# @description Prepare Xcode for command-line builds: select it, accept its license, and run its first launch.
#
# Xcode comes from the App Store and can still be downloading, so without it
# the function asks the user to finish the installation and press Enter, and
# fails when Xcode is still missing. xcode-select then points to Xcode instead
# of the Command Line Tools, so xcodebuild and simctl work; the license is
# accepted and the components of the first launch are installed. Each step is
# skipped when it is already done, so running it again changes nothing.
#
# @noargs
# @stderr What to do while Xcode is missing.
# @exitcode 0 Xcode is selected, its license is accepted, and its first launch is done.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, or Xcode is still missing.
# @exitcode 77 sudo authentication failed.
# @exitcode other The status of xcode-select, xcodebuild, or reading the terminal.
# @example
#   xcode.setup
xcode.setup() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  local app='' developer=''
  app="$(_xcode.app-path)"
  developer="$(_xcode.developer-path)"
  if [[ ! -d "${app}" ]]; then
    _console.write-error 'Xcode is not installed yet; finish installing it from the App Store.'
    if terminal.is-available; then
      shell.pause 'Press Enter after Xcode is installed. ' || return "$?"
    fi
    if [[ ! -d "${app}" ]]; then
      _console.write-error "Xcode is missing at ${app}; install it from the App Store and run this again."
      return 69
    fi
  fi
  if [[ "$(xcode-select -p 2>/dev/null)" != "${developer}" ]]; then
    command.run-as-root xcode-select -s "${app}" || return "$?"
  fi
  xcodebuild -license check >/dev/null 2>&1 || command.run-as-root xcodebuild -license accept || return "$?"
  xcodebuild -checkFirstLaunchStatus >/dev/null 2>&1 || command.run-as-root xcodebuild -runFirstLaunch
}

# @description Install the iOS Simulator runtime of the selected Xcode when no iOS runtime is available.
#
# The runtime is a download of several gigabytes. An available iOS runtime is
# left unchanged, so running it again downloads nothing; one that the selected
# Xcode cannot use does not count.
#
# @noargs
# @exitcode 0 An iOS Simulator runtime is installed.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS, or xcrun or xcodebuild is unavailable.
# @exitcode other The status of xcodebuild.
# @example
#   xcode.setup && xcode.ios-simulator.install
xcode.ios-simulator.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  command.require xcrun || return "$?"
  command.require xcodebuild || return "$?"
  # An unavailable runtime, such as one left by an earlier Xcode, does not count.
  xcrun simctl list runtimes available 2>/dev/null | grep -q '^iOS ' && return 0
  xcodebuild -downloadPlatform iOS
}
