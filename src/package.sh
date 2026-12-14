#!/usr/bin/env bash
# @file package
# @brief Package manager access shared by the installers.
# @description The module defines functions shared by installers that use apt, dnf, Homebrew, or signed macOS packages.

# shellcheck disable=SC2119,SC2120

# @description Write the platform that package operations support: darwin, ubuntu, or fedora.
# @internal
_package.platform() {
  [[ "$#" -eq 0 ]] || return 64
  local platform=''
  platform="$(_platform.identifier)" || return "$?"
  case "${platform}" in
    darwin | ubuntu | fedora)
      printf '%s\n' "${platform}"
      ;;
    *)
      _console.write-error "Unsupported platform: ${platform}"
      return 69
      ;;
  esac
}

# @description Require the current platform to be one of the given identifiers.
# @internal
_package.require-platform() {
  [[ "$#" -ge 1 ]] || return 64
  local platform='' candidate=''
  platform="$(_package.platform)" || return "$?"
  for candidate in "$@"; do
    [[ "${platform}" == "${candidate}" ]] && return 0
  done
  _console.write-error "This operation does not support ${platform}."
  return 69
}

# @description Require an Ubuntu or Fedora release of at least a major version, naming the product in the message.
# @internal
_package.require-release() {
  ( [[ "$#" -eq 3 && "$1" =~ ^(ubuntu|fedora)$ && "$2" =~ ^[0-9]+$ && -n "$3" ]] ) || return 64
  local version='' major=''
  version="$(_platform.os-release-value VERSION_ID)" || return 69
  major="${version%%.*}"
  if ( [[ ! "${major}" =~ ^[0-9]+$ ]] ) || ((10#${major} < $2)); then
    case "$1" in
      ubuntu) _console.write-error "$3 requires Ubuntu $2.04 or later." ;;
      fedora) _console.write-error "$3 requires Fedora $2 or later." ;;
    esac
    return 69
  fi
}

# @description Test whether a version is a stable release rather than a preview.
# @internal
_package.is-stable-version() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  local lower=''
  lower="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  ( [[ ! "${lower}" =~ (alpha|beta|preview|nightly|canary|snapshot|dev|[0-9.]rc|-rc|~rc) ]] )
}

# @description Read versions from standard input and write unique values in ascending version order.
# @internal
_package.sort-versions() {
  [[ "$#" -eq 0 ]] || return 64
  python.run -c '
import re
import sys
from functools import cmp_to_key

def compare_versions(left, right):
    left_epoch = re.match(r"^([0-9]+):", left)
    right_epoch = re.match(r"^([0-9]+):", right)
    left_value = int(left_epoch.group(1)) if left_epoch else 0
    right_value = int(right_epoch.group(1)) if right_epoch else 0
    if left_value != right_value:
        return (left_value > right_value) - (left_value < right_value)
    if left_epoch:
        left = left[left_epoch.end():]
    if right_epoch:
        right = right[right_epoch.end():]
    left_parts = re.split(r"([0-9]+)", left)
    right_parts = re.split(r"([0-9]+)", right)
    for index in range(max(len(left_parts), len(right_parts))):
        if index >= len(left_parts):
            return -1
        if index >= len(right_parts):
            return 1
        x, y = left_parts[index], right_parts[index]
        if x.isdigit() and y.isdigit():
            result = (int(x) > int(y)) - (int(x) < int(y))
        else:
            result = (x > y) - (x < y)
        if result:
            return result
    return 0

versions = dict.fromkeys(line.strip() for line in sys.stdin if line.strip())
for version in sorted(versions, key=cmp_to_key(compare_versions)):
    print(version)
'
}

# @description Read versions from standard input and write stable values in ascending version order.
# @internal
_package.sort-stable-versions() {
  [[ "$#" -eq 0 ]] || return 64
  local version=''
  while IFS= read -r version; do
    [[ -n "${version}" ]] || continue
    if _package.is-stable-version "${version}"; then
      printf '%s\n' "${version}"
    fi
  done | _package.sort-versions
}

