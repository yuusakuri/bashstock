# graphviz

Graphviz installation.

## Overview

Graphviz is installed from the platform package source.

## Index

* [graphviz.install](#graphvizinstall)

### graphviz.install

Install Graphviz from the platform package manager.

#### Example

```bash
graphviz.install
dot -Tpng graph.dot -o graph.png
```

#### Arguments

* **$1** (string): Optional version. Defaults to the newest one.

#### Exit codes

* **0**: Graphviz is installed.
* **64**: The argument count is wrong.
* **69**: The platform is unsupported, or the version is unavailable.
* other The status of the package manager.

