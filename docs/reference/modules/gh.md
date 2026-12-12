# gh

GitHub CLI installation.

## Overview

gh is installed from GitHub's official package source.

## Index

* [gh.install](#ghinstall)

### gh.install

Install GitHub CLI with Homebrew or its official Ubuntu or Fedora repository.

On Linux, the downloaded key must contain both fingerprints published by GitHub. It is
installed in /etc/apt/keyrings on Ubuntu or /etc/pki/rpm-gpg on Fedora and
referenced from the repository definition before gh is installed.

#### Example

```bash
gh.install
```

_Function has no arguments._

#### Exit codes

* **0**: GitHub CLI is installed.
* **64**: An argument was given.
* **65**: The downloaded signing key does not match GitHub's fingerprints.
* **69**: The platform or a required command is unavailable.
* **74**: The key download or repository configuration failed.
* **77**: sudo refused the credentials.
* other The status of the package manager.

