# security

GPG keys, pass password stores, CA certificates, and sudo rules.

## Overview

GPG keys are managed with gpg, pass stores are initialized for a GPG key, CA certificates go into the operating system's trust store, and sudoers drop-in files are validated with visudo.

## Index

* [security.gpg.decrypt](#securitygpgdecrypt)
* [security.gpg.public-key.armor](#securitygpgpublic-keyarmor)
* [security.gpg.secret-key.fingerprints](#securitygpgsecret-keyfingerprints)
* [security.gpg.secret-key.list](#securitygpgsecret-keylist)
* [security.gpg.setup](#securitygpgsetup)
* [security.gpg.key.generate](#securitygpgkeygenerate)
* [security.pass.store.remove](#securitypassstoreremove)
* [security.pass.store.init](#securitypassstoreinit)
* [security.pass.versions](#securitypassversions)
* [security.pass.install](#securitypassinstall)
* [security.certificate.configure-curl](#securitycertificateconfigure-curl)
* [security.certificate.bundle.install](#securitycertificatebundleinstall)
* [security.certificate.install-ca](#securitycertificateinstall-ca)
* [security.sudo.start-keep-alive](#securitysudostart-keep-alive)
* [security.sudo.passwordless.enable](#securitysudopasswordlessenable)
* [security.sudo.passwordless.disable](#securitysudopasswordlessdisable)
* [security.gpg.install](#securitygpginstall)

### security.gpg.decrypt

Decrypt a GPG file to standard output without adding a newline.

#### Example

```bash
security.gpg.decrypt secrets.env.gpg > .env
```

#### Arguments

* **$1** (string): Encrypted file.

#### Exit codes

* **0**: The file was decrypted.
* **64**: The argument is not one existing file.
* **69**: gpg is unavailable.
* other The status of gpg.

#### Output on stdout

* The decrypted content.

### security.gpg.public-key.armor

Write a public GPG key in ASCII armor.

#### Example

```bash
security.gpg.public-key.armor > public.asc
```

#### Arguments

* **$1** (string): Optional key fingerprint. Defaults to the first secret key.

#### Exit codes

* **0**: The key was written.
* **1**: No fingerprint was given and no secret key exists.
* **64**: More than one argument was given.
* **69**: gpg is unavailable.
* other The status of gpg.

#### Output on stdout

* The ASCII-armored public key.

### security.gpg.secret-key.fingerprints

Write the fingerprints of every primary secret GPG key, one per line.

#### Example

```bash
security.gpg.secret-key.fingerprints
```

_Function has no arguments._

#### Exit codes

* **0**: The fingerprints were written.
* **1**: No secret key exists.
* **64**: An argument was given.
* **69**: gpg is unavailable.

#### Output on stdout

* One fingerprint per line.

### security.gpg.secret-key.list

Write the secret GPG keys in the human-readable GPG format.

#### Example

```bash
security.gpg.secret-key.list
```

_Function has no arguments._

#### Exit codes

* **0**: The keys were written.
* **64**: An argument was given.
* **69**: gpg is unavailable.
* other The status of gpg.

#### Output on stdout

* The output of gpg --list-secret-keys.

### security.gpg.setup

Create a GPG key and use it for pass, Git credentials, and Git commit signing.

The options are passed to security.gpg.key.generate. pass is installed and its
store initialized with the new key, Git Credential Manager stores
credentials with GPG, Git signs commits with the key, and the public key is
written in ASCII armor. The first failing step stops the setup.

#### Example

```bash
security.gpg.setup --user-id 'Alex Example <developer@example.com>' --passphrase-fd 3 3<passphrase.txt
```

#### Arguments

* **...** (string): Options of security.gpg.key.generate, such as --user-id and --passphrase-fd.

#### Exit codes

* **0**: Every step finished.
* **74**: The new key could not be identified.
* other The status of the step that failed.

#### Output on stdout

* The ASCII-armored public key of the new key.

### security.gpg.key.generate

Generate a GPG primary key and an encryption subkey in one operation.

#### Example

```bash
security.gpg.key.generate --user-id 'Alex Example <developer@example.com>' --pinentry
security.gpg.key.generate --algorithm rsa4096 --expires 2y --passphrase-fd 3 3<passphrase.txt
```

#### Options

* **--usage \<USAGE\>**

  Primary key usage: sign, cert, auth, or a comma-separated combination. Defaults to sign.

* **--algorithm \<ALGORITHM\>**

  ed25519, rsa3072, or rsa4096. Defaults to ed25519, which pairs an Ed25519 primary key with a Curve25519 encryption subkey.

* **--expires \<EXPIRES\>**

  GnuPG expiration such as 5y, 12m, or 0. Defaults to 5y.

* **--user-id \<USER_ID\>**

  "Name <email>". Defaults to the Git user name and email.

* **--pinentry**

  Ask for the passphrase through pinentry.

* **--passphrase-fd \<FD\>**

  Read the passphrase from a file descriptor.

#### Exit codes

* **0**: The key was generated.
* **64**: An option is unknown or invalid, or no user ID is available.
* **69**: gpg is unavailable.
* **74**: The parameter file could not be written.
* other The status of gpg.

### security.pass.store.remove

Remove a pass store and everything in it.

#### Example

```bash
security.pass.store.remove "${HOME}/.password-store-old"
```

#### Arguments

* **$1** (string): Optional store directory. Defaults to PASSWORD_STORE_DIR, then $HOME/.password-store.

#### Exit codes

* **0**: The store was removed.
* **64**: More than one argument was given, or the directory is / or a symbolic link.
* **66**: The store does not exist.
* **74**: The store could not be removed.

### security.pass.store.init

Initialize a pass store for a GPG key without removing an existing store.

#### Example

```bash
security.pass.store.init "$(security.gpg.secret-key.fingerprints | head -n 1)"
```

#### Arguments

* **$1** (string): Optional GPG key fingerprint. Defaults to the first secret key.
* **$2** (string): Optional store directory. Defaults to PASSWORD_STORE_DIR, then $HOME/.password-store.

#### Exit codes

* **0**: The store was initialized.
* **1**: No fingerprint was given and no secret key exists.
* **64**: More than two arguments were given.
* **69**: pass is unavailable.
* other The status of pass init.

### security.pass.versions

Write pass versions available to the current platform.

#### Example

```bash
security.pass.versions
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.

#### Output on stdout

* pass versions from the platform package manager, one per line.

### security.pass.install

Install pass from the platform package manager.

#### Example

```bash
security.pass.install
pass init "$(security.gpg.secret-key.fingerprints | head -n 1)"
```

#### Arguments

* **$1** (string): Optional version from security.pass.versions. Defaults to the newest one.

#### Exit codes

* **0**: pass is installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

### security.certificate.configure-curl

Configure curl on macOS to use trusted CA certificates exported from the system keychains.

Save a PEM bundle at ~/corp-ca.pem with trusted CA certificates from System Roots
and System that can sign TLS server certificates. Set cacert in curl's default
configuration, preserving its other settings. The bundle is a snapshot of the
certificates, and curl applies its TLS backend's verification policy.
Re-run after the keychains change.

#### Example

```bash
security.certificate.configure-curl
```

_Function has no arguments._

#### Exit codes

* **0**: The bundle and the curl configuration were written.
* **64**: An argument was given.
* **65**: No trusted TLS CA could be exported.
* **66**: The home directory or a keychain could not be read.
* **69**: The system is not macOS or a required command is unavailable.
* **74**: The configuration or bundle could not be written as a regular file.

### security.certificate.bundle.install

Install the public CA bundle provided by the package manager.

Ubuntu and Fedora use the system ca-certificates package. Homebrew installs
a bundle for software that reads it; macOS uses its own system trust store.

#### Example

```bash
security.certificate.bundle.install
```

_Function has no arguments._

#### Exit codes

* **0**: The ca-certificates package is installed.
* **64**: An argument was given.
* **69**: The platform or package manager is unsupported.
* other The status of the package manager.

### security.certificate.install-ca

Install a CA certificate into the operating system's trust store.

Ubuntu copies the certificate as NAME.crt into the destination directory,
selects it in /etc/ca-certificates.conf once when the directory is under
/usr/share/ca-certificates, and runs update-ca-certificates. Fedora copies
it into an anchors directory and runs update-ca-trust extract. Both convert
a DER certificate to PEM with openssl. macOS adds the certificate to the
keychain as a trusted root with security add-trusted-cert, which can ask
for confirmation in a dialog. NAME is the file name without its extension,
with characters other than letters, digits, dot, underscore, and hyphen
replaced by hyphens. A file with several certificates, such as a root and an
intermediate CA, is installed as NAME-1.crt, NAME-2.crt, and so on, on Ubuntu,
because update-ca-certificates links only files with one certificate.
Running it again overwrites the installed files; on Ubuntu,
update-ca-certificates then runs with --fresh so that the hash links follow
the new certificates. Overwriting a file that holds a different certificate
is reported; NAME-1.crt of a bundle is also the name of a certificate
installed on its own from NAME-1.pem. Nothing else is removed: when a bundle
shrinks, delete the files that are no longer wanted and run
update-ca-certificates --fresh.

Afterwards it writes the steps that import the certificate into Chrome and
Firefox, which can keep their own certificate stores.

#### Example

```bash
security.certificate.install-ca ./organization-root-ca.crt
security.certificate.install-ca ./organization-root-ca.pem /usr/local/share/ca-certificates
```

#### Arguments

* **$1** (string): PEM or DER certificate file.
* **$2** (string): Optional destination. Defaults to /usr/share/ca-certificates/organization on Ubuntu, /etc/pki/ca-trust/source/anchors on Fedora, and the keychain /Library/Keychains/System.keychain on macOS.

#### Exit codes

* **0**: The certificate was installed.
* **64**: The arguments are invalid or the destination is not a trust location of the platform.
* **65**: The file is not a PEM or DER certificate.
* **66**: The certificate file or the keychain is not readable.
* **69**: The platform or its trust store update command is unavailable.
* **74**: The certificate could not be copied.
* **77**: sudo refused the credentials.
* other The status of update-ca-certificates, update-ca-trust, or security.

#### Output on stdout

* The steps that import the certificate into Chrome and Firefox.

#### Output on stderr

* A message when the destination or the certificate is invalid, or when a different certificate is overwritten.

### security.sudo.start-keep-alive

Keep the sudo credentials of the calling process fresh in the background.

sudo is authenticated once, and a background process renews the
credentials every 60 seconds until the calling process exits. From Zsh,
the calling process is the Zsh shell, not the Bash process that runs the
function.

#### Example

```bash
security.sudo.start-keep-alive && go.install && rust.install
```

_Function has no arguments._

#### Exit codes

* **0**: The credentials are fresh and the renewal runs in the background.
* **64**: An argument was given.
* **69**: sudo is unavailable.
* **77**: sudo authentication failed.

### security.sudo.passwordless.enable

Let a user run every command through sudo without entering a password.

The rule `USER ALL=(ALL) NOPASSWD: ALL` is written to its own file in
/etc/sudoers.d without opening an editor. visudo checks the rule before it
is installed and the whole configuration afterwards. sudo applies the last
matching rule, so the file name sorts after other drop-in files, and the
main sudoers file of macOS, Ubuntu, and Fedora reads the directory after
its group rules. If sudo still asks the user for a password, the file is
removed and the function fails. Running it again rewrites the same file.

#### Example

```bash
security.sudo.passwordless.enable "$(id -un)"
```

#### Arguments

* **$1** (string): Optional login name. Defaults to the user who invoked sudo, or the current user.

#### Exit codes

* **0**: The user can run sudo without a password.
* **64**: More than one argument was given or the user does not exist.
* **69**: sudo is unavailable, or still asks for a password and the file was removed.
* **77**: sudo authentication failed.
* **74**: The rule could not be written, checked, or installed.
* other The status of the user lookup.

#### Output on stderr

* A message when the user does not exist or sudo does not apply the rule.

### security.sudo.passwordless.disable

Remove the passwordless sudo rule that security.sudo.passwordless.enable added.

Only the BashStock drop-in file of the user is removed, so sudo asks for
the password again unless another sudoers rule also grants NOPASSWD. The
function succeeds when the file does not exist.

#### Example

```bash
security.sudo.passwordless.disable
```

#### Arguments

* **$1** (string): Optional login name. Defaults to the user who invoked sudo, or the current user.

#### Exit codes

* **0**: The rule file does not exist.
* **64**: More than one argument was given.
* **74**: The file could not be removed.
* other The status of the user lookup.

### security.gpg.install

Install GnuPG from the Ubuntu or Fedora repositories.

#### Example

```bash
security.gpg.install
```

#### Arguments

* **$1** (string): Optional package version. Defaults to the current version.

#### Exit codes

* **0**: GnuPG is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform or package manager is unavailable.
* other The status of the package manager.

