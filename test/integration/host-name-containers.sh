#!/usr/bin/env bash

set -euo pipefail

# Run host-name.sh in Ubuntu 24.04 and Fedora 44 containers whose PID 1 is
# systemd. The containers are created and removed here, so any machine with
# Docker can run it.
# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require command=docker
project_root="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)"
container_name="bashstock-host-name-$$"
image_name="bashstock-host-name-test:$$"

# @description Remove only the disposable container and image created by this test.
cleanup() {
  docker rm -f "${container_name}" >/dev/null 2>&1 || true
  docker image rm "${image_name}" >/dev/null 2>&1 || true
}
trap cleanup EXIT

for base_image in ubuntu:24.04 fedora:44; do
  # The build context holds lib.bash, whose integration.prepare-apt makes apt survive an unreachable archive.
  docker build --build-arg "BASE_IMAGE=${base_image}" -t "${image_name}" -f - "${project_root}/test/integration" <<'DOCKER'
ARG BASE_IMAGE=ubuntu:24.04
FROM ${BASE_IMAGE}
ENV container=docker
COPY lib.bash /tmp/bashstock-integration-lib.bash
RUN if command -v apt-get >/dev/null; then bash -c 'source /tmp/bashstock-integration-lib.bash && integration.prepare-apt' && apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y systemd systemd-sysv dbus python3; else dnf --disablerepo=updates --disablerepo=fedora-cisco-openh264 --setopt=timeout=30 install -y systemd dbus python3; fi
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
DOCKER
  docker run -d --name "${container_name}" --privileged --cgroupns=private \
    --tmpfs /run --tmpfs /run/lock \
    -v "${project_root}:/opt/bashstock:ro" "${image_name}"
  for _ in {1..30}; do
    docker exec "${container_name}" hostnamectl --static >/dev/null 2>&1 && break
    sleep 1
  done
  # Docker mounts these files separately. The test uses files in the container's
  # own filesystem so that systemd can replace them atomically, as on an installed OS.
  docker exec "${container_name}" bash -c '
    set -e
    systemctl stop systemd-hostnamed
    cp /etc/hostname /tmp/hostname.saved
    cp /etc/hosts /tmp/hosts.saved
    umount /etc/hostname
    umount /etc/hosts
    cp /tmp/hostname.saved /etc/hostname
    cp /tmp/hosts.saved /etc/hosts
    printf "127.0.1.1 previous-host alias # retained alias\n" >>/etc/hosts
    systemctl start systemd-hostnamed
    bash /opt/bashstock/test/integration/host-name.sh
  '
  docker rm -f "${container_name}" >/dev/null
  docker image rm "${image_name}" >/dev/null
 done
