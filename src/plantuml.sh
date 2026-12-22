#!/usr/bin/env bash
# @file plantuml
# @brief PlantUML installation.
# @description PlantUML is installed from its releases.

# shellcheck disable=SC2119,SC2120

# @description Install PlantUML from the platform package manager.
#
# @arg $1 string Optional version. Defaults to the newest one.
# @exitcode 0 PlantUML is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode other The status of the package manager.
# @example
#   plantuml.install
#   plantuml -tsvg diagram.puml
plantuml.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-version plantuml "${1:-}"
}
