#!/usr/bin/env bash
# @file graphviz
# @brief Graphviz installation.
# @description Graphviz is installed from the platform package source.

# shellcheck disable=SC2119,SC2120

# @description Install Graphviz from the platform package manager.
#
# @arg $1 string Optional version. Defaults to the newest one.
# @exitcode 0 Graphviz is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode other The status of the package manager.
# @example
#   graphviz.install
#   dot -Tpng graph.dot -o graph.png
graphviz.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-version graphviz "${1:-}"
}
