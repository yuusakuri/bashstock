# vscode

Visual Studio Code installation and settings.

## Overview

VS Code is installed from Microsoft's package source.

## Index

* [vscode.remove-user-data](#vscoderemove-user-data)
* [vscode.set-default-app](#vscodeset-default-app)
* [vscode.versions](#vscodeversions)
* [vscode.show-extensions](#vscodeshow-extensions)
* [vscode.install](#vscodeinstall)

### vscode.remove-user-data

Remove the VS Code user data directory.

VS Code is not checked for running instances.

#### Example

```bash
vscode.remove-user-data
```

#### Arguments

* **$1** (string): Optional directory to remove. Defaults to the standard user data directory.

#### Exit codes

* **0**: The directory was removed.
* **64**: More than one argument was given.
* **66**: The directory does not exist, is /, or is a symbolic link.
* **74**: The directory could not be removed.

### vscode.set-default-app

Set VS Code as the default application for text and source file types on macOS.

The types are the uniform type identifiers that macOS declares for plain
text, Markdown, data files such as JSON and CSV, logs, and source code and
scripts. TypeScript's .ts shares its type with MPEG-2 transport stream
video, so that type opens in VS Code too. Web pages, which belong to the
web browser, and Unix executables,
which belong to Terminal, are not among them, so macOS asks nothing. Files
whose extension macOS declares no type for, such as .go, cannot be given a
default; VS Code opens them when it is the only application that claims
them. The types are set with mac.default-app.set, so duti is not needed.

#### Example

```bash
vscode.set-default-app
```

_Function has no arguments._

#### Exit codes

* **0**: VS Code opens the listed types.
* **1**: Launch Services refused a type.
* **64**: An argument was given.
* **69**: The system is not macOS, or osascript is unavailable.
* other The status of osascript.

### vscode.versions

Write VS Code versions available to the current platform.

#### Example

```bash
vscode.versions | tail -n 1
```

_Function has no arguments._

#### Exit codes

* **0**: The versions were written.
* **64**: An argument was given.
* **69**: The platform is unsupported.
* **74**: The repository index could not be downloaded.

#### Output on stdout

* VS Code versions, one per line; on Ubuntu only builds that the installed C library can run.

### vscode.show-extensions

Open the Extensions view in VS Code.

#### Example

```bash
vscode.show-extensions
```

_Function has no arguments._

#### Exit codes

* **0**: VS Code opened the Extensions view.
* **64**: An argument was given.
* **69**: The code command is unavailable.
* other The status of code.

### vscode.install

Install VS Code from the Microsoft repository or Homebrew.

On Ubuntu, a version is accepted only when the installed C library can run it,
and an omitted version selects the newest such build.

#### Example

```bash
vscode.install
code --version
```

#### Arguments

* **$1** (string): Optional version from vscode.versions; on macOS only the current version. Defaults to the newest runnable one.

#### Exit codes

* **0**: VS Code is installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable or cannot run here.
* **74**: The repository or its key could not be downloaded.
* other The status of the package manager.

