# ffmpeg

ffmpeg installation.

## Overview

Install ffmpeg with Homebrew on macOS.

## Index

* [ffmpeg.install](#ffmpeginstall)

### ffmpeg.install

Install FFmpeg with Homebrew on macOS.

#### Example

```bash
ffmpeg.install
```

#### Arguments

* **$1** (string): Optional package version. Defaults to the package manager's current version.

#### Exit codes

* **0**: FFmpeg is installed.
* **64**: The argument count or version is invalid.
* **69**: The platform, version, or package manager is unavailable.
* other The status of the package manager.

