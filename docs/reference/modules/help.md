# help

Show the documentation of BashStock functions in the terminal.

## Overview

The documentation is read from the shdoc comment block above each function.

## Index

* [help.show](#helpshow)
* [help.location](#helplocation)
* [help.source](#helpsource)

### help.show

Show the documentation of a BashStock function, like Get-Help in PowerShell.

The help is read from the shdoc comment block above the function definition,
so it is the same text that docs/reference describes.

#### Example

```bash
help.show string.trim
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

### help.location

Write where a BashStock function is defined, as FILE:LINE.

Editors such as VS Code open the place with code -g, and the output also
tells which library file is loaded.

#### Example

```bash
help.location mac.setup
code -g "$(help.location mac.setup)"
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

### help.source

Show the source code of a BashStock function, with its documentation comment and location.

The code is read from the loaded library file, so it keeps the comments that
type and declare -f drop. The first line names the file and the line, as
help.location writes them. In Zsh, where each function only calls Bash, this
shows the code that Bash runs.

#### Example

```bash
help.source mac.setup
help.source mac.setup | less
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

