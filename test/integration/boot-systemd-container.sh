#!/usr/bin/env bash

set -euo pipefail

# Run as the first process of a disposable privileged Ubuntu or Fedora
# container. It installs systemd and the tools the checks need, creates the
# sudo user tester, and then hands PID 1 over to systemd.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require container os=linux root
integration.prepare-apt
if [[ -f /etc/fedora-release ]]; then
  integration.use-fedora-34-archive
  dnf install -y systemd git curl ca-certificates python3 procps-ng sudo
  init=/usr/lib/systemd/systemd
else
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y systemd systemd-sysv dbus git curl \
    ca-certificates python3 procps sudo
  init=/lib/systemd/systemd
fi

useradd --create-home --shell /bin/bash tester
printf 'tester ALL=(ALL) NOPASSWD: ALL\n' >/etc/sudoers.d/tester
if [[ -f /etc/fedora-release ]]; then
  # The PAM stack of Fedora container images rejects the account check for new
  # users ("cannot retrieve authentication info"); a booted system does not.
  printf 'Defaults !pam_acct_mgmt, !pam_session\n' >>/etc/sudoers.d/tester
fi
chmod 0440 /etc/sudoers.d/tester
touch /var/tmp/bashstock-container-ready
exec "$init"