# @description Read versions from standard input and write the newest stable value.
# @internal
_package.latest-stable-version() {
  [[ "$#" -eq 0 ]] || return 64
  local versions=''
  versions="$(_package.sort-stable-versions)" || return "$?"
  [[ -n "${versions}" ]] || return 1
  printf '%s\n' "${versions##*$'\n'}"
}

# @description Write the requested version when the list offers it, or the newest stable listed version.
# @internal
# @arg $1 string VERSIONS Newline-separated versions that can be installed on this system.
# @arg $2 string VERSION Requested version, or an empty value for the newest stable version.
# @arg $3 string NAME Product name used in diagnostics.
_package.select-listed-version() {
  [[ "$#" -eq 3 && -n "$3" ]] || return 64
  if [[ -z "$2" ]]; then
    if ! printf '%s\n' "$1" | _package.latest-stable-version; then
      _console.write-error "No $3 version can run on this system."
      return 69
    fi
  elif grep -Fqx -- "$2" <<<"$1"; then
    printf '%s\n' "$2"
  else
    _console.write-error "$3 $2 cannot be installed on this system."
    return 69
  fi
}

# @description Create a private temporary directory and write its path.
# @internal
_package.temporary-directory() {
  [[ "$#" -eq 0 ]] || return 64
  shell.command.require mktemp || return "$?"
  mktemp -d "${TMPDIR:-/tmp}/bashstock.XXXXXX" 2>/dev/null || return 74
}

