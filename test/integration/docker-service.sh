#!/usr/bin/env bash
# shellcheck disable=SC1091

set -euo pipefail

# Run as the sudo user tester inside a container whose PID 1 is systemd,
# started by boot-systemd-container.sh.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require container os=linux sudo systemd
integration.load-library

version="$(_docker.versions | tail -n 1)"
[[ -n "$version" ]]
printf 'Docker selected version: %s\n' "$version"
docker.install "$version"
docker.install "$version"
if [[ -f /etc/fedora-release ]]; then
  [[ "$(rpm -q --qf '%{EPOCH}:%{VERSION}-%{RELEASE}' docker-ce)" == "$version" ]]
else
  [[ "$(dpkg-query -W -f='${Version}' docker-ce)" == "$version" ]]
fi
systemctl is-enabled docker
systemctl is-active docker
sudo docker info >/dev/null

# The docker group applies to sessions that start after docker.install. sudo
# reuses the caller's groups when the target is the same user, so su starts the
# new login session.
id -nG "$(id -un)" | grep -w docker >/dev/null
sudo su -l "$(id -un)" -c 'docker run --rm hello-world' | grep -F 'Hello from Docker!'
