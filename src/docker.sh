#!/usr/bin/env bash
# @file docker
# @brief Docker installation, containers, and volumes, Colima, and Rancher Desktop.
# @description Container functions wrap one docker command each and return 69 when docker is unavailable; Colima is installed with Homebrew on macOS, and Rancher Desktop from its official releases.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Run an external command while preserving its output and status.
# @internal
_docker.run-command() { [[ "$#" -ge 1 ]] || return 64; command -v "$1" >/dev/null 2>&1 || return 69; local command_name="$1"; shift; command "$command_name" "$@"; }

# @description List running Docker containers.
#
# @noargs
# @stdout The output of docker ps.
# @exitcode 0 The containers were written.
# @exitcode 64 An argument was given.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of docker ps.
# @example
#   docker.container.list-running
docker.container.list-running() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command docker ps; }

# @description List Docker containers.
#
# @noargs
# @stdout The output of docker ps -a.
# @exitcode 0 The containers were written.
# @exitcode 64 An argument was given.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of docker ps.
# @example
#   docker.container.list
docker.container.list() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command docker ps -a; }

# @description Copy files between a Docker container and the host.
#
# @arg $1 string Container name or ID.
# @arg $2 string Path in the container.
# @arg $3 string Optional host destination. Defaults to the current directory.
# @exitcode 0 The files were copied.
# @exitcode 64 The argument count is not two or three.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of docker cp.
# @example
#   docker.container.pull web /var/log/nginx ./logs
docker.container.pull() { [[ "$#" -ge 2 && "$#" -le 3 ]] || { _arg.invalid; return 64; }; local container="$1" source="$2" destination="${3:-.}"; _docker.run-command docker cp "$container:$source" "$destination"; }

# @description Copy a host path into a container.
#
# @arg $1 string Container name or ID.
# @arg $2 string Path on the host.
# @arg $3 string Optional destination in the container. Defaults to its working directory.
# @exitcode 0 The files were copied.
# @exitcode 64 The argument count is not two or three.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of docker cp.
# @example
#   docker.container.push web ./nginx.conf /etc/nginx/nginx.conf
docker.container.push() {
  [[ "$#" -ge 2 && "$#" -le 3 ]] || { _arg.invalid; return 64; }
  _docker.run-command docker cp "$2" "$1:${3:-.}"
}

# @description Run an interactive shell or a command in a container.
#
# Without COMMAND, Bash is used when the container has it and sh otherwise,
# with a terminal attached. A COMMAND receives standard input without a
# terminal, so it also works from scripts and CI.
#
# @arg $1 string Container name or ID.
# @arg $@ string Optional command and its arguments.
# @exitcode 0 The shell or command exited successfully.
# @exitcode 64 No container was given.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of docker exec.
# @example
#   docker.container.shell web
#   docker.container.shell web nginx -t
docker.container.shell() {
  [[ "$#" -ge 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  local container="$1"
  shift
  if [[ "$#" -eq 0 ]]; then
    _docker.run-command docker exec -it "${container}" sh -c 'if command -v bash >/dev/null 2>&1; then exec bash; fi; exec sh'
  else
    _docker.run-command docker exec -i "${container}" "$@"
  fi
}

# @description Follow the log of a container.
#
# @arg $1 string Container name or ID.
# @stdout The container log, followed until interrupted.
# @exitcode 0 docker logs ended successfully.
# @exitcode 64 The argument count is not one.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of docker logs.
# @example
#   docker.container.logs web
docker.container.logs() {
  [[ "$#" -eq 1 && -n "$1" ]] || { _arg.invalid; return 64; }
  _docker.run-command docker logs --follow "$1"
}

# @description Stop a container.
#
# @arg $1 string Container name or ID.
# @exitcode 0 The container stopped.
# @exitcode 64 The argument count is not one.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of docker stop.
# @example
#   docker.container.stop web
docker.container.stop() { [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }; _docker.run-command docker stop "$1"; }

# @description Start a container.
#
# @arg $1 string Container name or ID.
# @exitcode 0 The container started.
# @exitcode 64 The argument count is not one.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of docker start.
# @example
#   docker.container.start web
docker.container.start() { [[ "$#" -eq 1 ]] || { _arg.invalid; return 64; }; _docker.run-command docker start "$1"; }

# @description Stop every running container; having none is a success.
#
# @noargs
# @exitcode 0 No container is running.
# @exitcode 64 An argument was given.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of the docker command that failed.
# @example
#   docker.container.stop-all
docker.container.stop-all() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  shell.command.require docker || return "$?"
  local identifier='' identifiers=''
  identifiers="$(docker ps -q)" || return "$?"
  while IFS= read -r identifier; do
    [[ -n "${identifier}" ]] || continue
    docker stop "${identifier}" >/dev/null || return "$?"
  done <<<"${identifiers}"
}

# @description Remove every container, running or not.
#
# @noargs
# @exitcode 0 No container remains.
# @exitcode 64 An argument was given.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of the docker command that failed.
# @example
#   docker.container.remove-all
docker.container.remove-all() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  shell.command.require docker || return "$?"
  local identifier='' identifiers=''
  identifiers="$(docker ps -aq)" || return "$?"
  while IFS= read -r identifier; do
    [[ -n "${identifier}" ]] || continue
    docker rm --force "${identifier}" >/dev/null || return "$?"
  done <<<"${identifiers}"
}