# @description Run curl for one HTTPS request, retrying each network failure through one retry path.
#
# A transfer slower than 1 KiB/s for 60 seconds is aborted and retried, so a
# stalled connection does not hang the caller. curl retries timeouts and
# transient HTTP statuses such as 502 and 429 up to three times. Other
# transport errors are retried by this function up to three total attempts;
# HTTP errors not retried by curl (curl exit 22) and certificate trust errors
# (curl exit 60) are final. Requests to
# api.github.com carry GITHUB_TOKEN when it is set, which raises GitHub's rate
# limit for clients that share an address; the token goes to curl on standard
# input, never in its arguments.
# @internal
_package.curl() {
  [[ "$#" -ge 1 ]] || return 64
  local url="${!#}" attempt=1 status=0 body=''
  [[ "${url}" == https://* ]] || return 64
  while :; do
    status=0
    # Each attempt is captured on its own, so a retry never repeats part of a body.
    if [[ "${url}" == https://api.github.com/* && -n "${GITHUB_TOKEN:-}" ]]; then
      body="$(printf 'header = "Authorization: Bearer %s"\n' "${GITHUB_TOKEN}" |
        curl -fsSL --retry 3 --connect-timeout 30 --speed-limit 1024 --speed-time 60 --config - "$@")" ||
        status="$?"
    else
      body="$(curl -fsSL --retry 3 --connect-timeout 30 --speed-limit 1024 --speed-time 60 "$@")" ||
        status="$?"
    fi
    if [[ "${status}" -eq 0 ]]; then
      [[ -z "${body}" ]] || printf '%s\n' "${body}"
      return 0
    fi
    if [[ "${status}" -eq 60 ]]; then
      _console.write-error 'TLS certificate verification failed. Install your trusted CA with security.certificate.install-ca FILE, then retry.'
      return 74
    fi
    # curl has already exhausted its own retry budget for timeouts (28) and
    # transient HTTP errors (22); retry only failures outside those classes.
    [[ "${status}" -ne 22 && "${status}" -ne 28 && "${attempt}" -lt 3 ]] || return 74
    sleep $((attempt * 5))
    attempt=$((attempt + 1))
  done
}

# @description Write the body of one HTTPS URL to standard output.
# @internal
_package.fetch() {
  [[ "$#" -eq 1 && "$1" == https://* ]] || return 64
  shell.command.require curl || return "$?"
  _package.curl "$1" || return 74
}

# @description Download one HTTPS URL to a nonempty file.
# @internal
_package.download() {
  [[ "$#" -eq 2 && "$1" == https://* && -n "$2" ]] || return 64
  shell.command.require curl || return "$?"
  _package.curl -o "$2" "$1" || return 74
  [[ -f "$2" && -s "$2" ]] || return 74
}

# @description Install a signed macOS package from an HTTPS URL.
# @internal
# @arg $1 string HTTPS download URL.
# @arg $2 string Expected Developer ID Installer certificate name.
_package.install-macos-pkg() {
  [[ "$#" -eq 2 && "$1" == https://* && -n "$2" ]] || return 64
  _package.require-platform darwin || return "$?"
  local url="$1" expected_signer="$2" required='' temporary='' pkg='' signature='' signer=''
  local developer_status='Status: signed by a developer certificate issued by Apple for distribution'
  for required in curl pkgutil sed; do
    shell.command.require "${required}" || return "$?"
  done
  (
    temporary="$(_package.temporary-directory)" || return "$?"
    pkg="${temporary}/installer.pkg"
    trap 'rm -f -- "${pkg}"; rmdir -- "${temporary}"' EXIT
    _package.curl --proto '=https' --proto-redir '=https' --output "${pkg}" "${url}" || return "$?"
    [[ -s "${pkg}" ]] || return 74
    if ! signature="$(LC_ALL=C pkgutil --check-signature "${pkg}")" ||
      ! signer="$(sed -n 's/^[[:blank:]]*1\.[[:blank:]]*//p' <<<"${signature}")" ||
      [[ "${signature}" != *"${developer_status}"$'\n'* || "${signer}" != "${expected_signer}" ]]; then
      _console.write-error "The package does not have a trusted signature from ${expected_signer}."
      return 65
    fi
    shell.command.run-as-root /usr/sbin/installer -pkg "${pkg}" -target /
  )
}

# @description Write the Debian architecture name of the current system.
# @internal
_package.deb-architecture() {
  [[ "$#" -eq 0 ]] || return 64
  shell.command.require dpkg || return "$?"
  dpkg --print-architecture || return 74
}

# @description Write the RPM base architecture of the current system.
# @internal
_package.rpm-architecture() {
  [[ "$#" -eq 0 ]] || return 64
  shell.command.require uname || return "$?"
  uname -m || return 74
}

# @description Write available versions of a Homebrew formula and its versioned formulae.
# @internal
_package.brew-formula-versions() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  shell.command.require brew || return "$?"
  local json=''
  json="$(brew info --json=v2 --formula "$1")" || return 1
  printf '%s' "${json}" | _python.run-json 74 '
import re
for formula in data["formulae"]:
    stable = (formula.get("versions") or {}).get("stable")
    if stable:
        print(stable)
    for name in formula.get("versioned_formulae") or []:
        match = re.search(r"@(.+)$", name)
        if match:
            print(match.group(1))
'
}

# @description Write the stable version of a Homebrew formula.
# @internal
_package.brew-formula-stable-version() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  shell.command.require brew || return "$?"
  local json=''
  json="$(brew info --json=v2 --formula "$1")" || return 1
  printf '%s' "${json}" | _python.run-json 74 '
import sys
formulae = data["formulae"]
if not formulae:
    sys.exit(1)
stable = formulae[0]["versions"]["stable"]
if not isinstance(stable, str):
    raise TypeError("stable")
print(stable)
'
}

# @description Write the version of a Homebrew cask.
# @internal
_package.brew-cask-version() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  shell.command.require brew || return "$?"
  local json=''
  json="$(brew info --json=v2 --cask "$1")" || return 1
  printf '%s' "${json}" | _python.run-json 74 '
import sys
casks = data["casks"]
if not casks:
    sys.exit(1)
version = casks[0]["version"]
if not isinstance(version, str):
    raise TypeError("version")
print(version.split(",", 1)[0])
'
}

# @description Write available versions of one system package in ascending version order.
#
# macOS uses a Homebrew formula, Ubuntu uses APT, and Fedora uses DNF.
# @internal
_package.versions() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin)
      local versions=''
      versions="$(_package.brew-formula-versions "$1")" || return "$?"
      printf '%s\n' "${versions}" | _package.sort-versions
      ;;
    ubuntu)
      shell.command.require apt-cache || return "$?"
      local versions=''
      versions="$(apt-cache madison "$1" 2>/dev/null |
        awk -F'|' '$3 ~ /Packages/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2}')" || return 74
      printf '%s\n' "${versions}" | _package.sort-versions
      ;;
    fedora)
      shell.command.require dnf || return "$?"
      local versions=''
      versions="$(dnf repoquery --quiet --queryformat $'%{evr}\n' "$1" 2>/dev/null)" || return 74
      printf '%s\n' "${versions}" | _package.sort-versions
      ;;
  esac
}

# @description Write the newest stable version of one system package.
# @internal
_package.latest-version() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  local versions=''
  versions="$(_package.versions "$1")" || return "$?"
  printf '%s\n' "${versions}" | _package.latest-stable-version
}

