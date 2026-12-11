# python

Python execution, Python installation, and pipx.

## Overview

Run Python scripts with UTF-8 I/O, install Python 3, and manage pipx.

## Index

* [python.install](#pythoninstall)
* [python.pipx.versions](#pythonpipxversions)
* [python.pipx.install-package](#pythonpipxinstall-package)
* [python.pipx.register-path](#pythonpipxregister-path)
* [python.pipx.install](#pythonpipxinstall)

### python.install

Install Python 3 from the platform package manager.

#### Example

```bash
python.install
```

#### Arguments

* **$1** (string): Optional package version. Defaults to the current version.

#### Exit codes

* **0**: Python 3 is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform or package manager is unavailable.
* other The status of the package manager.

### python.pipx.versions

Write pipx versions available from the selected source.

The official source lists the PyPI releases that the installed Python 3
can run.

#### Example

```bash
python.pipx.versions official | tail -n 1
```

#### Arguments

* **$1** (string): Optional source: os (default) or official.

#### Exit codes

* **0**: The versions were written.
* **64**: The source is not os or official.
* **69**: Python 3 is missing for the official source.
* **74**: The PyPI index could not be downloaded or read.

#### Output on stdout

* pipx versions, one per line, oldest first.

### python.pipx.install-package

Install pipx from the selected package source.

The os source installs the package of the system package manager. The
official source installs the release from PyPI for the current user with
pip, as the pipx documentation describes for systems without a package.
Where PEP 668 forbids pip install --user, as on Ubuntu 23.04 and later, the
release goes into its own virtual environment under ~/.local/lib/pipx-official,
linked from ~/.local/bin/pipx.
A source that cannot provide pipx returns an error instead of switching to
the other source. On Ubuntu, python3-venv is installed with either source,
because pipx creates a virtual environment for every application.

#### Example

```bash
python.pipx.install-package
```

#### Arguments

* **$1** (string): Optional version from python.pipx.versions for the same source.
* **$2** (string): Optional source: os (default) or official.

#### Exit codes

* **0**: pipx is installed.
* **64**: The source is not os or official.
* **69**: The source cannot provide pipx, or the installed version differs.
* **74**: A pipx download or file operation failed.
* other The status of the package manager or pip.

#### Output on stderr

* A message when the source cannot provide pipx.

### python.pipx.register-path

Add the pipx application directory to PATH.

#### Example

```bash
python.pipx.register-path
```

_Function has no arguments._

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

### python.pipx.install

Install pipx and add its application directory to PATH.

#### Example

```bash
python.pipx.install
```

#### Arguments

* **$1** (string): Optional pipx version.
* **$2** (string): Optional package source (os or official).

#### Exit codes

* **0**: The operation succeeded.
* **64**: The arguments are invalid.
* **69**: The platform, dependency, or requested version is unavailable.
* other The status of the operation.