# @description Remove every Docker volume.
#
# @noargs
# @exitcode 0 No volume remains.
# @exitcode 64 An argument was given.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of the docker command that failed.
# @example
#   docker.volume.remove-all
docker.volume.remove-all() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  shell.command.require docker || return "$?"
  local volume='' volumes=''
  volumes="$(docker volume ls -q)" || return "$?"
  while IFS= read -r volume; do
    [[ -n "${volume}" ]] || continue
    docker volume rm --force "${volume}" >/dev/null || return "$?"
  done <<<"${volumes}"
}

# @description Remove every container and then every volume, stopping at the first failure.
#
# @noargs
# @exitcode 0 No container or volume remains.
# @exitcode 64 An argument was given.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of the docker command that failed.
# @example
#   docker.remove-all
docker.remove-all() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  docker.container.remove-all || return "$?"
  docker.volume.remove-all
}

# @description Log in to an Artifactory Docker registry using a token on standard input.
#
# The token is passed to docker on standard input, never as an argument.
#
# @arg $1 string Registry host.
# @arg $2 string User name.
# @arg $3 string Access token.
# @exitcode 0 The login succeeded.
# @exitcode 64 The argument count is not three or an argument is empty.
# @exitcode 69 docker is unavailable.
# @exitcode other The status of docker login.
# @example
#   docker.login-artifactory example.jfrog.io builder "$(pass show jfrog/token)"
docker.login-artifactory() {
  [[ "$#" -eq 3 && -n "$1" && -n "$2" && -n "$3" ]] || { _arg.invalid; return 64; }
  command -v docker >/dev/null 2>&1 || return 69
  printf '%s\n' "$3" | docker login "$1" --username "$2" --password-stdin
}

# @description Write Docker Engine or Docker CLI versions available to the current platform.
#
# @noargs
# @stdout Docker Engine versions on Linux, or Docker CLI versions from Homebrew on macOS, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported, or Docker publishes nothing for this release.
# @exitcode 74 The repository index could not be downloaded.
# @example
#   docker.versions | tail -n 1
docker.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local platform='' architecture='' codename='' index_entries=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      _package.versions docker
      ;;
    ubuntu)
      architecture="$(_package.deb-architecture)" || return "$?"
      codename="$(_docker.ubuntu-codename)" || return "$?"
      index_entries="$(_package.deb-index-entries \
        "https://download.docker.com/linux/ubuntu/dists/${codename}/stable/binary-${architecture}/Packages" \
        docker-ce)" || return "$?"
      printf '%s\n' "${index_entries}" | cut -f 1 | _package.sort-versions
      ;;
    fedora)
      architecture="$(_package.rpm-architecture)" || return "$?"
      local release=''
      release="$(_platform.os-release-value VERSION_ID)" || return "$?"
      _package.rpm-repository-versions \
        "https://download.docker.com/linux/fedora/${release}/${architecture}/stable" docker-ce
      ;;
  esac
}

