# sourcetree

Sourcetree installation on macOS.

## Overview

Sourcetree, a graphical Git client, is installed with Homebrew (the sourcetree cask). Atlassian provides it only for macOS and Windows.

## Index

* [sourcetree.install](#sourcetreeinstall)

### sourcetree.install

Install Sourcetree with Homebrew on macOS.

The sourcetree cask installs the application into /Applications, and
Sourcetree updates itself afterward.

#### Example

```bash
sourcetree.install
```

#### Arguments

* **$1** (string): Optional Sourcetree version; only the current Homebrew version is accepted.

#### Exit codes

* **0**: Sourcetree is installed.
* **64**: The argument count is wrong.
* **69**: The system is not macOS, or the version is not the current one.
* other The status of brew.