# @description Refresh package indexes after changing package sources.
# @internal
_package.refresh() {
  [[ "$#" -eq 0 ]] || return 64
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    darwin) shell.command.require brew || return "$?"; brew update ;;
    ubuntu) shell.command.run-as-root apt-get update ;;
    fedora) shell.command.run-as-root dnf makecache ;;
  esac
}

# @description Install system packages, each written as NAME or NAME=VERSION.
#
# A Homebrew version that differs from the stable formula version selects
# the versioned formula NAME@VERSION.
# APT permits downgrades only when a version is explicitly requested.
# When apt-get install fails, the APT package lists are refreshed and the
# installation runs once more, because lists older than the mirror name
# package versions the mirror no longer serves.
# @internal
_package.install() {
  [[ "$#" -ge 1 ]] || return 64
  local platform='' specification='' name='' version='' stable=''
  local packages=()
  local install_options=()
  platform="$(_package.platform)" || return "$?"
  for specification in "$@"; do
    name="${specification%%=*}"
    version=''
    [[ "${specification}" == *=* ]] && version="${specification#*=}"
    ( [[ "${name}" =~ ^[A-Za-z0-9][A-Za-z0-9._+/@-]*$ ]] ) || return 64
    ( [[ -z "${version}" || "${version}" =~ ^[A-Za-z0-9][A-Za-z0-9.:~+_-]*$ ]] ) || return 64
    case "${platform}" in
      darwin)
        if [[ -n "${version}" ]]; then
          stable="$(_package.brew-formula-stable-version "${name}")" || return "$?"
          [[ "${version}" == "${stable}" ]] || name="${name}@${version}"
        fi
        packages+=("${name}")
        ;;
      ubuntu)
        packages+=("${name}${version:+=${version}}")
        [[ -z "${version}" ]] || install_options=(--allow-downgrades)
        ;;
      fedora) packages+=("${name}${version:+-${version}}") ;;
    esac
  done
  case "${platform}" in
    darwin)
      shell.command.require brew || return "$?"
      brew install "${packages[@]}"
      ;;
    ubuntu)
      shell.command.require apt-get || return "$?"
      shell.command.run-as-root env DEBIAN_FRONTEND=noninteractive apt-get install -y ${install_options[@]+"${install_options[@]}"} "${packages[@]}" && return 0
      _console.write-error 'Refreshing the APT package lists and installing again.'
      _package.refresh || return "$?"
      shell.command.run-as-root env DEBIAN_FRONTEND=noninteractive apt-get install -y ${install_options[@]+"${install_options[@]}"} "${packages[@]}"
      ;;
    fedora)
      shell.command.require dnf || return "$?"
      shell.command.run-as-root dnf install -y "${packages[@]}"
      ;;
  esac
}

# @description Install one system package whose optional version is selected by the caller.
# @internal
_package.install-version() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || return 64
  if [[ -n "${2:-}" ]]; then
    _package.install "$1=$2"
  else
    _package.install "$1"
  fi
}

