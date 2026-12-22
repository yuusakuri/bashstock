#!/usr/bin/env bash
# shellcheck disable=SC1091

set -euo pipefail

# Run inside a disposable Ubuntu or Fedora container. Service behavior is
# exercised separately on a runner whose PID 1 is systemd.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require container os=linux root
integration.prepare-apt
if [[ -f /etc/fedora-release ]]; then
  integration.use-fedora-34-archive
  dnf install -y git curl ca-certificates python3 procps-ng sudo
else
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y git curl ca-certificates python3 procps sudo
fi

mkdir -p /tmp/bashstock-test-bin
cat >/tmp/bashstock-test-bin/systemctl <<'SYSTEMCTL'
#!/usr/bin/env bash
[[ "$*" == 'enable --now docker' ]] || exit 64
printf '%s\n' "$*" >>/tmp/bashstock-systemctl.log
SYSTEMCTL
chmod +x /tmp/bashstock-test-bin/systemctl
export PATH="/tmp/bashstock-test-bin:$PATH"
touch /root/.bashrc /root/.zshrc
integration.load-library

versions="$(_docker.versions)"
[[ -n "$versions" ]]
version="$(printf '%s\n' "$versions" | tail -n 1)"
[[ -n "$version" ]]
older="$(printf '%s\n' "$versions" | tail -n 2 | head -n 1)"
printf 'Docker selected version: %s\n' "$version"
docker.install "$version"
docker.install "$version"
[[ "$(grep -Fxc -- 'enable --now docker' /tmp/bashstock-systemctl.log)" -eq 2 ]]
docker --version
docker compose version
docker buildx version

if [[ -f /etc/fedora-release ]]; then
  [[ "$(stat -c %a /etc/yum.repos.d/docker-ce.repo)" == 644 ]]
  installed="$(rpm -q --qf '%{EPOCH}:%{VERSION}-%{RELEASE}\n' docker-ce)"
  [[ "$installed" == "$version" ]]
else
  [[ "$(stat -c %a /etc/apt/sources.list.d/docker.sources)" == 644 ]]
  [[ "$(stat -c %a /etc/apt/keyrings/docker.asc)" == 644 ]]
  installed="$(dpkg-query -W -f='${Version}' docker-ce)"
  [[ "$installed" == "$version" ]]
  apt-get update
fi

if [[ -n "$older" && "$older" != "$version" ]]; then
  printf 'Docker older version: %s\n' "$older"
  docker.install "$older"
  if [[ -f /etc/fedora-release ]]; then
    installed="$(rpm -q --qf '%{EPOCH}:%{VERSION}-%{RELEASE}\n' docker-ce)"
  else
    installed="$(dpkg-query -W -f='${Version}' docker-ce)"
  fi
  [[ "$installed" == "$older" ]]
  docker --version
  docker.install "$version"
  if [[ -f /etc/fedora-release ]]; then
    installed="$(rpm -q --qf '%{EPOCH}:%{VERSION}-%{RELEASE}\n' docker-ce)"
  else
    installed="$(dpkg-query -W -f='${Version}' docker-ce)"
  fi
  [[ "$installed" == "$version" ]]
fi
