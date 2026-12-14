#!/usr/bin/env bash
# @file security
# @brief GPG keys, pass password stores, CA certificates, and sudo rules.
# @description GPG keys are managed with gpg, pass stores are initialized for a GPG key, CA certificates go into the operating system's trust store, and sudoers drop-in files are validated with visudo.

# shellcheck disable=SC2015,SC2034,SC2046,SC2119,SC2120,SC2155,SC2163,SC2317,SC2319,SC2329

# @description Decrypt a GPG file to standard output without adding a newline.
#
# @arg $1 string Encrypted file.
# @stdout The decrypted content.
# @exitcode 0 The file was decrypted.
# @exitcode 64 The argument is not one existing file.
# @exitcode 69 gpg is unavailable.
# @exitcode other The status of gpg.
# @example
#   security.gpg.decrypt secrets.env.gpg > .env
security.gpg.decrypt() { [[ "$#" -eq 1 && -f "$1" ]] || { _arg.invalid; return 64; }; _docker.run-command gpg --decrypt "$1"; }

# @description Write a public GPG key in ASCII armor.
#
# @arg $1 string Optional key fingerprint. Defaults to the first secret key.
# @stdout The ASCII-armored public key.
# @exitcode 0 The key was written.
# @exitcode 1 No fingerprint was given and no secret key exists.
# @exitcode 64 More than one argument was given.
# @exitcode 69 gpg is unavailable.
# @exitcode other The status of gpg.
# @example
#   security.gpg.public-key.armor > public.asc
security.gpg.public-key.armor() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local fingerprint="${1:-}" fingerprints=''
  shell.command.require gpg || return "$?"
  if [[ -z "${fingerprint}" ]]; then
    fingerprints="$(security.gpg.secret-key.fingerprints)" || return "$?"
    fingerprint="${fingerprints%%$'\n'*}"
  fi
  gpg --armor --export -- "${fingerprint}"
}

# @description Write the fingerprints of every primary secret GPG key, one per line.
#
# @noargs
# @stdout One fingerprint per line.
# @exitcode 0 The fingerprints were written.
# @exitcode 1 No secret key exists.
# @exitcode 64 An argument was given.
# @exitcode 69 gpg is unavailable.
# @example
#   security.gpg.secret-key.fingerprints
security.gpg.secret-key.fingerprints() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  shell.command.require gpg || return "$?"
  local listing='' fingerprints=''
  listing="$(gpg --batch --list-secret-keys --with-colons 2>/dev/null)" || return 1
  # Each sec record is followed by the fpr record of the primary key.
  fingerprints="$(printf '%s\n' "${listing}" | awk -F: '$1 == "sec" {primary = 1; next} $1 == "fpr" && primary {print $10; primary = 0}')"
  [[ -n "${fingerprints}" ]] || return 1
  printf '%s\n' "${fingerprints}"
}

# @description Write the secret GPG keys in the human-readable GPG format.
#
# @noargs
# @stdout The output of gpg --list-secret-keys.
# @exitcode 0 The keys were written.
# @exitcode 64 An argument was given.
# @exitcode 69 gpg is unavailable.
# @exitcode other The status of gpg.
# @example
#   security.gpg.secret-key.list
security.gpg.secret-key.list() { [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }; _docker.run-command gpg --list-secret-keys; }

# @description Create a GPG key and use it for pass, Git credentials, and Git commit signing.
#
# The options are passed to security.gpg.key.generate. pass is installed and its
# store initialized with the new key, Git Credential Manager stores
# credentials with GPG, Git signs commits with the key, and the public key is
# written in ASCII armor. The first failing step stops the setup.
#
# @arg $@ string Options of security.gpg.key.generate, such as --user-id and --passphrase-fd.
# @stdout The ASCII-armored public key of the new key.
# @exitcode 0 Every step finished.
# @exitcode 74 The new key could not be identified.
# @exitcode other The status of the step that failed.
# @example
#   security.gpg.setup --user-id 'Alex Example <developer@example.com>' --passphrase-fd 3 3<passphrase.txt
security.gpg.setup() {
  local before='' after='' fingerprint='' candidate=''
  before="$(security.gpg.secret-key.fingerprints 2>/dev/null)" || before=''
  security.gpg.key.generate "$@" || return "$?"
  after="$(security.gpg.secret-key.fingerprints)" || return "$?"
  while IFS= read -r candidate; do
    grep -Fqx -- "${candidate}" <<<"${before}" || fingerprint="${candidate}"
  done <<<"${after}"
  [[ -n "${fingerprint}" ]] || return 74
  security.pass.install || return "$?"
  security.pass.store.init "${fingerprint}" || return "$?"
  git.config.use-gpg-credential-store || return "$?"
  git config --global user.signingkey "${fingerprint}" || return "$?"
  git config --global commit.gpgsign true || return "$?"
  security.gpg.public-key.armor "${fingerprint}"
}