# @description Install a Homebrew cask, accepting only its current version when one is given.
# @internal
_package.install-cask() {
  ( [[ "$#" -ge 1 && "$#" -le 2 && "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._/@-]*$ ]] ) || return 64
  _package.require-platform darwin || return "$?"
  shell.command.require brew || return "$?"
  if [[ -n "${2:-}" ]]; then
    local current=''
    current="$(_package.brew-cask-version "$1")" || return "$?"
    if [[ "$2" != "${current}" ]]; then
      _console.write-error "Homebrew provides only version ${current} of $1."
      return 69
    fi
  fi
  brew install --cask "$1"
}

# @description Write versions of a Homebrew cask.
# @internal
_package.cask-versions() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  _package.require-platform darwin || return "$?"
  _package.brew-cask-version "$1"
}

# @description Write stable release versions of a GitHub repository without a leading v.
# @internal
_package.github-release-versions() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] ) || return 64
  local json='' versions=''
  json="$(_package.fetch "https://api.github.com/repos/$1/releases?per_page=100")" || return "$?"
  versions="$(printf '%s' "${json}" | _python.run-json 74 '
import re
if not isinstance(data, list):
    raise TypeError("releases")
for release in data:
    if release.get("draft") or release.get("prerelease"):
        continue
    tag = re.sub(r"^v(?=[0-9])", "", release.get("tag_name") or "")
    # Repositories also tag other components, such as config-v0.10.0 in supabase/cli.
    if re.fullmatch(r"[0-9]+(?:\.[0-9]+)*", tag):
        print(tag)
')" || return "$?"
  printf '%s\n' "${versions}" | _package.sort-stable-versions
}

# @description Write the download URL of a GitHub release asset whose name matches a Python regular expression.
# @internal
_package.github-release-asset-url() {
  ( [[ "$#" -eq 3 && "$1" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ && -n "$2" && -n "$3" ]] ) || return 64
  local json=''
  json="$(_package.fetch "https://api.github.com/repos/$1/releases?per_page=100")" || return "$?"
  printf '%s' "${json}" | _python.run-json 74 '
import re
import sys
version, expression = sys.argv[1:]
try:
    pattern = re.compile(expression)
except re.error:
    sys.exit(64)
if not isinstance(data, list):
    raise TypeError("releases")
for release in data:
    if release.get("tag_name") not in (version, "v" + version):
        continue
    for asset in release.get("assets") or []:
        if pattern.search(asset.get("name") or ""):
            print(asset["browser_download_url"])
            sys.exit(0)
sys.exit(1)
' "$2" "$3"
}

