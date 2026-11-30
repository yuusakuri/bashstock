#!/usr/bin/env bash
# @file os-fedora
# @brief Fedora implementations of the platform operations.
# @description The module defines only internal functions called by the os module.

# @description Create a non-login Fedora system account.
# @internal
_platform.create-system-user() {
  if [[ "$#" -ne 1 ]]; then
    return 64
  fi
  command -v useradd >/dev/null 2>&1 || return 69
  useradd --system --no-create-home --home-dir /nonexistent \
    --shell /usr/sbin/nologin "$1" || return 73
}

# @description Create a Fedora login account and roll it back after password failure.
#
# Like the first account made by the Fedora installer, the account joins the
# wheel administrator group when it exists, so it can use sudo. It takes the
# login shell of the user who ran sudo, or /bin/bash.
# @internal
_platform.create-login-user() {
  if [[ "$#" -ne 2 ]]; then
    return 64
  fi
  command -v useradd >/dev/null 2>&1 || return 69
  command -v passwd >/dev/null 2>&1 || return 69
  command -v getent >/dev/null 2>&1 || return 69

  local shell=''
  shell="$(_platform.invoking-user-shell /bin/bash)" || return 74
  local options=(--create-home --home-dir "/home/$1" --shell "${shell}" --comment "$2")
  if getent group wheel >/dev/null 2>&1; then
    options+=(--groups wheel)
  fi
  useradd "${options[@]}" "$1" || return 73
  if passwd "$1" </dev/tty >/dev/tty 2>/dev/tty; then
    return 0
  fi

  if ! userdel --remove "$1" >/dev/null 2>&1; then
    _console.write-error \
      "Failed to restore the account after password setup: $1, /home/$1"
    return 74
  fi
  return 73
}

# @description Change ownership recursively without crossing Fedora mount points.
# @internal
_platform.change-owner-recursively() {
  if [[ "$#" -lt 2 || "$#" -gt 3 ]]; then
    return 64
  fi
  command -v find >/dev/null 2>&1 || return 69
  command -v chown >/dev/null 2>&1 || return 69

  local group="${3-}"
  if [[ -z "${group}" ]]; then
    group="$(id -gn "$2" 2>/dev/null)" || return 66
  fi
  find "$1" -xdev -exec chown --no-dereference "${2}:${group}" {} + || return 74
}

# @description Write a path's permission mode with GNU stat.
# @internal
_platform.path-mode() {
  if [[ "$#" -ne 1 || -z "$1" ]]; then
    return 64
  fi
  command -v stat >/dev/null 2>&1 || return 69
  stat -c '%a' -- "$1" 2>/dev/null || return 74
}

# @description Set the persistent and current Linux device names.
# @internal
_platform.set-host-name() {
  _system.set-linux-host-name "$@"
}
