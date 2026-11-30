#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2317

set -euo pipefail

# Run on a disposable GitHub Actions macOS runner.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require runner os=darwin
integration.load-library

claude-desktop.install
claude-code.install
codex.install
chatgpt.install

[[ -d /Applications/Claude.app ]]
[[ -d /Applications/ChatGPT.app ]]
claude --version
codex --version
