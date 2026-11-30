#!/usr/bin/env bash
# @file xcode
# @brief Xcode and the Xcode Command Line Tools.
# @description The Command Line Tools are upgraded with softwareupdate, and Xcode comes from the App Store.

# shellcheck disable=SC2119,SC2120

# @description Write the newest Command Line Tools label offered by softwareupdate.
# @internal
xcode::command-line-tools::_latest-label() {
  [[ "$#" -eq 0 ]] || return 64
  command::require softwareupdate || return "$?"
  local listing='' labels=''
  # The listing is read on its own so that its failure is not taken for "no update".
  listing="$(softwareupdate --list 2>&1)" || return 74
  labels="$(printf '%s\n' "${listing}" |
    sed -n 's/^[[:space:]]*\*[[:space:]]*Label:[[:space:]]*\(Command Line Tools.*\)$/\1/p')" || return 74
  [[ -n "${labels}" ]] || return 1
  printf '%s\n' "${labels}" | awk '{print $NF "\t" $0}' | package::_sort-by-first-field | tail -n 1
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
#   xcode::command-line-tools::upgrade
#   clang --version
xcode::command-line-tools::upgrade() {
  [[ "$#" -eq 0 ]] || return 64
  package::_require-platform darwin || return "$?"
  command::require xcode-select || return "$?"
  local label='' status=0
  label="$(xcode::command-line-tools::_latest-label)" || status="$?"
  if [[ "${status}" -eq 1 ]]; then
    console::_write-error 'No Command Line Tools update is available.'
    return 0
  fi
  [[ "${status}" -eq 0 ]] || return "${status}"
  command::run-as-root softwareupdate --install "${label}" || return "$?"
  xcode-select -p >/dev/null || return 74
  pkgutil --pkg-info=com.apple.pkg.CLTools_Executables
}

# @description Print the path where the App Store installs Xcode.
# @internal
xcode::_app-path() {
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
#   xcode::install
xcode::install() {
  [[ "$#" -eq 0 ]] || return 64
  package::_require-platform darwin || return "$?"
  [[ ! -d "$(xcode::_app-path)" ]] || return 0
  console::_write-error 'Click Get in the App Store to install Xcode.'
  open 'macappstore://apps.apple.com/app/id497799835'
}
