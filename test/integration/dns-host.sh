#!/usr/bin/env bash
# shellcheck disable=SC2317

# errtrace runs the ERR trap below also when a library function fails.
set -Eeuo pipefail

# Run on a disposable GitHub Actions Ubuntu runner. Most runner images link
# /etc/resolv.conf to systemd-resolved, but some write it as a plain file, so
# the script accepts either start. It switches the DNS manager in both
# directions and leaves the runner's uplink to systemd-networkd.

# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require runner os=ubuntu sudo systemd
integration.load-library

# @description Show the resolver state after a failed step.
#
# Some arm64 runners of the same image start with a plain /etc/resolv.conf
# and ignore the drop-in, so the state tells a runner change from a fault.
show_dns_state() {
  local status="$?"
  set +x
  printf '== DNS state after the failure\n' >&2
  ls -l /etc/resolv.conf >&2 || true
  sudo ls -la /etc/systemd/resolved.conf.d /run/systemd/resolved.conf.d >&2 || true
  systemd-analyze cat-config systemd/resolved.conf 2>&1 | grep -v '^#' >&2 || true
  resolvectl status >&2 || true
  sudo journalctl -b -u systemd-resolved --no-pager 2>&1 | tail -n 30 >&2 || true
  exit "$status"
}
trap show_dns_state ERR

resolved_link=/run/systemd/resolve/stub-resolv.conf
google_dropin=/etc/systemd/resolved.conf.d/90-bashstock-google.conf

printf '== systemd-resolved\n'
ls -l /etc/resolv.conf
systemctl is-active systemd-resolved || true
set -x
start="$(net.dns.manager)"
[[ "${start}" == systemd-resolved || ( "${start}" == unknown && ! -L /etc/resolv.conf ) ]]
net.dns.use-systemd-resolved
net.dns.use-systemd-resolved
[[ "$(readlink /etc/resolv.conf)" == *"${resolved_link}" ]]
if [[ "${start}" == systemd-resolved ]]; then
  # The link already pointed at systemd-resolved, so nothing needed a backup.
  [[ -z "$(find /etc -maxdepth 1 -name 'resolv.conf.bashstock-*')" ]]
else
  # The plain file was kept once, and the second call found the link in place.
  [[ "$(find /etc -maxdepth 1 -name 'resolv.conf.bashstock-*' -type f | wc -l)" -eq 1 ]]
fi

net.dns.use-google
net.dns.use-google
[[ "$(stat -c '%a %U' "${google_dropin}")" == '644 root' ]]
sudo -u systemd-resolve cat "${google_dropin}" >/dev/null
resolvectl dns | grep -F 8.8.8.8
sudo systemctl restart systemd-resolved
resolvectl dns | grep -F 8.8.4.4
net.dns.test example.com

printf '== NetworkManager\n'
# NetworkManager must not take the runner's uplink away from systemd-networkd.
sudo install -d -m 0755 /etc/NetworkManager/conf.d
printf '[keyfile]\nunmanaged-devices=interface-name:eth*;interface-name:en*\n' |
  sudo tee /etc/NetworkManager/conf.d/00-ci-unmanaged.conf >/dev/null
sudo apt-get update >/dev/null
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y network-manager >/dev/null
sudo systemctl start NetworkManager
sudo nmcli connection add type dummy ifname bsdummy0 con-name bashstock-dummy \
  ipv4.method manual ipv4.addresses 192.0.2.10/24 ipv4.dns 1.1.1.1 ipv6.method disabled >/dev/null
sudo nmcli connection up bashstock-dummy >/dev/null

net.dns.use-network-manager
[[ "$(net.dns.manager)" == network-manager ]]
[[ "$(readlink /etc/resolv.conf)" == /run/NetworkManager/resolv.conf ]]
# The systemd-resolved link was kept before it was replaced.
[[ "$(readlink "$(find /etc -maxdepth 1 -name 'resolv.conf.bashstock-*' -type l | head -n 1)")" == *"${resolved_link}" ]]

# A VPN connection keeps its own DNS server.
sudo nmcli connection add type wireguard ifname bswg0 con-name bashstock-vpn \
  ipv4.method manual ipv4.addresses 198.51.100.2/32 ipv4.dns 192.0.2.53 ipv6.method disabled \
  wireguard.private-key "$(head -c 32 /dev/urandom | base64)" >/dev/null
sudo nmcli connection up bashstock-vpn >/dev/null

net.dns.use-google
[[ "$(nmcli -g ipv4.dns connection show bashstock-dummy)" == '8.8.8.8,8.8.4.4' ]]
[[ "$(nmcli -g ipv4.ignore-auto-dns connection show bashstock-dummy)" == yes ]]
[[ "$(nmcli -g ipv4.dns connection show bashstock-vpn)" == 192.0.2.53 ]]
# Docker configures docker0 itself; NetworkManager only observes it.
if nmcli -t -f NAME connection show --active | grep -x docker0 >/dev/null; then
  [[ -z "$(nmcli -g ipv4.dns connection show docker0)" ]]
fi
grep -F 'nameserver 8.8.8.8' /etc/resolv.conf
sudo systemctl restart NetworkManager
sleep 3
grep -F 'nameserver 8.8.8.8' /etc/resolv.conf

printf '== back to systemd-resolved\n'
sudo nmcli connection delete bashstock-vpn >/dev/null
net.dns.use-systemd-resolved
[[ "$(net.dns.manager)" == systemd-resolved ]]
resolvectl dns | grep -F 8.8.8.8
net.dns.test example.com
