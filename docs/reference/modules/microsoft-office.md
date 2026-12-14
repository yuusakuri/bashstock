# microsoft-office

Microsoft Office installation on macOS.

## Overview

Install current Microsoft Office and Teams packages directly from Microsoft.

## Index

* [microsoft-office.install](#microsoft-officeinstall)

### microsoft-office.install

Install or update Microsoft Office and Teams on macOS.

With no argument, install Word, Excel, PowerPoint, Outlook, OneNote, and
Microsoft AutoUpdate from the Office suite package, followed by the current
standalone Teams package. The word argument installs only the Word package.
Close any apps you are updating before installing. Administrator access is
needed only to install the signed packages.

#### Example

```bash
microsoft-office.install
microsoft-office.install word
```

#### Arguments

* **$1** (string): Optional product selection. Use word for Word only.

#### Exit codes

* **0**: The selected packages were installed.
* **64**: The argument is invalid.
* **65**: A package did not have a trusted Microsoft installer signature.
* **69**: The system is not macOS or a required command is unavailable.
* **74**: The package could not be downloaded or saved.
* other The status of the macOS installer or administrator authentication.

