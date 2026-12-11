# jdk

JDK installation and versions.

## Overview

The JDK is installed from the platform package source.

## Index

* [jdk.version.list](#jdkversionlist)
* [jdk.version.latest](#jdkversionlatest)
* [jdk.install](#jdkinstall)
* [jdk.install-package](#jdkinstall-package)
* [jdk.select](#jdkselect)
* [jdk.set-java-home](#jdkset-java-home)
* [jdk.register-path](#jdkregister-path)

### jdk.version.list

Write JDK feature release numbers available to the current platform.

#### Example

```bash
jdk.version.list
```

_Function has no arguments._

#### Exit codes

* **0**: The numbers were written.
* **64**: An argument was given.
* **69**: The platform is unsupported, or the package tool is missing.
* **74**: The package list could not be read.

#### Output on stdout

* JDK feature release numbers such as 17 and 21, one per line, oldest first.

### jdk.version.latest

Write the newest JDK feature release number available to the current platform.

#### Example

```bash
jdk.install "$(jdk.version.latest)"
```

_Function has no arguments._

#### Exit codes

* **0**: The number was written.
* **1**: No JDK is available.
* **64**: An argument was given.
* **69**: The platform is unsupported, or the package tool is missing.

#### Output on stdout

* The newest JDK feature release number.

### jdk.install

Install a JDK, select it as the default Java, and persist JAVA_HOME and PATH.

#### Example

```bash
jdk.install 21
java -version
```

#### Arguments

* **$1** (string): Optional feature release number such as 21. Defaults to jdk.version.latest.

#### Exit codes

* **0**: The JDK is installed and JAVA_HOME and PATH point to it.
* **64**: The version is not a number.
* **69**: The platform is unsupported, or the version is unavailable.
* **74**: java is missing from the selected JDK.
* other The status of the package manager or the alternatives tool.

### jdk.install-package

Install the OpenJDK package for a feature release.

#### Example

```bash
jdk.install-package 21
```

#### Arguments

* **$1** (string): Optional feature release, such as 21. Defaults to the latest one.

#### Exit codes

* **0**: The JDK package was installed.
* **64**: The arguments are invalid.
* **69**: A platform or release is unavailable.
* other The status of the package manager.

### jdk.select

Register an installed JDK on macOS or select the Java alternatives on Linux.

#### Example

```bash
jdk.select 21
```

#### Arguments

* **$1** (string): Installed JDK feature release.

#### Exit codes

* **0**: The JDK was registered or selected.
* **64**: The version is invalid.
* **69**: The platform or a required command is unavailable.
* **74**: The JDK was not found or could not be registered.
* other The status of the utilities that change the default Java.

### jdk.set-java-home

Set JAVA_HOME to an installed JDK in this shell and shell startup files.

#### Example

```bash
jdk.set-java-home 21
```

#### Arguments

* **$1** (string): Installed JDK feature release.

#### Exit codes

* **0**: JAVA_HOME was set.
* **64**: The version is invalid.
* **69**: The platform or a required command is unavailable.
* **74**: The JDK was not found.
* other The status of the file operation.

### jdk.register-path

Add an installed JDK's bin directory to this shell and shell startup files.

#### Example

```bash
jdk.register-path 21
```

#### Arguments

* **$1** (string): Installed JDK feature release.

#### Exit codes

* **0**: The JDK directory is on PATH.
* **64**: The version is invalid.
* **69**: The platform or a required command is unavailable.
* **74**: The JDK was not found.
* other The status of the file operation.

