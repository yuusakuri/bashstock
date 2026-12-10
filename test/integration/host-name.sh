#!/usr/bin/env bash
# shellcheck disable=SC1091

set -euo pipefail

# Set the device names twice and read them back. This changes the machine
# name, so it runs only on a disposable runner or container.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require disposable
integration.load-library

platform="$(_platform.identifier)"
keys=()
previous=()
hosts_backup=''
case "${platform}" in
  darwin) keys=(ComputerName LocalHostName HostName) ;;
  ubuntu | fedora) keys=(static transient pretty) ;;
  *)
    printf 'integration: Device names are tested on macOS, Ubuntu, and Fedora, not %s.\n' "${platform}" >&2
    exit 69
    ;;
esac
for key in "${keys[@]}"; do
  if [[ "${platform}" == darwin ]]; then
    value="$(scutil --get "${key}" 2>/dev/null)" || value=''
  else
    value="$(hostnamectl "--${key}")"
  fi
  previous+=("${value}")
done
if [[ "${platform}" == ubuntu ]]; then
  hosts_backup="$(mktemp)"
  cat /etc/hosts >"${hosts_backup}"
fi

# @description Restore the saved names and Ubuntu local host entries even after a failed check.
restore_names() {
  local index=0 key=''
  for key in "${keys[@]}"; do
    if [[ "${platform}" == darwin ]]; then
      shell.command.run-as-root scutil --set "${key}" "${previous[index]}"
    else
      shell.command.run-as-root hostnamectl "--${key}" set-hostname "${previous[index]}"
    fi
    index=$((index + 1))
  done
  if [[ -n "${hosts_backup}" ]]; then
    shell.command.run-as-root cp "${hosts_backup}" /etc/hosts
    rm -f -- "${hosts_backup}"
  fi
}
trap restore_names EXIT

for attempt in 1 2; do
  system.set-host-name BashStock-Test-01
  [[ "$(system.host-name)" == bashstock-test-01 ]]
  for key in "${keys[@]}"; do
    expected_name=bashstock-test-01
    case "${key}" in
      ComputerName | pretty) expected_name=BashStock-Test-01 ;;
    esac
    if [[ "${platform}" == darwin ]]; then
      [[ "$(scutil --get "${key}")" == "${expected_name}" ]]
    else
      [[ "$(hostnamectl "--${key}")" == "${expected_name}" ]]
    fi
  done
  printf 'PASS: device names on %s, attempt %s\n' "${platform}" "${attempt}"
done
if [[ "${platform}" != darwin ]]; then
  shell.command.run-as-root systemctl restart systemd-hostnamed
  [[ "$(hostnamectl --static)" == bashstock-test-01 ]]
  [[ "$(hostnamectl --pretty)" == BashStock-Test-01 ]]
  [[ "$(cat /etc/hostname)" == bashstock-test-01 ]]
  printf 'PASS: persistent name after restarting systemd-hostnamed\n'
fi
