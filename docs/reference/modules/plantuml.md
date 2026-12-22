# plantuml

PlantUML installation.

## Overview

PlantUML is installed from its releases.

## Index

* [plantuml.install](#plantumlinstall)

### plantuml.install

Install PlantUML from the platform package manager.

#### Example

```bash
plantuml.install
plantuml -tsvg diagram.puml
```

#### Arguments

* **$1** (string): Optional version. Defaults to the newest one.

#### Exit codes

* **0**: PlantUML is installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

