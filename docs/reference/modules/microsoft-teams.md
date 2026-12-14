# microsoft-teams

Microsoft Teams installation on macOS.

## Overview

Install the current standalone Microsoft Teams package directly from Microsoft.

## Index

* [microsoft-teams.install](#microsoft-teamsinstall)

### microsoft-teams.install

Install or update Microsoft Teams on macOS.

Close Teams before installing the current signed standalone package.

#### Example

```bash
microsoft-teams.install
```

_Function has no arguments._

#### Exit codes

* **0**: Microsoft Teams was installed.
* **64**: An argument was given.
* **65**: The package did not have a trusted Microsoft installer signature.
* **69**: The system is not macOS or a required command is unavailable.
* **74**: The package could not be downloaded or saved.
* other The status of the macOS installer or administrator authentication.