# @description List the named arguments and value candidates for security.gpg.key.generate.
# @internal
_security.gpg.key.generate-args() {
  case "${1-}" in
    --usage)
      printf '%s\n' sign cert auth sign,auth
      ;;
    --algorithm)
      printf '%s\n' ed25519 rsa3072 rsa4096
      ;;
    '')
      printf '%s\n' --usage --algorithm --expires --user-id --pinentry --passphrase-fd
      ;;
  esac
}

# @description Generate a GPG primary key and an encryption subkey in one operation.
#
# @option --usage <USAGE> Primary key usage: sign, cert, auth, or a comma-separated combination. Defaults to sign.
# @option --algorithm <ALGORITHM> ed25519, rsa3072, or rsa4096. Defaults to ed25519, which pairs an Ed25519 primary key with a Curve25519 encryption subkey.
# @option --expires <EXPIRES> GnuPG expiration such as 5y, 12m, or 0. Defaults to 5y.
# @option --user-id <USER_ID> "Name <email>". Defaults to the Git user name and email.
# @option --pinentry Ask for the passphrase through pinentry.
# @option --passphrase-fd <FD> Read the passphrase from a file descriptor.
# @exitcode 0 The key was generated.
# @exitcode 64 An option is unknown or invalid, or no user ID is available.
# @exitcode 69 gpg is unavailable.
# @exitcode 74 The parameter file could not be written.
# @exitcode other The status of gpg.
# @example
#   security.gpg.key.generate --user-id 'Alex Example <developer@example.com>' --pinentry
#   security.gpg.key.generate --algorithm rsa4096 --expires 2y --passphrase-fd 3 3<passphrase.txt
security.gpg.key.generate() {
  local usage='sign' algorithm='ed25519' expires='5y' user_id='' pinentry='false' passphrase_fd=''
  while [[ "$#" -gt 0 ]]; do
    case "$1" in
      --usage | --algorithm | --expires | --user-id | --passphrase-fd)
        arg.require-next "$#" "$1" || return "$?"
        case "$1" in
          --usage) usage="$2" ;;
          --algorithm) algorithm="$2" ;;
          --expires) expires="$2" ;;
          --user-id) user_id="$2" ;;
          --passphrase-fd) passphrase_fd="$2" ;;
        esac
        shift 2
        ;;
      --pinentry)
        pinentry='true'
        shift
        ;;
      *)
        arg.unknown "$1" || return "$?"
        ;;
    esac
  done
  ( [[ "${usage}" =~ ^(sign|cert|auth)(,(sign|cert|auth))*$ ]] ) || { _arg.invalid; return 64; }
  arg.one-of --algorithm "${algorithm}" ed25519 rsa3072 rsa4096 || return "$?"
  ( [[ "${expires}" =~ ^(0|[1-9][0-9]*[dwmy]?)$ ]] ) || { _arg.invalid; return 64; }
  ( [[ -z "${passphrase_fd}" || "${passphrase_fd}" =~ ^[0-9]+$ ]] ) || { _arg.invalid; return 64; }
  [[ "${pinentry}" == 'false' || -z "${passphrase_fd}" ]] || { _arg.invalid; return 64; }
  shell.command.require gpg || return "$?"
  if [[ -z "${user_id}" ]]; then
    local name='' email=''
    name="$(git config --get user.name 2>/dev/null)"
    email="$(git config --get user.email 2>/dev/null)"
    [[ -n "${name}" && -n "${email}" ]] || { _arg.invalid; return 64; }
    user_id="${name} <${email}>"
  fi
  # A control character such as a newline would add a directive, for example
  # %no-protection, to the GnuPG parameter file.
  [[ "${user_id}" != *[[:cntrl:]]* ]] || { _arg.invalid; return 64; }
  local user_id_pattern='^([^<>]+) <([^<>@[:space:]]+@[^<>[:space:]]+)>$'
  ( [[ "${user_id}" =~ ${user_id_pattern} ]] ) || { _arg.invalid; return 64; }
  # The name and the address hold no < or >, so the first " <" separates them.
  local real_name="${user_id%% <*}" email_address="${user_id#* <}" parameters='' directory='' status=0
  email_address="${email_address%>}"
  case "${algorithm}" in
    ed25519)
      parameters="Key-Type: eddsa"$'\n'"Key-Curve: ed25519"$'\n'
      parameters+="Subkey-Type: ecdh"$'\n'"Subkey-Curve: cv25519"$'\n'
      ;;
    rsa*)
      parameters="Key-Type: RSA"$'\n'"Key-Length: ${algorithm#rsa}"$'\n'
      parameters+="Subkey-Type: RSA"$'\n'"Subkey-Length: ${algorithm#rsa}"$'\n'
      ;;
  esac
  parameters+="Key-Usage: ${usage//,/ }"$'\n'"Subkey-Usage: encrypt"$'\n'
  parameters+="Name-Real: ${real_name}"$'\n'"Name-Email: ${email_address}"$'\n'
  parameters+="Expire-Date: ${expires}"$'\n'
  [[ "${pinentry}" == 'true' || -n "${passphrase_fd}" ]] || parameters+='%no-protection'$'\n'
  parameters+='%commit'$'\n'
  directory="$(_package.temporary-directory)" || return "$?"
  chmod 0700 "${directory}" || status=74
  if [[ "${status}" -eq 0 ]]; then
    (umask 077 && printf '%s' "${parameters}" >"${directory}/parameters") || status=74
  fi
  if [[ "${status}" -eq 0 ]]; then
    if [[ -n "${passphrase_fd}" ]]; then
      gpg --batch --pinentry-mode loopback --passphrase-fd "${passphrase_fd}" \
        --generate-key "${directory}/parameters" || status="$?"
    elif [[ "${pinentry}" == 'true' ]]; then
      gpg --generate-key "${directory}/parameters" || status="$?"
    else
      gpg --batch --generate-key "${directory}/parameters" || status="$?"
    fi
  fi
  rm -rf -- "${directory}"
  return "${status}"
}