# @description Write the Ubuntu codename used by the Docker repository.
# @internal
_docker.ubuntu-codename() {
  [[ "$#" -eq 0 ]] || return 64
  _platform.os-release-value UBUNTU_CODENAME 2>/dev/null ||
    _platform.os-release-value VERSION_CODENAME
}

# @description Install the Docker CLI, and Docker Engine on Linux.
#
# On macOS, Colima or Rancher Desktop must already be installed and running.
# On Ubuntu and Fedora, the official Docker repository is registered and the
# docker service is enabled and started. Conflicting packages such as
# docker.io are removed only after the repository is ready, and are installed
# again when Docker cannot be installed.
#
# @arg $1 string Optional version from docker.versions. Defaults to the newest stable version.
# @stderr A message on macOS when no container runtime is running.
# @exitcode 0 Docker is installed, and on Linux the service is enabled and running.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform or version is unsupported, or on macOS neither Colima nor Rancher Desktop is running.
# @exitcode 74 The repository or its key could not be downloaded.
# @exitcode other The status of the package manager or systemctl.
# @example
#   docker.install
#   docker run --rm hello-world
docker.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local version="${1:-}" platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin) _docker.install-darwin "${version}" ;;
    ubuntu) _docker.install-ubuntu "${version}" ;;
    fedora) _docker.install-fedora "${version}" ;;
  esac
}

# @description Test whether Colima or Rancher Desktop is running on macOS.
# @internal
_docker.container-runtime-is-running() {
  [[ "$#" -eq 0 ]] || return 64
  if command -v colima >/dev/null 2>&1 && colima status >/dev/null 2>&1; then
    return 0
  fi
  command -v pgrep >/dev/null 2>&1 && pgrep -f 'Rancher Desktop' >/dev/null 2>&1
}

# @description Install the Docker CLI plugins with Homebrew on macOS.
# @internal
_docker.install-darwin() {
  [[ "$#" -eq 1 ]] || return 64
  if ! _docker.container-runtime-is-running; then
    _console.write-error 'Install and start Colima or Rancher Desktop before installing Docker.'
    return 69
  fi
  docker.cli.install "$1" || return "$?"
  docker.cli.credential-helper.install || return "$?"
  docker.cli.plugins.install || return "$?"
  docker.cli.plugins.register
}

# @description Link the Homebrew Compose and Buildx plugins in the Docker CLI directory.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   docker.cli.plugins.register
docker.cli.plugins.register() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require brew || return "$?"
  local plugin='' prefix=''
  prefix="$(brew --prefix)" || return 74
  for plugin in docker-buildx docker-compose; do
    [[ -x "${prefix}/opt/${plugin}/bin/${plugin}" ]] || return 69
  done
  dir.ensure-exists "${HOME}/.docker/cli-plugins" || return 74
  for plugin in docker-buildx docker-compose; do
    ln -sfn "${prefix}/opt/${plugin}/bin/${plugin}" "${HOME}/.docker/cli-plugins/${plugin}" || return 74
  done
}

# @description Install Docker Engine from the official repository on Ubuntu.
# @internal
_docker.install-ubuntu() {
  [[ "$#" -eq 1 ]] || return 64
  local version="$1" codename='' architecture='' package=''
  codename="$(_docker.ubuntu-codename)" || return "$?"
  architecture="$(_package.deb-architecture)" || return "$?"
  shell.command.require curl || return "$?"
  if ! curl -fsSI "https://download.docker.com/linux/ubuntu/dists/${codename}/Release" >/dev/null 2>&1; then
    _console.write-error "The Docker repository does not provide Ubuntu ${codename}."
    return 69
  fi
  _package.refresh || return "$?"
  _package.install ca-certificates curl || return "$?"
  _package.apt-register-repository docker https://download.docker.com/linux/ubuntu/gpg \
    https://download.docker.com/linux/ubuntu "${codename}" stable "${architecture}" || return "$?"
  if [[ -n "${version}" ]] && ! apt-cache show "docker-ce=${version}" >/dev/null 2>&1; then
    _console.write-error "The Docker repository does not provide docker-ce ${version}."
    return 69
  fi
  # Conflicting runtimes are removed only once the replacement is available,
  # and they are installed again when the replacement fails.
  local status=0 removed=()
  for package in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
    dpkg-query -W -f='${Status}' "${package}" 2>/dev/null | grep -q 'install ok installed' || continue
    if shell.command.run-as-root env DEBIAN_FRONTEND=noninteractive apt-get remove -y "${package}" >/dev/null 2>&1; then
      removed+=("${package}")
    fi
  done
  _package.install "docker-ce${version:+=${version}}" "docker-ce-cli${version:+=${version}}" \
    containerd.io docker-buildx-plugin docker-compose-plugin || status="$?"
  if [[ "${status}" -ne 0 ]]; then
    [[ "${#removed[@]}" -eq 0 ]] || _package.install "${removed[@]}" || true
    return "${status}"
  fi
  _package.enable-service docker || return "$?"
  _package.add-current-user-to-group docker
}

