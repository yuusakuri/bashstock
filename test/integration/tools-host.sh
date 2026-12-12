#!/usr/bin/env bash
# shellcheck disable=SC2317

set -euo pipefail

# Run on a disposable GitHub Actions Ubuntu runner with systemd and Docker.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require runner os=ubuntu sudo systemd command=docker
integration.load-library

printf '== OpenSSH server\n'
net.ssh.server.install
net.ssh.server.install
systemctl is-enabled ssh
systemctl is-active ssh
mkdir -p ~/.ssh && chmod 700 ~/.ssh
ssh-keygen -q -t ed25519 -N '' -f ~/.ssh/bashstock-ci
cat ~/.ssh/bashstock-ci.pub >>~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
[[ "$(ssh -i ~/.ssh/bashstock-ci -o BatchMode=yes -o StrictHostKeyChecking=accept-new localhost 'printf connected')" == connected ]]

printf '== Samba\n'
samba.client.install
samba.server.install
samba.server.install
systemctl is-enabled smbd
systemctl is-active smbd
# The server answers an anonymous listing of its shares.
smbclient --list localhost --no-pass | grep -F 'IPC$'

printf '== Wireshark\n'
wireshark.install
wireshark.install
getent group wireshark | cut -d: -f4 | tr ',' '\n' | grep -Fx "$(id -un)"
# A new login applies the group, and dumpcap then lists the interfaces without sudo.
sudo -n -u "$(id -un)" -i dumpcap -D | grep -F lo

printf '== Supabase CLI\n'
supabase.install
supabase.install
supabase --version
project="$(mktemp -d)"
(
  cd "$project"
  supabase init
  supabase start -x studio,imgproxy,edge-runtime,logflare,vector,supavisor
  supabase status
  supabase stop --no-backup
)

printf '== Ubuntu Server ISO\n'
iso_directory="$(mktemp -d)"
version="$(ubuntu.server-iso-versions amd64 | tail -n 1)"
ubuntu.download-server-iso "$version" amd64 "$iso_directory/server.iso"
[[ "$(stat -c %s "$iso_directory/server.iso")" -gt 1000000000 ]]
rm -f -- "$iso_directory/server.iso"

printf '== QMK CLI\n'
qmk.cli.install
qmk.cli.install
qmk --version
qmk setup --yes --home "$HOME/qmk_firmware"
qmk compile --keyboard handwired/onekey/promicro --keymap default
find "$HOME/qmk_firmware" -maxdepth 1 -name 'handwired_onekey_promicro_default.hex' | grep . >/dev/null
# With the firmware tree in place, installing again also runs qmk doctor.
qmk.cli.install 2>&1 | tee /tmp/bashstock-qmk-install.log
grep -F 'QMK Doctor is checking your environment' /tmp/bashstock-qmk-install.log
