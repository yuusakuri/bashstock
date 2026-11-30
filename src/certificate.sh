#!/usr/bin/env bash
# @file certificate
# @brief CA certificate installation into the operating system's trust store.
# @description Ubuntu uses update-ca-certificates, Fedora uses update-ca-trust, and macOS uses a keychain.

# @description Write the default trust destination of a platform.
# @internal
certificate::_default-destination() {
  [[ "$#" -eq 1 ]] || return 64
  case "$1" in
    darwin) printf '/Library/Keychains/System.keychain\n' ;;
    ubuntu) printf '/usr/share/ca-certificates/organization\n' ;;
    fedora) printf '/etc/pki/ca-trust/source/anchors\n' ;;
    *) return 64 ;;
  esac
}

# @description Require a Linux trust directory that the platform's update command reads.
#
# Ubuntu reads /usr/share/ca-certificates through /etc/ca-certificates.conf and
# every file under /usr/local/share/ca-certificates. Fedora reads the anchors
# directories of its ca-trust sources.
# @internal
certificate::_validate-directory() {
  [[ "$#" -eq 2 ]] || return 64
  local platform="$1" directory="$2"
  if [[ "/${directory}/" == */../* || "/${directory}/" == */./* ]]; then
    console::_write-error "The destination must not contain . or .. components: ${directory}"
    return 64
  fi
  case "${platform}" in
    ubuntu)
      if [[ "${directory}" == /usr/local/share/ca-certificates ]] ||
        ( [[ "${directory}" =~ ^/usr/(local/)?share/ca-certificates(/[A-Za-z0-9._-]+)+$ ]] ); then
        return 0
      fi
      console::_write-error \
        "The destination must be a directory under /usr/share/ca-certificates or /usr/local/share/ca-certificates: ${directory}"
      ;;
    fedora)
      [[ "${directory}" == /etc/pki/ca-trust/source/anchors ||
        "${directory}" == /usr/share/pki/ca-trust-source/anchors ]] && return 0
      console::_write-error \
        "The destination must be /etc/pki/ca-trust/source/anchors or /usr/share/pki/ca-trust-source/anchors: ${directory}"
      ;;
    *) ;;
  esac
  return 64
}

# @description Write the certificates of a file in PEM form, converting DER with openssl.
#
# Only the CERTIFICATE blocks of a PEM file are written, so a private key in
# the same file never reaches the trust directory, which everyone can read.
# @internal
certificate::_write-pem() {
  [[ "$#" -eq 2 ]] || return 64
  local line='' pem='false'
  while IFS= read -r line || [[ -n "${line}" ]]; do
    if [[ "${line%$'\r'}" == '-----BEGIN CERTIFICATE-----' ]]; then
      pem='true'
      break
    fi
  done <"$1"
  if [[ "${pem}" == true ]]; then
    # Complete blocks only; a CRLF file is written with LF line ends.
    if ! awk '
      { line = $0; sub(/\r$/, "", line) }
      line == "-----BEGIN CERTIFICATE-----" { inside = 1; block = "" }
      inside { block = block line "\n" }
      inside && line == "-----END CERTIFICATE-----" { printf "%s", block; inside = 0; found = 1 }
      END { exit found ? 0 : 1 }
    ' "$1" >"$2"; then
      console::_write-error "The PEM file has no complete certificate: $1"
      return 65
    fi
    return 0
  fi
  if ! command -v openssl >/dev/null 2>&1; then
    console::_write-error "The certificate is not PEM, and openssl is required to convert it: $1"
    return 65
  fi
  if ! openssl x509 -inform DER -in "$1" -outform PEM -out "$2" >/dev/null 2>&1; then
    console::_write-error "The file is not a PEM or DER certificate: $1"
    return 65
  fi
}

# @description Write the first line of a bundle member, which names the bundle and the position.
# @internal
certificate::_bundle-marker() {
  [[ "$#" -eq 2 ]] || return 64
  printf '# BashStock bundle %s, certificate %s\n' "$1" "$2"
}

# @description Write the installed certificate files of a name: NAME.crt and the members NAME-N.crt.
#
# NAME-N.crt counts only when its first line is the marker that the split
# wrote, so a certificate installed on its own from NAME-N.pem is kept.
# @internal
certificate::_installed-files() {
  [[ "$#" -eq 2 ]] || return 64
  local path='' file='' first='' index=''
  [[ ! -e "$1/$2.crt" ]] || printf '%s\n' "$2.crt"
  for path in "$1/$2"-*.crt; do
    [[ -f "${path}" ]] || continue
    file="${path##*/}"
    index="${file#"$2"-}"
    index="${index%.crt}"
    ( [[ "${index}" =~ ^[1-9][0-9]*$ ]] ) || continue
    first=''
    IFS= read -r first <"${path}" || [[ -n "${first}" ]] || continue
    [[ "${first}" == "$(certificate::_bundle-marker "$2" "${index}")" ]] || continue
    printf '%s\n' "${file}"
  done
}

# @description Split a PEM file into one file per certificate and write their names.
#
# One certificate becomes NAME.crt, and several become NAME-1.crt, NAME-2.crt,
# and so on, in the order of the file. Each of several starts with the bundle
# marker, a comment line that OpenSSL skips.
# @internal
certificate::_split-pem() {
  [[ "$#" -eq 3 ]] || return 64
  local pem="$1" directory="$2" base="$3" count='' index=1
  count="$(awk -v directory="${directory}" '
    $0 == "-----BEGIN CERTIFICATE-----" { count++; file = directory "/part-" count }
    { print > file }
    $0 == "-----END CERTIFICATE-----" { close(file) }
    END { print count + 0 }
  ' "${pem}")" || return 74
  [[ "${count}" -gt 0 ]] || return 65
  if [[ "${count}" -eq 1 ]]; then
    mv -- "${directory}/part-1" "${directory}/${base}.crt" || return 74
    printf '%s\n' "${base}.crt"
    return 0
  fi
  while [[ "${index}" -le "${count}" ]]; do
    {
      certificate::_bundle-marker "${base}" "${index}"
      cat -- "${directory}/part-${index}"
    } >"${directory}/${base}-${index}.crt" || return 74
    printf '%s\n' "${base}-${index}.crt"
    index=$((index + 1))
  done
}

# @description Install a PEM certificate into a Linux trust directory and refresh the trust store.
#
# update-ca-certificates links only files with exactly one certificate, so on
# Ubuntu each certificate of the file gets its own file. Files of the same name
# left from an earlier installation with more certificates are removed.
# @internal
certificate::_install-linux() {
  [[ "$#" -eq 4 ]] || return 64
  local platform="$1" file="$2" directory="$3" name="$4"
  local temporary='' status=0 entry='' target='' installed='' fresh=()
  local targets=() stale=()
  if [[ "${platform}" == ubuntu ]]; then
    command::require update-ca-certificates || return "$?"
  else
    command::require update-ca-trust || return "$?"
  fi
  temporary="$(package::_temporary-directory)" || return "$?"
  mkdir -p -- "${temporary}/split" || status=74
  [[ "${status}" -ne 0 ]] || certificate::_write-pem "${file}" "${temporary}/bundle.pem" || status="$?"
  if [[ "${status}" -eq 0 && "${platform}" == ubuntu ]]; then
    installed="$(certificate::_split-pem "${temporary}/bundle.pem" "${temporary}/split" "${name%.crt}")" || status="$?"
    while IFS= read -r target; do
      [[ -z "${target}" ]] || targets+=("${target}")
    done <<<"${installed}"
    installed="$(certificate::_installed-files "${directory}" "${name%.crt}")" || status="$?"
    # A replaced certificate keeps its file name, so update-ca-certificates finds
    # nothing new and keeps the hash links of the old certificate; --fresh rebuilds them.
    [[ -z "${installed}" ]] || fresh=(--fresh)
    while IFS= read -r target; do
      [[ -n "${target}" && " ${targets[*]} " != *" ${target} "* ]] && stale+=("${target}")
    done <<<"${installed}"
  elif [[ "${status}" -eq 0 ]]; then
    # update-ca-trust reads every certificate of an anchor file.
    mv -- "${temporary}/bundle.pem" "${temporary}/split/${name}" || status=74
    targets=("${name}")
  fi
  if [[ "${status}" -eq 0 && ! -d "${directory}" ]]; then
    command::run-as-root install -d -m 0755 "${directory}" || status=74
  fi
  for target in ${targets[@]+"${targets[@]}"}; do
    [[ "${status}" -eq 0 ]] || break
    command::run-as-root install -m 0644 "${temporary}/split/${target}" "${directory}/${target}" || status=74
  done
  for target in ${stale[@]+"${stale[@]}"}; do
    [[ "${status}" -eq 0 ]] || break
    command::run-as-root rm -f -- "${directory}/${target}" || status=74
  done
  rm -rf -- "${temporary}"
  [[ "${status}" -eq 0 ]] || return "${status}"

  if [[ "${platform}" == fedora ]]; then
    command::run-as-root update-ca-trust extract >&2
    return
  fi
  if [[ "${directory}" == /usr/share/ca-certificates/* ]]; then
    # One entry per certificate; a deselected entry (!path) is selected again,
    # and the entry of a removed file is deselected.
    for target in "${targets[@]}"; do
      entry="${directory#/usr/share/ca-certificates/}/${target}"
      file::replace-or-append-text-as-root /etc/ca-certificates.conf \
        "^!?${entry//./\\.}$" "${entry}" || return "$?"
    done
    for target in ${stale[@]+"${stale[@]}"}; do
      entry="${directory#/usr/share/ca-certificates/}/${target}"
      file::replace-or-append-text-as-root /etc/ca-certificates.conf \
        "^!?${entry//./\\.}$" "!${entry}" || return "$?"
    done
  fi
  command::run-as-root update-ca-certificates ${fresh[@]+"${fresh[@]}"} >&2
}

# @description Write the steps that import a certificate into Chrome and Firefox.
# @internal
certificate::_write-browser-steps() {
  [[ "$#" -eq 1 ]] || return 64
  printf '%s\n' \
    'Chrome and Firefox can keep their own certificate stores. Import the certificate in each browser:' \
    '' \
    'Google Chrome' \
    '  1. Open chrome://settings/security and select "Manage certificates".' \
    '  2. In "Local certificates", open "Installed by you" under "Custom".' \
    '  3. Under "Trusted certificates", select "Import" and choose:' \
    "     $1" \
    '' \
    'Firefox' \
    '  1. Open about:preferences#privacy and select "View Certificates..." under "Certificates".' \
    '  2. On the "Authorities" tab, select "Import..." and choose:' \
    "     $1" \
    '  3. Check "Trust this CA to identify websites." and select "OK".'
}

# @description Install a CA certificate into the operating system's trust store.
#
# Ubuntu copies the certificate as NAME.crt into the destination directory,
# selects it in /etc/ca-certificates.conf once when the directory is under
# /usr/share/ca-certificates, and runs update-ca-certificates. Fedora copies
# it into an anchors directory and runs update-ca-trust extract. Both convert
# a DER certificate to PEM with openssl. macOS adds the certificate to the
# keychain as a trusted root with security add-trusted-cert, which can ask
# for confirmation in a dialog. NAME is the file name without its extension,
# with characters other than letters, digits, dot, underscore, and hyphen
# replaced by hyphens. A file with several certificates, such as a root and an
# intermediate CA, is installed as NAME-1.crt, NAME-2.crt, and so on, on Ubuntu,
# because update-ca-certificates links only files with one certificate.
# Running it again replaces the installed copy; on Ubuntu, files left from an
# earlier installation with more certificates are removed, and
# update-ca-certificates runs with --fresh so that the hash links follow the
# new certificates.
#
# Afterwards it writes the steps that import the certificate into Chrome and
# Firefox, which can keep their own certificate stores.
#
# @arg $1 string PEM or DER certificate file.
# @arg $2 string Optional destination. Defaults to /usr/share/ca-certificates/organization on Ubuntu, /etc/pki/ca-trust/source/anchors on Fedora, and the keychain /Library/Keychains/System.keychain on macOS.
# @stdout The steps that import the certificate into Chrome and Firefox.
# @stderr A message when the destination or the certificate is invalid.
# @exitcode 0 The certificate was installed.
# @exitcode 64 The arguments are invalid or the destination is not a trust location of the platform.
# @exitcode 65 The file is not a PEM or DER certificate.
# @exitcode 66 The certificate file or the keychain is not readable.
# @exitcode 69 The platform or its trust store update command is unavailable.
# @exitcode 74 The certificate could not be copied.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of update-ca-certificates, update-ca-trust, or security.
# @example
#   certificate::install-ca ./organization-root-ca.crt
#   certificate::install-ca ./organization-root-ca.pem /usr/local/share/ca-certificates
certificate::install-ca() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || return 64
  local file="$1" destination="${2-}" platform='' name=''
  [[ "${file}" == /* ]] || file="${PWD%/}/${file}"
  if [[ ! -f "${file}" || ! -r "${file}" ]]; then
    console::_write-error "The certificate file is not readable: $1"
    return 66
  fi
  platform="$(package::_platform)" || return "$?"
  if [[ -z "${destination}" ]]; then
    destination="$(certificate::_default-destination "${platform}")" || return "$?"
  fi

  if [[ "${platform}" == darwin ]]; then
    if [[ ! -f "${destination}" || ! -r "${destination}" ]]; then
      console::_write-error "The keychain is not readable: ${destination}"
      return 66
    fi
    command::require security || return "$?"
    command::run-as-root security add-trusted-cert -d -r trustRoot -k "${destination}" "${file}" ||
      return "$?"
  else
    destination="${destination%/}"
    certificate::_validate-directory "${platform}" "${destination}" || return "$?"
    name="${file##*/}"
    [[ "${name}" != ?*.* ]] || name="${name%.*}"
    name="${name//[^A-Za-z0-9._-]/-}.crt"
    certificate::_install-linux "${platform}" "${file}" "${destination}" "${name}" || return "$?"
  fi
  certificate::_write-browser-steps "${file}"
}