# @description Install Docker Engine from the official repository on Fedora.
# @internal
_docker.install-fedora() {
  [[ "$#" -eq 1 ]] || return 64
  local version="$1" cli_version="${1#*:}" repository='' buildx_package='docker-buildx-plugin' package=''
  repository="$(_package.fetch https://download.docker.com/linux/fedora/docker-ce.repo)" || return "$?"
  _package.dnf-register-repository docker-ce "${repository}"$'\n' || return "$?"
  if ! dnf list --available docker-buildx-plugin >/dev/null 2>&1; then
    buildx_package=''
  fi
  # dnf remove also matches what docker-ce provides, so only packages installed
  # under these exact names are removed; otherwise a second run removes Docker.
  # They are removed only after the repository is ready, and installed again
  # when the replacement fails.
  local status=0 removed=()
  for package in docker docker-client docker-client-latest docker-common docker-latest \
    docker-latest-logrotate docker-logrotate docker-selinux docker-engine-selinux docker-engine; do
    rpm -q "${package}" >/dev/null 2>&1 || continue
    if shell.command.run-as-root dnf remove -y "${package}" >/dev/null 2>&1; then
      removed+=("${package}")
    fi
  done
  _package.install "docker-ce${version:+=${version}}" "docker-ce-cli${cli_version:+=${cli_version}}" \
    containerd.io ${buildx_package:+"${buildx_package}"} docker-compose-plugin || status="$?"
  if [[ "${status}" -ne 0 ]]; then
    [[ "${#removed[@]}" -eq 0 ]] || _package.install "${removed[@]}" || true
    return "${status}"
  fi
  if [[ -z "${version}" ]]; then
    shell.command.run-as-root dnf upgrade -y docker-ce docker-ce-cli containerd.io \
      ${buildx_package:+"${buildx_package}"} docker-compose-plugin || return "$?"
  fi
  if [[ -z "${buildx_package}" ]]; then
    _docker.install-buildx-plugin || return "$?"
  fi
  _package.enable-service docker || return "$?"
  _package.add-current-user-to-group docker
}

# @description Install the official Buildx CLI plugin when the Docker RPM repository does not package it.
# @internal
_docker.install-buildx-plugin() {
  [[ "$#" -eq 0 ]] || return 64
  local architecture='' directory='' status=0
  architecture="$(_package.rpm-architecture)" || return "$?"
  case "${architecture}" in
    x86_64) architecture='amd64' ;;
    aarch64) architecture='arm64' ;;
    *) return 69 ;;
  esac
  directory="$(_package.temporary-directory)" || return "$?"
  _package.download \
    "https://github.com/docker/buildx/releases/download/v0.10.5/buildx-v0.10.5.linux-${architecture}" \
    "${directory}/docker-buildx" || status="$?"
  if [[ "${status}" -eq 0 ]]; then
    shell.command.run-as-root install -d -m 0755 /usr/local/lib/docker/cli-plugins || status=74
  fi
  if [[ "${status}" -eq 0 ]]; then
    shell.command.run-as-root install -m 0755 "${directory}/docker-buildx" \
      /usr/local/lib/docker/cli-plugins/docker-buildx || status=74
  fi
  rm -rf -- "${directory}"
  return "${status}"
}

