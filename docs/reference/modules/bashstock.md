# bashstock

The installed BashStock library and the documentation of its functions.

## Overview

Functions update the installed library, report its loaded version, and show function documentation in the terminal.

## Index

* [bashstock.version](#bashstockversion)
* [bashstock.update](#bashstockupdate)
* [bashstock.help.show](#bashstockhelpshow)
* [bashstock.help.search](#bashstockhelpsearch)
* [bashstock.help.location](#bashstockhelplocation)
* [bashstock.help.source](#bashstockhelpsource)

### bashstock.version

Write the version of the loaded BashStock library.

The version is the release that installed the library, such as 0.6.0.

#### Example

```bash
bashstock.version
# 0.6.0
```

_Function has no arguments._

#### Exit codes

* **0**: The version was written.
* **64**: An argument was given.

#### Output on stdout

* The version.

### bashstock.update

Update an installer-managed copy of BashStock to the latest published release.

Run the official installer with the current installation settings. If the download
returns an invalid installer, retry the download up to twice. Open a
new terminal to load the updated functions and version.

#### Example

```bash
bashstock.update
```

_Function has no arguments._

#### Exit codes

* **0**: The installer completed.
* **64**: An argument was given.
* **65**: The downloaded response is still not a valid Bash installer after retries.
* **66**: The loaded library is outside the install directory for the current environment.
* **69**: A required command is unavailable.
* **74**: A temporary file could not be created.
* other The status of curl or the installer.

#### Output on stdout

* Confirmation when the update completes.

#### Output on stderr

* The reason the update failed.

### bashstock.help.show

Show the documentation of a BashStock function, like Get-Help in PowerShell.

The help is read from the shdoc comment block above the function definition,
so it is the same text that docs/reference describes.

#### Example

```bash
bashstock.help.show string.trim
```

#### Arguments

* **$1** (string): Name of a loaded function, such as string.trim.

#### Exit codes

* **0**: The help was written.
* **1**: No function has that name.
* **64**: The argument count is not one.
* **66**: The function has no documentation or its source file cannot be read.

#### Output on stdout

* The function name, description, arguments, options, outputs, exit codes, and example.

### bashstock.help.search

Search loaded public BashStock function names by extended regular expression.

Matching is case-sensitive and can match any part of a name. Omit the
expression to list all public function names. A leading -- ends options.

#### Example

```bash
bashstock.help.search '^docker\..*\.install$'
bashstock.help.search '\.(install|select)$'
```

#### Arguments

* **$1** (string): Optional Bash extended regular expression.

#### Exit codes

* **0**: At least one name matched.
* **1**: No name matched.
* **64**: The regular expression or argument count is invalid.
* **74**: A matching name could not be written.

#### Output on stdout

* Matching function names in name order, one per line.

### bashstock.help.location

Write where a BashStock function is defined, as FILE:LINE.

Editors such as VS Code open the place with code -g, and the output also
tells which library file is loaded.

#### Example

```bash
bashstock.help.location mac.setup
code -g "$(bashstock.help.location mac.setup)"
```

#### Arguments

* **$1** (string): Name of a loaded function, including internal ones such as _mac.preferences.apply.

#### Exit codes

* **0**: The location was written.
* **1**: No function has that name.
* **64**: The argument count is not one.
* **66**: The source file of the function cannot be found.

#### Output on stdout

* The source file and the line of the definition, separated by a colon.

### bashstock.help.source

Show the source code of a BashStock function, with its documentation comment and location.

The code is read from the loaded library file, so it keeps the comments that
type and declare -f drop. The first line names the file and the line, as
bashstock.help.location writes them. In Zsh, where each function only calls Bash, this
shows the code that Bash runs.

#### Example

```bash
bashstock.help.source mac.setup
bashstock.help.source mac.setup | less
```

#### Arguments

* **$1** (string): Name of a loaded function, including internal ones such as _mac.preferences.apply.

#### Exit codes

* **0**: The source was written.
* **1**: No function has that name.
* **64**: The argument count is not one.
* **66**: The source file of the function cannot be read.

#### Output on stdout

* A "# FILE:LINE" line, then the documentation comment and the definition.