# @description Remove a pass store and everything in it.
#
# @arg $1 string Optional store directory. Defaults to PASSWORD_STORE_DIR, then $HOME/.password-store.
# @exitcode 0 The store was removed.
# @exitcode 64 More than one argument was given, or the directory is / or a symbolic link.
# @exitcode 66 The store does not exist.
# @exitcode 74 The store could not be removed.
# @example
#   security.pass.store.remove "${HOME}/.password-store-old"
security.pass.store.remove() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local directory=''
  directory="$(_security.pass.store.directory "$@")" || return "$?"
  [[ -n "${directory}" && "${directory}" != / && ! -L "${directory}" ]] || { _arg.invalid; return 64; }
  [[ -d "${directory}" ]] || return 66
  rm -rf -- "${directory}" || return 74
}

# @description Write the pass store directory: the argument, PASSWORD_STORE_DIR, or $HOME/.password-store.
# @internal
_security.pass.store.directory() {
  [[ "$#" -le 1 ]] || return 64
  printf '%s\n' "${1:-${PASSWORD_STORE_DIR:-${HOME}/.password-store}}"
}

# @description Initialize a pass store for a GPG key without removing an existing store.
#
# @arg $1 string Optional GPG key fingerprint. Defaults to the first secret key.
# @arg $2 string Optional store directory. Defaults to PASSWORD_STORE_DIR, then $HOME/.password-store.
# @exitcode 0 The store was initialized.
# @exitcode 1 No fingerprint was given and no secret key exists.
# @exitcode 64 More than two arguments were given.
# @exitcode 69 pass is unavailable.
# @exitcode other The status of pass init.
# @example
#   security.pass.store.init "$(security.gpg.secret-key.fingerprints | head -n 1)"
security.pass.store.init() {
  [[ "$#" -le 2 ]] || { _arg.invalid; return 64; }
  local fingerprint="${1:-}" directory='' fingerprints=''
  shell.command.require pass || return "$?"
  directory="$(_security.pass.store.directory "${2:-}")" || return "$?"
  if [[ -z "${fingerprint}" ]]; then
    fingerprints="$(security.gpg.secret-key.fingerprints)" || return "$?"
    fingerprint="${fingerprints%%$'\n'*}"
  fi
  PASSWORD_STORE_DIR="${directory}" pass init "${fingerprint}"
}

# @description Write pass versions available to the current platform.
#
# @noargs
# @stdout pass versions from the platform package manager, one per line.
# @exitcode 0 The versions were written.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform is unsupported.
# @example
#   security.pass.versions
security.pass.versions() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.versions pass
}

