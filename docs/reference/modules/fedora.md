# fedora

Fedora setup.

## Overview

Setup functions configure a fresh Fedora installation.

## Index

* [fedora.setup](#fedorasetup)
* [fedora.setup-external](#fedorasetup-external)

### fedora.setup

Apply the common Fedora user configuration, stopping at the first failure.

The same steps as ubuntu.setup run on Fedora: sudo is made passwordless
for the current user, missing curl, wget, Git, Python 3, and the CA bundle are installed,
~/.env is registered, the editor
of Bash and Zsh is set to code --wait, completion ignores case, English
names are linked to localized user directories, the user joins dialout, Git
is configured, and ~/.ssh permissions are fixed. External tools can be
installed separately with fedora.setup-external. In supported Wayland
sessions, Electron applications also prefer native Wayland rendering.

#### Example

```bash
HOST_NAME=Workstation-01 GIT_EMAIL=alice@example.com GIT_USERNAME='Alice Example' fedora.setup
```

_Function has no arguments._

#### Exit codes

* **0**: Every step succeeded.
* **64**: An argument was given.
* **69**: The system is not Fedora.
* **77**: sudo refused the credentials.
* other The status of the first step that failed.

#### Output on stderr

* The step that failed.

### fedora.setup-external

Install GnuPG, GitHub CLI, and Git Credential Manager on Fedora when they are missing, then Wireshark, the Samba client, and Chromium.

GitHub CLI is installed from its official DNF repository after checking the
repository key against GitHub's published fingerprints. Git is configured
to use Git Credential Manager after the missing external tools are installed.
Wireshark is installed with packet capture allowed for the current user from
the next login, and the Samba client without the file server; see
wireshark.install and samba.client.install. The Samba file server is
installed only by samba.server.install. Chromium is installed by
chromium.install. The first failing step stops the setup.

#### Example

```bash
fedora.setup-external
```

_Function has no arguments._

#### Exit codes

* **0**: Every tool was installed or was already available.
* **64**: An argument was given.
* **69**: The system is not Fedora, or a required command is missing.
* **77**: sudo refused the credentials.
* other A package installation or repository setup failed.

