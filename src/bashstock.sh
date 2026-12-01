#!/usr/bin/env bash
# @file bashstock
# @brief The loaded BashStock library itself.
# @description Functions that describe the library, such as its version.

# @description Write the version of the loaded BashStock library.
#
# The version is the release that installed the library, such as 0.6.0.
#
# @noargs
# @stdout The version.
# @exitcode 0 The version was written.
# @exitcode 64 An argument was given.
# @example
#   bashstock.version
#   # 0.6.0
bashstock.version() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  printf '%s\n' "${BASHSTOCK_VERSION}"
}