# @description Download an APT Packages index to a file, decompressing a .gz index.
# @internal
_package.deb-index-download() {
  [[ "$#" -eq 2 && "$1" == https://* && -n "$2" ]] || return 64
  if [[ "$1" != *.gz ]]; then
    _package.download "$1" "$2"
    return
  fi
  _package.download "$1" "$2.gz" || return "$?"
  shell.command.require gzip || return "$?"
  gzip -dc -- "$2.gz" >"$2" || return 74
}

# @description Write VERSION and FILENAME pairs of one package from an APT Packages index URL.
# @internal
_package.deb-index-entries() {
  [[ "$#" -eq 2 && "$1" == https://* && -n "$2" ]] || return 64
  local directory='' status=0
  directory="$(_package.temporary-directory)" || return "$?"
  _package.deb-index-download "$1" "${directory}/Packages" || status="$?"
  if [[ "${status}" -eq 0 ]]; then
    python.run -c '
import sys
name = sys.argv[1]
for stanza in sys.stdin.read().split("\n\n"):
    fields = {}
    for line in stanza.splitlines():
        if line and not line[0].isspace() and ":" in line:
            key, value = line.split(":", 1)
            fields[key.lower()] = value.strip()
    if fields.get("package") == name and "version" in fields and "filename" in fields:
        print(fields["version"] + "\t" + fields["filename"])
' "$2" <"${directory}/Packages" || status=74
  fi
  rm -rf -- "${directory}"
  return "${status}"
}

# @description Write versions of one package from an APT Packages index that the installed C library can run.
#
# A version is kept when every libc6 version its Depends and Pre-Depends
# require is satisfied by the installed libc6, so an old release is offered
# the newest build it can start instead of one that fails to install.
# @internal
_package.deb-runnable-versions() {
  [[ "$#" -eq 2 && "$1" == https://* && -n "$2" ]] || return 64
  shell.command.require dpkg || return "$?"
  local directory='' status=0 requirement_lines='' libc='' version='' required='' supported=''
  libc="$(dpkg-query -W -f='${Version}' libc6 2>/dev/null)" || return 69
  directory="$(_package.temporary-directory)" || return "$?"
  _package.deb-index-download "$1" "${directory}/Packages" || status="$?"
  if [[ "${status}" -eq 0 ]]; then
    requirement_lines="$(python.run -c '
import re
import sys
name = sys.argv[1]
for stanza in sys.stdin.read().split("\n\n"):
    fields = {}
    for line in stanza.splitlines():
        if line and not line[0].isspace() and ":" in line:
            key, value = line.split(":", 1)
            fields[key.lower()] = value.strip()
    if fields.get("package") != name or "version" not in fields:
        continue
    depends = ", ".join(fields.get(key, "") for key in ("pre-depends", "depends"))
    required = re.findall(r"(?:^|[,|]\s*)libc6\s*\(\s*>[>=]\s*([^\s)]+)\s*\)", depends)
    print("\t".join([fields["version"]] + required))
' "$2" <"${directory}/Packages")" || status=74
  fi
  rm -rf -- "${directory}"
  [[ "${status}" -eq 0 ]] || return "${status}"

  # dpkg compares each distinct requirement once; the answers are kept in a newline-separated list.
  local accepted=$'\n' rejected=$'\n' fields=()
  while IFS= read -r version; do
    [[ -n "${version}" ]] || continue
    IFS=$'\t' read -r -a fields <<<"${version}"
    supported=1
    for required in "${fields[@]:1}"; do
      [[ "${accepted}" != *$'\n'"${required}"$'\n'* ]] || continue
      if [[ "${rejected}" == *$'\n'"${required}"$'\n'* ]]; then supported=0; break; fi
      if dpkg --compare-versions "${libc}" ge "${required}"; then
        accepted+="${required}"$'\n'
      else
        rejected+="${required}"$'\n'
        supported=0
        break
      fi
    done
    [[ "${supported}" -eq 0 ]] || printf '%s\n' "${fields[0]}"
  done <<<"${requirement_lines}" | _package.sort-versions
}

# @description Write versions of one package from an RPM repository without registering it.
#
# Only builds for the running CPU are listed, because a repository such as
# VS Code's gives each architecture its own release number.
# @internal
_package.rpm-repository-versions() {
  [[ "$#" -eq 2 && "$1" == https://* && -n "$2" ]] || return 64
  shell.command.require dnf || return "$?"
  local architecture='' versions=''
  architecture="$(_package.rpm-architecture)" || return "$?"
  versions="$(dnf repoquery --quiet --disablerepo='*' --repofrompath="bashstock-query,$1" \
    --enablerepo=bashstock-query --arch="${architecture},noarch" --queryformat $'%{evr}\n' "$2" 2>/dev/null)" || return 74
  printf '%s\n' "${versions}" | _package.sort-versions
}

# @description Download an armored signing key and require its primary key to have the published fingerprint.
#
# The key is inspected in a separate GPG home, so the user's keyring does not change.
# @internal
_package.download-signing-key() {
  ( [[ "$#" -eq 3 && "$1" == https://* && "$2" =~ ^[0-9A-F]{40}$ && -n "$3" ]] ) || return 64
  local url="$1" fingerprint="$2" output="$3" directory='' fingerprints='' status=0
  shell.command.require gpg || return "$?"
  _package.download "${url}" "${output}" || return "$?"
  directory="$(_package.temporary-directory)" || return "$?"
  mkdir -m 0700 -- "${directory}/gnupg" || status=74
  if [[ "${status}" -eq 0 ]]; then
    # GnuPG 2.2.4 on Ubuntu 18.04 predates --show-keys, so list the keys with show-only.
    fingerprints="$(GNUPGHOME="${directory}/gnupg" gpg --batch --with-colons --import-options show-only \
      --import "${output}" 2>/dev/null |
      awk -F: '$1 == "pub" { primary = 1; next } primary && $1 == "fpr" { print $10; primary = 0 }')" || status=74
  fi
  rm -rf -- "${directory}"
  [[ "${status}" -eq 0 ]] || return "${status}"
  if [[ "${fingerprints}" != "${fingerprint}" ]]; then
    _console.write-error "The signing key from ${url} is not the published key ${fingerprint}."
    return 65
  fi
}

# @description Register an APT repository with a dedicated key and a deb822 source file.
# @internal
# @arg $1 string NAME File name stem for the key and source files.
# @arg $2 string KEY_URL HTTPS URL of the armored signing key.
# @arg $3 string URI Repository URI.
# @arg $4 string SUITE Suite name, or ./ for a flat repository.
# @arg $5 string COMPONENTS Space-separated components, or an empty value for a flat repository.
# @arg $6 string ARCHITECTURE Optional architecture restriction.
_package.apt-register-repository() {
  ( [[ "$#" -ge 5 && "$#" -le 6 && "$1" =~ ^[a-z0-9][a-z0-9.-]*$ && "$2" == https://* && "$3" == https://* && -n "$4" ]] ) || return 64
  _package.require-platform ubuntu || return "$?"
  local name="$1" key_url="$2" uri="$3" suite="$4" components="$5" architecture="${6:-}"
  local directory='' content='' status=0
  directory="$(_package.temporary-directory)" || return "$?"
  _package.download "${key_url}" "${directory}/${name}.asc" || status="$?"
  if [[ "${status}" -eq 0 ]]; then
    shell.command.run-as-root install -d -m 0755 /etc/apt/keyrings || status=74
  fi
  if [[ "${status}" -eq 0 ]]; then
    shell.command.run-as-root install -m 0644 "${directory}/${name}.asc" "/etc/apt/keyrings/${name}.asc" || status=74
  fi
  rm -rf -- "${directory}"
  [[ "${status}" -eq 0 ]] || return "${status}"

  content="Types: deb"$'\n'"URIs: ${uri}"$'\n'"Suites: ${suite}"$'\n'
  [[ -z "${components}" ]] || content+="Components: ${components}"$'\n'
  [[ -z "${architecture}" ]] || content+="Architectures: ${architecture}"$'\n'
  content+="Signed-By: /etc/apt/keyrings/${name}.asc"$'\n'
  file.write-text "/etc/apt/sources.list.d/${name}.sources" "${content}" || return "$?"
  _package.refresh
}

# @description Register a DNF repository by writing one repository file.
# @internal
_package.dnf-register-repository() {
  ( [[ "$#" -eq 2 && "$1" =~ ^[a-z0-9][a-z0-9.-]*$ && -n "$2" ]] ) || return 64
  _package.require-platform fedora || return "$?"
  file.write-text "/etc/yum.repos.d/$1.repo" "$2" || return "$?"
  _package.refresh
}

# @description Enable and start one systemd service.
# @internal
_package.enable-service() {
  ( [[ "$#" -eq 1 && "$1" =~ ^[A-Za-z0-9@._-]+$ ]] ) || return 64
  shell.command.require systemctl || return "$?"
  shell.command.run-as-root systemctl enable --now "$1"
}

# @description Sort tab-separated lines by the version in their first field and drop that field.
# @internal
_package.sort-by-first-field() {
  [[ "$#" -eq 0 ]] || return 64
  python.run -c '
import re
import sys
from functools import cmp_to_key

def compare_versions(left, right):
    left_parts = re.split(r"([0-9]+)", left)
    right_parts = re.split(r"([0-9]+)", right)
    for index in range(max(len(left_parts), len(right_parts))):
        if index >= len(left_parts):
            return -1
        if index >= len(right_parts):
            return 1
        x, y = left_parts[index], right_parts[index]
        if x.isdigit() and y.isdigit():
            result = (int(x) > int(y)) - (int(x) < int(y))
        else:
            result = (x > y) - (x < y)
        if result:
            return result
    return 0

lines = [line.rstrip("\n").split("\t", 1) for line in sys.stdin if "\t" in line]
for version, value in sorted(lines, key=cmp_to_key(lambda left, right: compare_versions(left[0], right[0]))):
    print(value)
'
}