# @description Write Colima versions available from Homebrew.
#
# @noargs
# @stdout Colima versions from Homebrew, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The system is not macOS.
# @exitcode other The status of brew.
# @example
#   docker.colima.versions
docker.colima.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _package.versions colima
}

# @description Install Colima with Homebrew on macOS and start it.
#
# Colima's Docker runtime needs the docker command before it starts, so the
# Docker CLI formula is installed with it. Without Hypervisor.framework, as in
# a virtual machine without nested virtualization, the VM cannot boot, so the
# function returns 69 instead of starting it.
#
# @arg $1 string Optional Colima version; only the current Homebrew version is accepted.
# @stderr A message when Hypervisor.framework is unavailable.
# @exitcode 0 Colima is installed and running.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The system is not macOS, the version is not the current one, or Hypervisor.framework is unavailable.
# @exitcode other The status of brew or colima start.
# @example
#   docker.colima.install
#   docker.install
docker.colima.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  docker.colima.install-package "${1:-}" || return "$?"
  docker.cli.install || return "$?"
  docker.colima.start
}

# @description Start Colima on a Mac that supports virtualization.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   docker.colima.start
docker.colima.start() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  shell.command.require colima || return "$?"
  if colima status >/dev/null 2>&1; then
    return 0
  fi
  if ! _mac.hypervisor.is-available; then
    _console.write-error 'Colima needs Hypervisor.framework, which this Mac does not provide.'
    return 69
  fi
  colima start
}

# @description Write Rancher Desktop versions available to the current platform.
#
# @noargs
# @stdout Rancher Desktop versions, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported.
# @exitcode 74 The repository index could not be downloaded.
# @example
#   docker.rancher-desktop.versions
docker.rancher-desktop.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local platform='' index_entries=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      _package.cask-versions rancher
      ;;
    ubuntu)
      index_entries="$(_package.deb-index-entries \
        https://download.opensuse.org/repositories/isv:/Rancher:/stable/deb/Packages rancher-desktop)" || return "$?"
      printf '%s\n' "${index_entries}" | cut -f 1 | _package.sort-versions
      ;;
    fedora)
      # The rpm repository is built for openSUSE; the fedora one is built for Fedora.
      _package.rpm-repository-versions \
        https://download.opensuse.org/repositories/isv:/Rancher:/stable/fedora/ rancher-desktop
      ;;
  esac
}

# @description Install Rancher Desktop and start it.
#
# Rosetta and Colima are installed separately with mac.rosetta.install and docker.colima.install.
# Ubuntu 22.04 or later and Fedora 35 or later install from Rancher's
# repository; Fedora uses the packages that Rancher builds for Fedora.
#
# @arg $1 string Optional version from docker.rancher-desktop.versions; on macOS only the current version.
# @stderr On Linux, a reminder to log in again when the user was added to the kvm group.
# @exitcode 0 Rancher Desktop is installed and was started.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, Ubuntu is older than 22.04, Fedora is older than 35, or the version is unavailable.
# @exitcode 74 The repository or its key could not be downloaded.
# @exitcode other The status of the package manager.
# @example
#   docker.rancher-desktop.install
docker.rancher-desktop.install() {
  docker.rancher-desktop.install-package "$@" || return "$?"
  local platform=''
  platform="$(_package.platform)" || return "$?"
  if [[ "${platform}" != darwin ]]; then
    docker.rancher-desktop.allow-kvm || return "$?"
  fi
  docker.rancher-desktop.start
}

# @description Install the Rancher Desktop package.
#
# @arg $1 string Optional Rancher Desktop version.
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   docker.rancher-desktop.install-package
docker.rancher-desktop.install-package() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local version="${1:-}" platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin) _package.install-cask rancher "${version}" ;;
    ubuntu | fedora) _docker.rancher-desktop.install-linux "${platform}" "${version}" ;;
  esac
}

# @description Start Rancher Desktop for the current user.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   docker.rancher-desktop.start
docker.rancher-desktop.start() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin) _docker.rancher-desktop.start-darwin ;;
    ubuntu | fedora) _docker.rancher-desktop.start-linux ;;
  esac
}

