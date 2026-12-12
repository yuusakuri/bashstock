#!/usr/bin/env bash
# @file fedora
# @brief Fedora setup.
# @description Setup functions configure a fresh Fedora installation.

# shellcheck disable=SC2119,SC2120

# @description Apply the common Fedora user configuration, stopping at the first failure.
#
# The same steps as ubuntu.setup run on Fedora: sudo is made passwordless
# for the current user, missing curl, wget, Git, Python 3, and the CA bundle are installed,
# ~/.env is registered, the editor
# of Bash and Zsh is set to code --wait, completion ignores case, English
# names are linked to localized user directories, the user joins dialout, Git
# is configured, and ~/.ssh permissions are fixed. External tools can be
# installed separately with fedora.setup-external. In supported Wayland
# sessions, Electron applications also prefer native Wayland rendering.
#
# @noargs
# @stderr The step that failed.
# @exitcode 0 Every step succeeded.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not Fedora.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of the first step that failed.
# @example
#   HOST_NAME=Workstation-01 GIT_EMAIL=alice@example.com GIT_USERNAME='Alice Example' fedora.setup
fedora.setup() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform fedora || return "$?"
  linux.setup || return "$?"
}

# @description Install GnuPG, GitHub CLI, and Git Credential Manager on Fedora when they are missing, then the other external tools.
#
# GitHub CLI is installed from its official DNF repository after checking the
# repository key against GitHub's published fingerprints. Git is configured
# to use Git Credential Manager after the missing external tools are installed.
# Wireshark is installed with packet capture allowed for the current user from
# the next login, and the Samba client without the file server; see
# wireshark.install and samba.client.install. The Samba file server is
# installed only by samba.server.install. Chromium, the OpenSSH server, Go,
# Rust, Graphviz, PlantUML, the Android SDK with its tools, the Emulator, and
# the newest SDK Platform, Flutter, Codex, Claude Code, Claude Desktop, and the
# ChatGPT app follow. The Android SDK, Claude Code, Claude Desktop, and the
# ChatGPT app are skipped with a note where they are unsupported: the Android
# SDK tools run only on x86_64, Claude Desktop only on Ubuntu 22.04 or later,
# and the ChatGPT app only on Ubuntu 24.04 or Fedora 43 or later. The Android
# Emulator needs glibc 2.30, and Flutter on arm64 needs glibc 2.34, so they
# are skipped with a note on older systems. The first failing step stops the
# setup.
#
# @noargs
# @stderr The step that failed, and the tools skipped on this system and CPU.
# @exitcode 0 Every tool was installed or was already available.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not Fedora, or a required command is missing.
# @exitcode 77 sudo refused the credentials.
# @exitcode other A package installation or repository setup failed.
# @example
#   fedora.setup-external
fedora.setup-external() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform fedora || return "$?"
  _linux.setup-external
}
