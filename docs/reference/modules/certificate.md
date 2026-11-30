# certificate

CA certificate installation into the operating system's trust store.

## Overview

Ubuntu uses update-ca-certificates, Fedora uses update-ca-trust, and macOS uses a keychain.

## Index

* [certificate::install-ca](#certificateinstall-ca)

### certificate::install-ca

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
certificate::install-ca ./organization-root-ca.crt
certificate::install-ca ./organization-root-ca.pem /usr/local/share/ca-certificates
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