# @description Register the Rancher Desktop repository and install the package on Linux.
# @internal
_docker.rancher-desktop.install-linux() {
  [[ "$#" -eq 2 ]] || return 64
  if [[ "$1" == 'ubuntu' ]]; then
    # The packages depend on libgdk-pixbuf-2.0-0, which Ubuntu 20.04 and older name differently.
    _package.require-release ubuntu 22 'Rancher Desktop' || return "$?"
    _package.apt-register-repository isv-rancher-stable \
      https://download.opensuse.org/repositories/isv:/Rancher:/stable/deb/Release.key \
      https://download.opensuse.org/repositories/isv:/Rancher:/stable/deb/ ./ '' || return "$?"
  else
    # The bundled rdctl needs glibc 2.34, which Fedora 35 introduced.
    _package.require-release fedora 35 'Rancher Desktop' || return "$?"
    # Rancher builds the rpm repository for openSUSE, whose package names Fedora
    # lacks, so dnf fell back to version 1.2.1; the fedora repository is built for Fedora.
    _package.dnf-register-repository isv-rancher-stable \
      "[isv-rancher-stable]
name=Rancher Desktop
baseurl=https://download.opensuse.org/repositories/isv:/Rancher:/stable/fedora/
enabled=1
gpgcheck=1
gpgkey=https://download.opensuse.org/repositories/isv:/Rancher:/stable/fedora/repodata/repomd.xml.key
" || return "$?"
  fi
  local version="$2" versions=''
  if [[ "$1" == fedora && -z "${version}" ]]; then
    # dnf install keeps an installed older package, so the newest version is named explicitly.
    versions="$(docker.rancher-desktop.versions)" || return "$?"
    version="$(_package.select-listed-version "${versions}" '' 'Rancher Desktop')" || return "$?"
  fi
  _package.install-version rancher-desktop "${version}"
}

# @description Let the current Linux user access the KVM device after logging in again.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   docker.rancher-desktop.allow-kvm
docker.rancher-desktop.allow-kvm() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform ubuntu fedora || return "$?"
  if [[ ! -r /dev/kvm || ! -w /dev/kvm ]]; then
    _package.add-current-user-to-group kvm || return "$?"
    _console.write-error 'Log in again so that the kvm group membership takes effect.'
  fi
}

# @description Start Rancher Desktop in the background on macOS.
#
# The path works before LaunchServices has registered the new application.
# open waits while macOS shows a first-launch confirmation, so it runs in the
# background and the setup continues, as on Linux.
# @internal
_docker.rancher-desktop.start-darwin() {
  [[ "$#" -eq 0 ]] || return 64
  local application='/Applications/Rancher Desktop.app'
  if [[ -d "${application}" ]]; then
    (open "${application}" >/dev/null 2>&1 &)
  else
    (open -a 'Rancher Desktop' >/dev/null 2>&1 &)
  fi
}

# @description Start Rancher Desktop in the background on Linux.
# @internal
_docker.rancher-desktop.start-linux() {
  [[ "$#" -eq 0 ]] || return 64
  shell.command.require rancher-desktop || return "$?"
  (rancher-desktop >/dev/null 2>&1 &)
}

# @description Install Colima with Homebrew.
#
# @arg $1 string Optional package version.
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   docker.colima.install-package
docker.colima.install-package() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _package.install-version colima "${1:-}"
}

# @description Install the Docker CLI with Homebrew.
#
# @arg $1 string Optional package version.
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   docker.cli.install
docker.cli.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _package.install-version docker "${1:-}"
}

# @description Install the Docker credential helper with Homebrew.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   docker.cli.credential-helper.install
docker.cli.credential-helper.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _package.install docker-credential-helper
}

# @description Install the Docker Compose and Buildx CLI plugins with Homebrew.
#
# @noargs
# @exitcode 0 The operation succeeded.
# @exitcode 64 The arguments are invalid.
# @exitcode 69 The platform, dependency, or requested version is unavailable.
# @exitcode other The status of the operation.
# @example
#   docker.cli.plugins.install
docker.cli.plugins.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.require-platform darwin || return "$?"
  _package.install docker-compose docker-buildx
}