# @description Install pass from the platform package manager.
#
# @arg $1 string Optional version from security.pass.versions. Defaults to the newest one.
# @exitcode 0 pass is installed.
# @exitcode 64 The argument count is wrong.
# @exitcode 69 The platform is unsupported, or the version is unavailable.
# @exitcode other The status of the package manager.
# @example
#   security.pass.install
#   pass init "$(security.gpg.secret-key.fingerprints | head -n 1)"
security.pass.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  _package.install-version pass "${1:-}"
}

# @description Write the default trust destination of a platform.
# @internal
_security.certificate.default-destination() {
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
_security.certificate.validate-directory() {
  [[ "$#" -eq 2 ]] || return 64
  local platform="$1" directory="$2"
  if [[ "/${directory}/" == */../* || "/${directory}/" == */./* ]]; then
    _console.write-error "The destination must not contain . or .. components: ${directory}"
    return 64
  fi
  case "${platform}" in
    ubuntu)
      if [[ "${directory}" == /usr/local/share/ca-certificates ]] ||
        ( [[ "${directory}" =~ ^/usr/(local/)?share/ca-certificates(/[A-Za-z0-9._-]+)+$ ]] ); then
        return 0
      fi
      _console.write-error \
        "The destination must be a directory under /usr/share/ca-certificates or /usr/local/share/ca-certificates: ${directory}"
      ;;
    fedora)
      [[ "${directory}" == /etc/pki/ca-trust/source/anchors ||
        "${directory}" == /usr/share/pki/ca-trust-source/anchors ]] && return 0
      _console.write-error \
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
_security.certificate.write-pem() {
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
      _console.write-error "The PEM file has no complete certificate: $1"
      return 65
    fi
    return 0
  fi
  if ! command -v openssl >/dev/null 2>&1; then
    _console.write-error "The certificate is not PEM, and openssl is required to convert it: $1"
    return 65
  fi
  if ! openssl x509 -inform DER -in "$1" -outform PEM -out "$2" >/dev/null 2>&1; then
    _console.write-error "The file is not a PEM or DER certificate: $1"
    return 65
  fi
}

# @description Succeed when a certificate file is already installed at a path.
# @internal
_security.certificate.is-installed() {
  [[ "$#" -eq 1 ]] || return 64
  [[ -e "$1" ]]
}

# @description Write the trusted macOS TLS CA certificates into a PEM bundle.
# @internal
_security.certificate.configure-curl-export() {
  local workspace="$1" bundle="$2" certificate_names='' name='' keychain=''
  for keychain in /System/Library/Keychains/SystemRootCertificates.keychain /Library/Keychains/System.keychain; do
    security find-certificate -a -p "${keychain}" || return 66
  done >"${workspace}/keychains.pem" || return 74
  _security.certificate.write-pem "${workspace}/keychains.pem" "${workspace}/certificates.pem" || return "$?"
  certificate_names="$(_security.certificate.split-pem "${workspace}/certificates.pem" "${workspace}" ca)" || return "$?"
  while IFS= read -r name; do
    if ! LC_ALL=C openssl x509 -in "${workspace}/${name}" -noout -text -purpose >"${workspace}/details" 2>/dev/null ||
      ! grep -Eq '^[[:space:]]*CA:TRUE([,[:space:]]|$)' "${workspace}/details" ||
      ! grep -Fqx 'SSL server CA : Yes' "${workspace}/details" ||
      ! security verify-cert -c "${workspace}/${name}" -p basic -l -L -P >"${workspace}/chain.pem" 2>/dev/null; then
      continue
    fi
    # The certificate must be a trust anchor itself. A valid chain through
    # another certificate is not enough to make it an anchor for curl.
    if [[ "$(grep -c '^-----BEGIN CERTIFICATE-----$' "${workspace}/chain.pem")" -eq 1 ]]; then
      cat -- "${workspace}/${name}" || return 74
    fi
  done <<<"${certificate_names}" >"${bundle}" || return 74
  if [[ ! -s "${bundle}" ]]; then
    _console.write-error 'The macOS keychains have no exportable trusted TLS CA certificates.'
    return 65
  fi
}

# @description Select the first existing curl configuration in curl's lookup order.
# @internal
_security.certificate.configure-curl-config() {
  local candidate=''
  for candidate in "${CURL_HOME:+${CURL_HOME}/.curlrc}" "${XDG_CONFIG_HOME:+${XDG_CONFIG_HOME}/curlrc}" "${HOME}/.curlrc"; do
    if [[ -n "${candidate}" && ( -e "${candidate}" || -L "${candidate}" ) ]]; then
      printf '%s\n' "${candidate}"
      return
    fi
  done
  printf '%s\n' "${HOME}/.curlrc"
}

# @description Configure curl on macOS to use trusted CA certificates exported from the system keychains.
#
# Save a PEM bundle at ~/corp-ca.pem with trusted CA certificates from System Roots
# and System that can sign TLS server certificates. Set cacert in curl's default
# configuration, preserving its other settings. The bundle is a snapshot of the
# certificates, and curl applies its TLS backend's verification policy.
# Re-run after the keychains change.
#
# @noargs
# @exitcode 0 The bundle and the curl configuration were written.
# @exitcode 64 An argument was given.
# @exitcode 65 No trusted TLS CA could be exported.
# @exitcode 66 The home directory or a keychain could not be read.
# @exitcode 69 The system is not macOS or a required command is unavailable.
# @exitcode 74 The configuration or bundle could not be written as a regular file.
# @example
#   security.certificate.configure-curl
security.certificate.configure-curl() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  if [[ "$(system.operating-system)" != darwin ]]; then
    _console.write-error 'Exporting keychain certificates for curl requires macOS.'
    return 69
  fi
  if [[ "${HOME:-}" != /* || ! -d "${HOME}" ]] || ! _string.require-one-line "${HOME}"; then
    _console.write-error 'An absolute home directory is required to configure curl.'
    return 66
  fi
  local bundle="${HOME}/corp-ca.pem" config='' workspace='' new_bundle='' new_config='' escaped='' required=''
  for required in security openssl awk grep mktemp; do
    shell.command.require "${required}" || return "$?"
  done
  config="$(_security.certificate.configure-curl-config)" || return 74
  if [[ "${bundle}" -ef "${config}" ]] || ! _file.can-update "${bundle}" || ! _file.can-update "${config}"; then
    _console.write-error "Cannot update the curl certificate bundle or configuration: ${bundle}, ${config}"
    return 74
  fi

  (
    workspace="$(mktemp -d "${TMPDIR:-/tmp}/bashstock-curl-ca.XXXXXX")" || return 74
    trap 'rm -rf -- "${workspace}"; rm -f -- "${new_bundle}" "${new_config}"' EXIT
    new_bundle="$(_file.temporary-path "${bundle}")" || return "$?"
    new_config="$(_file.temporary-path "${config}")" || return "$?"
    _security.certificate.configure-curl-export "${workspace}" "${new_bundle}" || return "$?"

    if [[ -f "${config}" ]]; then
      _file.require-no-nul "${config}" || return "$?"
      cp -p -- "${config}" "${new_config}" || return 74
      awk '!/^[[:blank:]]*(--)?cacert([[:space:]=:]|$)/' "${config}" >"${new_config}" || return 74
    fi
    escaped="${bundle//\\/\\\\}"
    escaped="${escaped//\"/\\\"}"
    printf 'cacert = "%s"\n' "${escaped}" >>"${new_config}" || return 74
    mv -f -- "${new_bundle}" "${bundle}" && mv -f -- "${new_config}" "${config}" || return 74
  )
}

# @description Split a PEM file into one file per certificate and write their names.
#
# One certificate becomes NAME.crt, and several become NAME-1.crt, NAME-2.crt,
# and so on, in the order of the file.
# @internal
_security.certificate.split-pem() {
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
    mv -- "${directory}/part-${index}" "${directory}/${base}-${index}.crt" || return 74
    printf '%s\n' "${base}-${index}.crt"
    index=$((index + 1))
  done
}

# @description Install a PEM certificate into a Linux trust directory and refresh the trust store.
#
# update-ca-certificates links only files with exactly one certificate, so on
# Ubuntu each certificate of the file gets its own file. Files are only written
# or overwritten; nothing else in the directory is removed.
# @internal
_security.certificate.install-linux() {
  [[ "$#" -eq 4 ]] || return 64
  local platform="$1" file="$2" directory="$3" name="$4"
  local temporary='' status=0 entry='' target='' written='' fresh=()
  local targets=()
  if [[ "${platform}" == ubuntu ]]; then
    shell.command.require update-ca-certificates || return "$?"
  else
    shell.command.require update-ca-trust || return "$?"
  fi
  temporary="$(_package.temporary-directory)" || return "$?"
  mkdir -p -- "${temporary}/split" || status=74
  [[ "${status}" -ne 0 ]] || _security.certificate.write-pem "${file}" "${temporary}/bundle.pem" || status="$?"
  if [[ "${status}" -eq 0 && "${platform}" == ubuntu ]]; then
    written="$(_security.certificate.split-pem "${temporary}/bundle.pem" "${temporary}/split" "${name%.crt}")" ||
      status="$?"
    while IFS= read -r target; do
      [[ -z "${target}" ]] || targets+=("${target}")
    done <<<"${written}"
  elif [[ "${status}" -eq 0 ]]; then
    # update-ca-trust reads every certificate of an anchor file.
    mv -- "${temporary}/bundle.pem" "${temporary}/split/${name}" || status=74
    targets=("${name}")
  fi
  # An overwritten certificate keeps its file name, so update-ca-certificates finds
  # nothing new and keeps the hash links of the old certificate; --fresh rebuilds them.
  for target in ${targets[@]+"${targets[@]}"}; do
    _security.certificate.is-installed "${directory}/${target}" || continue
    fresh=(--fresh)
    # The same name can hold another certificate, such as one installed from NAME-1.pem.
    [[ "$(<"${directory}/${target}")" == "$(<"${temporary}/split/${target}")" ]] 2>/dev/null ||
      _console.write-error "Replacing ${directory}/${target}, which holds a different certificate."
  done
  if [[ "${status}" -eq 0 && ! -d "${directory}" ]]; then
    shell.command.run-as-root install -d -m 0755 "${directory}" || status=74
  fi
  for target in ${targets[@]+"${targets[@]}"}; do
    [[ "${status}" -eq 0 ]] || break
    shell.command.run-as-root install -m 0644 "${temporary}/split/${target}" "${directory}/${target}" || status=74
  done
  rm -rf -- "${temporary}"
  [[ "${status}" -eq 0 ]] || return "${status}"

  if [[ "${platform}" == fedora ]]; then
    shell.command.run-as-root update-ca-trust extract >&2
    return
  fi
  if [[ "${directory}" == /usr/share/ca-certificates/* ]]; then
    # One entry per certificate; a deselected entry (!path) is selected again.
    for target in "${targets[@]}"; do
      entry="${directory#/usr/share/ca-certificates/}/${target}"
      file.replace-or-append-text-as-root /etc/ca-certificates.conf \
        "^!?${entry//./\\.}$" "${entry}" || return "$?"
    done
  fi
  shell.command.run-as-root update-ca-certificates ${fresh[@]+"${fresh[@]}"} >&2
}

# @description Write the steps that import a certificate into Chrome and Firefox.
# @internal
_security.certificate.write-browser-steps() {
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

# @description Test whether the Linux system CA bundle exists and is readable and nonempty.
# @internal
_security.certificate.bundle.is-available() {
  [[ "$#" -eq 1 ]] || return 64
  local bundle=''
  case "$1" in
    ubuntu) bundle=/etc/ssl/certs/ca-certificates.crt ;;
    fedora) bundle=/etc/pki/tls/certs/ca-bundle.crt ;;
    *) return 69 ;;
  esac
  [[ -r "${bundle}" && -s "${bundle}" ]]
}

# @description Install the public CA bundle provided by the package manager.
#
# Ubuntu and Fedora use the system ca-certificates package. Homebrew installs
# a bundle for software that reads it; macOS uses its own system trust store.
#
# @noargs
# @exitcode 0 The ca-certificates package is installed.
# @exitcode 64 An argument was given.
# @exitcode 69 The platform or package manager is unsupported.
# @exitcode other The status of the package manager.
# @example
#   security.certificate.bundle.install
security.certificate.bundle.install() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  _package.install ca-certificates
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
# Running it again overwrites the installed files; on Ubuntu,
# update-ca-certificates then runs with --fresh so that the hash links follow
# the new certificates. Overwriting a file that holds a different certificate
# is reported; NAME-1.crt of a bundle is also the name of a certificate
# installed on its own from NAME-1.pem. Nothing else is removed: when a bundle
# shrinks, delete the files that are no longer wanted and run
# update-ca-certificates --fresh.
#
# Afterwards it writes the steps that import the certificate into Chrome and
# Firefox, which can keep their own certificate stores.
#
# @arg $1 string PEM or DER certificate file.
# @arg $2 string Optional destination. Defaults to /usr/share/ca-certificates/organization on Ubuntu, /etc/pki/ca-trust/source/anchors on Fedora, and the keychain /Library/Keychains/System.keychain on macOS.
# @stdout The steps that import the certificate into Chrome and Firefox.
# @stderr A message when the destination or the certificate is invalid, or when a different certificate is overwritten.
# @exitcode 0 The certificate was installed.
# @exitcode 64 The arguments are invalid or the destination is not a trust location of the platform.
# @exitcode 65 The file is not a PEM or DER certificate.
# @exitcode 66 The certificate file or the keychain is not readable.
# @exitcode 69 The platform or its trust store update command is unavailable.
# @exitcode 74 The certificate could not be copied.
# @exitcode 77 sudo refused the credentials.
# @exitcode other The status of update-ca-certificates, update-ca-trust, or security.
# @example
#   security.certificate.install-ca ./organization-root-ca.crt
#   security.certificate.install-ca ./organization-root-ca.pem /usr/local/share/ca-certificates
security.certificate.install-ca() {
  [[ "$#" -ge 1 && "$#" -le 2 && -n "$1" ]] || { _arg.invalid; return 64; }
  local file="$1" destination="${2-}" platform='' name=''
  [[ "${file}" == /* ]] || file="${PWD%/}/${file}"
  if [[ ! -f "${file}" || ! -r "${file}" ]]; then
    _console.write-error "The certificate file is not readable: $1"
    return 66
  fi
  platform="$(_package.platform)" || return "$?"
  if [[ -z "${destination}" ]]; then
    destination="$(_security.certificate.default-destination "${platform}")" || return "$?"
  fi

  if [[ "${platform}" == darwin ]]; then
    if [[ ! -f "${destination}" || ! -r "${destination}" ]]; then
      _console.write-error "The keychain is not readable: ${destination}"
      return 66
    fi
    shell.command.require security || return "$?"
    shell.command.run-as-root security add-trusted-cert -d -r trustRoot -k "${destination}" "${file}" ||
      return "$?"
  else
    destination="${destination%/}"
    _security.certificate.validate-directory "${platform}" "${destination}" || return "$?"
    name="${file##*/}"
    [[ "${name}" != ?*.* ]] || name="${name%.*}"
    # shellcheck disable=SC2031 # ShellCheck reads the _ in the bracket expression as the variable _.
    name="${name//[^A-Za-z0-9._-]/-}.crt"
    _security.certificate.install-linux "${platform}" "${file}" "${destination}" "${name}" || return "$?"
  fi
  _security.certificate.write-browser-steps "${file}"
}

# @description Keep the sudo credentials of the calling process fresh in the background.
#
# sudo is authenticated once, and a background process renews the
# credentials every 60 seconds until the calling process exits. From Zsh,
# the calling process is the Zsh shell, not the Bash process that runs the
# function.
#
# @noargs
# @exitcode 0 The credentials are fresh and the renewal runs in the background.
# @exitcode 64 An argument was given.
# @exitcode 69 sudo is unavailable.
# @exitcode 77 sudo authentication failed.
# @example
#   security.sudo.start-keep-alive && go.install && rust.install
security.sudo.start-keep-alive() {
  [[ "$#" -eq 0 ]] || { _arg.invalid; return 64; }
  shell.command.require sudo || return "$?"
  local parent="${BASHSTOCK_CALLER_PID:-$$}"
  shell.command.run-as-root true || return "$?"
  (
    while kill -0 "${parent}" 2>/dev/null; do
      sleep 60
      sudo -n -v 2>/dev/null || exit 0
    done
  ) >/dev/null 2>&1 &
}

# @description Write the named user, or the user who invoked sudo, or the current user.
# @internal
_security.sudo.passwordless.user() {
  [[ "$#" -le 1 ]] || return 64
  local user="${1:-${SUDO_USER:-}}"
  if [[ -z "${user}" ]]; then
    user="$(user.name)" || return "$?"
  fi
  ( [[ "${user}" =~ ^[A-Za-z_][A-Za-z0-9._-]*$ ]] ) || return 64
  printf '%s\n' "${user}"
}

# @description Write the drop-in file that holds the passwordless sudo rule of a user.
# @internal
_security.sudo.passwordless.file() {
  [[ "$#" -eq 1 && -n "$1" ]] || return 64
  # sudo skips drop-in files whose names contain a dot. Writing _ as __ and
  # . as _- keeps the names of first.last and first_last apart.
  local name="${1//_/__}"
  name="${name//./_-}"
  printf '/etc/sudoers.d/zz-bashstock-passwordless-%s\n' "${name}"
}

# @description Let a user run every command through sudo without entering a password.
#
# The rule `USER ALL=(ALL) NOPASSWD: ALL` is written to its own file in
# /etc/sudoers.d without opening an editor. visudo checks the rule before it
# is installed and the whole configuration afterwards. sudo applies the last
# matching rule, so the file name sorts after other drop-in files, and the
# main sudoers file of macOS, Ubuntu, and Fedora reads the directory after
# its group rules. If sudo still asks the user for a password, the file is
# removed and the function fails. Running it again rewrites the same file.
#
# @arg $1 string Optional login name. Defaults to the user who invoked sudo, or the current user.
# @stderr A message when the user does not exist or sudo does not apply the rule.
# @exitcode 0 The user can run sudo without a password.
# @exitcode 64 More than one argument was given or the user does not exist.
# @exitcode 69 sudo is unavailable, or still asks for a password and the file was removed.
# @exitcode 77 sudo authentication failed.
# @exitcode 74 The rule could not be written, checked, or installed.
# @exitcode other The status of the user lookup.
# @example
#   security.sudo.passwordless.enable "$(id -un)"
security.sudo.passwordless.enable() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local user='' file='' directory='' status=0
  user="$(_security.sudo.passwordless.user "$@")" || return "$?"
  if ! user.exists "${user}"; then
    _console.write-error "User does not exist: ${user}"
    return 64
  fi
  file="$(_security.sudo.passwordless.file "${user}")"
  shell.command.run-as-root true || return "$?"
  directory="$(mktemp -d "${TMPDIR:-/tmp}/bashstock-sudoers.XXXXXX")" || return 74
  printf '%s ALL=(ALL) NOPASSWD: ALL\n' "${user}" >"${directory}/rule" || status=74
  if [[ "${status}" -eq 0 ]] && ! shell.command.run-as-root visudo -c -q -f "${directory}/rule"; then
    status=74
  fi
  if [[ "${status}" -eq 0 ]]; then
    shell.command.run-as-root install -d -m 0755 /etc/sudoers.d || status=74
  fi
  if [[ "${status}" -eq 0 ]]; then
    shell.command.run-as-root install -m 0440 "${directory}/rule" "${file}" || status=74
  fi
  rm -rf -- "${directory}"
  [[ "${status}" -eq 0 ]] || return "${status}"

  # -k ignores the user's cached credentials, so only the rule can let sudo through.
  if ! shell.command.run-as-root visudo -c -q ||
    ! shell.command.run-as-root sudo -n -u "${user}" -- sudo -n -k true 2>/dev/null; then
    shell.command.run-as-root rm -f -- "${file}"
    _console.write-error "sudo does not apply ${file}; the file was removed."
    return 69
  fi
}

# @description Remove the passwordless sudo rule that security.sudo.passwordless.enable added.
#
# Only the BashStock drop-in file of the user is removed, so sudo asks for
# the password again unless another sudoers rule also grants NOPASSWD. The
# function succeeds when the file does not exist.
#
# @arg $1 string Optional login name. Defaults to the user who invoked sudo, or the current user.
# @exitcode 0 The rule file does not exist.
# @exitcode 64 More than one argument was given.
# @exitcode 74 The file could not be removed.
# @exitcode other The status of the user lookup.
# @example
#   security.sudo.passwordless.disable
security.sudo.passwordless.disable() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local user='' file=''
  user="$(_security.sudo.passwordless.user "$@")" || return "$?"
  file="$(_security.sudo.passwordless.file "${user}")" || return "$?"
  # /etc/sudoers.d is often unreadable to other users, so remove the file as root.
  shell.command.run-as-root rm -f -- "${file}" || return 74
}

# @description Install GnuPG from the Ubuntu or Fedora repositories.
# @arg $1 string Optional package version. Defaults to the current version.
# @exitcode 0 GnuPG is installed.
# @exitcode 64 The argument count or version is invalid.
# @exitcode 69 The platform or package manager is unavailable.
# @exitcode other The status of the package manager.
# @example
#   security.gpg.install
security.gpg.install() {
  [[ "$#" -le 1 ]] || { _arg.invalid; return 64; }
  local platform=''
  platform="$(_package.platform)" || return "$?"
  case "${platform}" in
    ubuntu) _package.install-version gnupg "${1:-}" ;;
    fedora) _package.install-version gnupg2 "${1:-}" ;;
    *) return 69 ;;
  esac
}
