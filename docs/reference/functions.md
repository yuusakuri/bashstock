# 関数リファレンス

BashStockが公開する関数を名前空間ごとに示します。
各関数の引数、出力、終了状態、例は、名前空間のページと`bashstock.help.show 関数名`で確認できます。
このファイルと`modules/`は`scripts/docs`が`src/`のshdocコメントから生成します。直接編集しないでください。

関数名と入出力の規則は[ライブラリ仕様](../specifications/library.md)、名前付き引数とTab補完は[名前付き引数とTab補完の仕様](../specifications/named-arguments.md)で定義します。

`-as-root`で終わる関数は、通常権限と管理者権限のどちらで実行するかを呼び出し側が選べる操作です。
管理者権限を常に必要とする操作と、書き込み権限が不足した場合に昇格する操作は、関数名に`-as-root`を付けません。

## [`number`](modules/number.md)

| 関数 | 説明 |
|---|---|
| [`number.is-integer`](modules/number.md#numberis-integer) | Test whether a value is a signed or unsigned decimal integer. |
| [`number.is-decimal`](modules/number.md#numberis-decimal) | Test whether a value is a signed or unsigned decimal fraction. |
| [`number.is-number`](modules/number.md#numberis-number) | Test whether a value is a decimal integer or fraction. |

## [`string`](modules/string.md)

| 関数 | 説明 |
|---|---|
| [`string.trim`](modules/string.md#stringtrim) | Remove leading and trailing whitespace. |
| [`string.collapse-whitespace`](modules/string.md#stringcollapse-whitespace) | Trim whitespace and collapse each interior run to one ASCII space. |
| [`string.split`](modules/string.md#stringsplit) | Split a value by a non-empty literal delimiter and preserve empty fields. |
| [`string.lower`](modules/string.md#stringlower) | Convert ASCII uppercase letters to lowercase. |
| [`string.upper`](modules/string.md#stringupper) | Convert ASCII lowercase letters to uppercase. |
| [`string.swap-case`](modules/string.md#stringswap-case) | Swap the case of every ASCII letter. |
| [`string.lower-first`](modules/string.md#stringlower-first) | Convert the first ASCII letter to lowercase when applicable. |
| [`string.upper-first`](modules/string.md#stringupper-first) | Convert the first ASCII letter to uppercase when applicable. |
| [`string.strip-surrounding-quotes`](modules/string.md#stringstrip-surrounding-quotes) | Remove one matching pair of surrounding single or double quotes. |
| [`string.remove-all-matches`](modules/string.md#stringremove-all-matches) | Remove every substring that matches a Bash pattern. |
| [`string.remove-first-match`](modules/string.md#stringremove-first-match) | Remove the first substring that matches a Bash pattern. |
| [`string.remove-prefix`](modules/string.md#stringremove-prefix) | Remove the longest prefix that matches a Bash pattern. |
| [`string.remove-suffix`](modules/string.md#stringremove-suffix) | Remove the longest suffix that matches a Bash pattern. |
| [`string.encode-url`](modules/string.md#stringencode-url) | Percent-encode a UTF-8 string byte by byte. |
| [`string.decode-url`](modules/string.md#stringdecode-url) | Decode percent-encoded bytes without translating plus signs. |
| [`string.contains`](modules/string.md#stringcontains) | Test whether a value contains a literal substring. |
| [`string.starts-with`](modules/string.md#stringstarts-with) | Test whether a value starts with a literal prefix. |
| [`string.ends-with`](modules/string.md#stringends-with) | Test whether a value ends with a literal suffix. |
| [`string.join`](modules/string.md#stringjoin) | Join values with a literal delimiter. |
| [`string.byte-length`](modules/string.md#stringbyte-length) | Write the byte length of a value. |
| [`string.length`](modules/string.md#stringlength) | Write the character length of a value in a UTF-8 locale. |
| [`string.replace-first`](modules/string.md#stringreplace-first) | Replace the first substring that matches a Bash pattern. |
| [`string.replace-all`](modules/string.md#stringreplace-all) | Replace every substring that matches a Bash pattern. |
| [`string.replace-last`](modules/string.md#stringreplace-last) | Replace the rightmost non-empty substring that matches a Bash pattern. |
| [`string.require-non-empty`](modules/string.md#stringrequire-non-empty) | Require a named value to be non-empty. |
| [`string.require-empty`](modules/string.md#stringrequire-empty) | Require a named value to be empty. |
| [`string.require-allowed`](modules/string.md#stringrequire-allowed) | Require a named value to equal one of the allowed values. |
| [`string.slice`](modules/string.md#stringslice) | Write a validated character range from a UTF-8 string. |

## [`regex`](modules/regex.md)

| 関数 | 説明 |
|---|---|
| [`regex.is-match`](modules/regex.md#regexis-match) | Test a value against a Bash POSIX extended regular expression. |
| [`regex.capture-group`](modules/regex.md#regexcapture-group) | Write one capture group from a Bash POSIX extended regular expression. |
| [`regex.capture-groups`](modules/regex.md#regexcapture-groups) | Write all capture groups from a Bash POSIX extended regular expression. |

## [`array`](modules/array.md)

| 関数 | 説明 |
|---|---|
| [`array.contains`](modules/array.md#arraycontains) | Test whether the remaining arguments contain the expected value. |
| [`array.reverse`](modules/array.md#arrayreverse) | Write the arguments in reverse order, one value per line. |
| [`array.length`](modules/array.md#arraylength) | Write the number of arguments. |
| [`array.first`](modules/array.md#arrayfirst) | Write the first argument when one is available. |
| [`array.last`](modules/array.md#arraylast) | Write the last argument when one is available. |
| [`array.unique`](modules/array.md#arrayunique) | Write each distinct argument once in its original order. |
| [`array.prepend-to-each`](modules/array.md#arrayprepend-to-each) | Prefix every value and write one result per line. |

## [`arg`](modules/arg.md)

| 関数 | 説明 |
|---|---|
| [`arg.require-next`](modules/arg.md#argrequire-next) | Require a value to follow the current named argument. |
| [`arg.require`](modules/arg.md#argrequire) | Require a named argument to have a non-empty value. |
| [`arg.integer`](modules/arg.md#arginteger) | Require a named argument value to be a decimal integer. |
| [`arg.one-of`](modules/arg.md#argone-of) | Require a named argument value to match one candidate. |
| [`arg.unknown`](modules/arg.md#argunknown) | Report a named argument that no case branch recognized. |
| [`arg.completion.dispatch`](modules/arg.md#argcompletiondispatch) | Dispatch Tab completion to the target function's completion helper. |
| [`arg.completion.register-all`](modules/arg.md#argcompletionregister-all) | Register Tab completion for every function that has a completion helper. |

## [`bashstock`](modules/bashstock.md)

| 関数 | 説明 |
|---|---|
| [`bashstock.version`](modules/bashstock.md#bashstockversion) | Write the version of the loaded BashStock library. |
| [`bashstock.help.show`](modules/bashstock.md#bashstockhelpshow) | Show the documentation of a BashStock function, like Get-Help in PowerShell. |
| [`bashstock.help.location`](modules/bashstock.md#bashstockhelplocation) | Write where a BashStock function is defined, as FILE:LINE. |
| [`bashstock.help.source`](modules/bashstock.md#bashstockhelpsource) | Show the source code of a BashStock function, with its documentation comment and location. |

## [`system`](modules/system.md)

| 関数 | 説明 |
|---|---|
| [`system.operating-system`](modules/system.md#systemoperating-system) | Write the normalized operating-system family. |
| [`system.host-name`](modules/system.md#systemhost-name) | Write the current host name. |
| [`system.set-host-name`](modules/system.md#systemset-host-name) | Set the persistent device name and host name on macOS, Ubuntu, or Fedora. |
| [`system.kernel-name`](modules/system.md#systemkernel-name) | Write the kernel name. |
| [`system.distribution-name`](modules/system.md#systemdistribution-name) | Write the distribution name. |
| [`system.enable-sleep`](modules/system.md#systemenable-sleep) | Enable system sleep. |
| [`system.disable-sleep`](modules/system.md#systemdisable-sleep) | Disable system sleep. |
| [`system.disable-auto-lock`](modules/system.md#systemdisable-auto-lock) | Disable automatic screen locking for the current user. |
| [`system.enable-auto-lock`](modules/system.md#systemenable-auto-lock) | Enable automatic screen locking for the current user. |
| [`system.setup-host-name`](modules/system.md#systemsetup-host-name) | Set the device and host name during a setup, from an argument, HOST_NAME, or the terminal. |

## [`shell`](modules/shell.md)

| 関数 | 説明 |
|---|---|
| [`shell.is-function-defined`](modules/shell.md#shellis-function-defined) | Test whether a shell function is defined. |
| [`shell.editor.set-default`](modules/shell.md#shelleditorset-default) | Set the default editor of new Bash and Zsh sessions and the current process. |
| [`shell.completion.enable-ignore-case`](modules/shell.md#shellcompletionenable-ignore-case) | Make Bash and Zsh completion ignore letter case. |
| [`shell.zsh.enable-interactive-comments`](modules/shell.md#shellzshenable-interactive-comments) | Allow comments that start with # in interactive Zsh sessions. |
| [`shell.confirm`](modules/shell.md#shellconfirm) | Read and normalize a yes-or-no answer. |
| [`shell.read-line`](modules/shell.md#shellread-line) | Read one line and substitute a default only for empty input. |
| [`shell.confirm-or-cancel`](modules/shell.md#shellconfirm-or-cancel) | Read and normalize a yes, no, or cancel answer. |
| [`shell.choose-one`](modules/shell.md#shellchoose-one) | Display indexed choices and write the selected value. |
| [`shell.pause`](modules/shell.md#shellpause) | Wait for one line from the controlling terminal. |
| [`shell.command.exists`](modules/shell.md#shellcommandexists) | Test whether a command name resolves in the current environment. |
| [`shell.command.require`](modules/shell.md#shellcommandrequire) | Require a command name to resolve in the current environment. |
| [`shell.command.run-as-root`](modules/shell.md#shellcommandrun-as-root) | Run a command directly as root or through validated sudo access. |
| [`shell.shellcheck.install`](modules/shell.md#shellshellcheckinstall) | Install ShellCheck with Homebrew on macOS. |
| [`shell.shfmt.install`](modules/shell.md#shellshfmtinstall) | Install shfmt with Homebrew on macOS. |

## [`terminal`](modules/terminal.md)

| 関数 | 説明 |
|---|---|
| [`terminal.is-available`](modules/terminal.md#terminalis-available) | Test whether the controlling terminal is readable and writable. |
| [`terminal.open`](modules/terminal.md#terminalopen) | Open a new window of the desktop's default terminal application. |

## [`path`](modules/path.md)

| 関数 | 説明 |
|---|---|
| [`path.directory-name`](modules/path.md#pathdirectory-name) | Write the lexical directory portion of a path. |
| [`path.base-name`](modules/path.md#pathbase-name) | Write the final component of a path with an optional suffix removed. |
| [`path.is-directory`](modules/path.md#pathis-directory) | Test whether a path names a directory. |
| [`path.is-empty-directory`](modules/path.md#pathis-empty-directory) | Test whether a path names an empty directory. |
| [`path.is-executable`](modules/path.md#pathis-executable) | Test whether the current user may execute a path. |
| [`path.is-executable-file`](modules/path.md#pathis-executable-file) | Test whether a path names an executable regular file. |
| [`path.is-regular-file`](modules/path.md#pathis-regular-file) | Test whether a path names a regular file. |
| [`path.is-symbolic-link`](modules/path.md#pathis-symbolic-link) | Test whether a path names a symbolic link. |
| [`path.is-readable`](modules/path.md#pathis-readable) | Test whether the current user may read a path. |
| [`path.is-writable`](modules/path.md#pathis-writable) | Test whether the current user may write a path. |
| [`path.mode`](modules/path.md#pathmode) | Write a path's permission mode as an octal number. |
| [`path.extension`](modules/path.md#pathextension) | Write the extension of the final path component. |
| [`path.normalize`](modules/path.md#pathnormalize) | Normalize a path lexically without accessing the file system. |
| [`path.relative`](modules/path.md#pathrelative) | Write the lexical relative path from one path to another. |
| [`path.config-home`](modules/path.md#pathconfig-home) | Write the absolute configuration-home directory. |
| [`path.change-owner-recursively`](modules/path.md#pathchange-owner-recursively) | Change directory ownership recursively through the root helper. |
| [`path.find`](modules/path.md#pathfind) | Write the paths below a directory that match a case-insensitive Bash ERE, separated by NUL. |
| [`path.fd.install`](modules/path.md#pathfdinstall) | Install fd with Homebrew on macOS. |

## [`time`](modules/time.md)

| 関数 | 説明 |
|---|---|
| [`time.monotonic-milliseconds`](modules/time.md#timemonotonic-milliseconds) | Write monotonic milliseconds that exclude suspended time. |
| [`time.boot-time-milliseconds`](modules/time.md#timeboot-time-milliseconds) | Write milliseconds since boot including suspended time. |
| [`time.unix-milliseconds`](modules/time.md#timeunix-milliseconds) | Write Unix-epoch milliseconds. |
| [`time.unix-seconds`](modules/time.md#timeunix-seconds) | Write Unix-epoch seconds rounded down. |
| [`time.unix-days`](modules/time.md#timeunix-days) | Write Unix-epoch days rounded down. |
| [`time.utc-date-time-milliseconds-extended`](modules/time.md#timeutc-date-time-milliseconds-extended) | Write the current UTC date and time in ISO 8601 extended format with milliseconds. |
| [`time.utc-date-time-seconds-extended`](modules/time.md#timeutc-date-time-seconds-extended) | Write the current UTC date and time in ISO 8601 extended format with seconds. |
| [`time.utc-date-extended`](modules/time.md#timeutc-date-extended) | Write the current UTC date in ISO 8601 extended format. |
| [`time.local-date-time-milliseconds-extended`](modules/time.md#timelocal-date-time-milliseconds-extended) | Write the current local date and time in ISO 8601 extended format with milliseconds and an offset. |
| [`time.local-date-time-seconds-extended`](modules/time.md#timelocal-date-time-seconds-extended) | Write the current local date and time in ISO 8601 extended format with seconds and an offset. |
| [`time.local-date-extended`](modules/time.md#timelocal-date-extended) | Write the current local date in ISO 8601 extended format. |
| [`time.local-date-time-seconds-basic`](modules/time.md#timelocal-date-time-seconds-basic) | Write the current local date and time in ISO 8601 basic format with seconds. |
| [`time.sleep-hours`](modules/time.md#timesleep-hours) | Sleep for a non-negative integer number of hours. |
| [`time.posix-timezone`](modules/time.md#timeposix-timezone) | Write the POSIX TZ string for a UTC offset. |
| [`time.status-continuous`](modules/time.md#timestatus-continuous) | Write the elapsed time since boot and the local time every three seconds until stopped. |

## [`log`](modules/log.md)

| 関数 | 説明 |
|---|---|
| [`log.info`](modules/log.md#loginfo) | Write an informational log message. |
| [`log.warn`](modules/log.md#logwarn) | Write a warning log message. |
| [`log.error`](modules/log.md#logerror) | Write an error log message without exiting. |

## [`json`](modules/json.md)

| 関数 | 説明 |
|---|---|
| [`json.require-present`](modules/json.md#jsonrequire-present) | Require a named JSON-derived value to be neither empty nor null. |

## [`option`](modules/option.md)

| 関数 | 説明 |
|---|---|
| [`option.require-single`](modules/option.md#optionrequire-single) | Require exactly one named option value to be non-empty. |

## [`file`](modules/file.md)

| 関数 | 説明 |
|---|---|
| [`file.ensure-exists`](modules/file.md#fileensure-exists) | Create an empty regular file when it does not exist. |
| [`file.contains-match`](modules/file.md#filecontains-match) | Test whether any file line matches a Python regular expression. |
| [`file.replace-matches`](modules/file.md#filereplace-matches) | Replace Python regular-expression matches on each file line, with group references. |
| [`file.verify-sha256`](modules/file.md#fileverify-sha256) | Test a file against an expected SHA-256 digest. |
| [`file.append-text`](modules/file.md#fileappend-text) | Append text without conversion, elevating only when permissions require it. |
| [`file.replace-text`](modules/file.md#filereplace-text) | Replace the first Bash ERE match on every file line. |
| [`file.replace-all-text`](modules/file.md#filereplace-all-text) | Replace every nonempty Bash ERE match on every file line. |
| [`file.replace-text-in-files`](modules/file.md#filereplace-text-in-files) | Replace line matches across multiple files. |
| [`file.replace-all-text-in-files`](modules/file.md#filereplace-all-text-in-files) | Replace every line match across multiple files. |
| [`file.replace-text-or-append`](modules/file.md#filereplace-text-or-append) | Replace every line match or append one line when no match exists. |
| [`file.replace-or-append-text`](modules/file.md#filereplace-or-append-text) | Replace matching text or append it using the established API name. |
| [`file.append-text-as-root`](modules/file.md#fileappend-text-as-root) | Append text through the root execution dispatcher. |
| [`file.replace-text-as-root`](modules/file.md#filereplace-text-as-root) | Replace the first expression match through the root execution dispatcher. |
| [`file.replace-all-text-as-root`](modules/file.md#filereplace-all-text-as-root) | Replace every expression match through the root execution dispatcher. |
| [`file.replace-text-in-files-as-root`](modules/file.md#filereplace-text-in-files-as-root) | Replace expression matches in files through the root execution dispatcher. |
| [`file.replace-all-text-in-files-as-root`](modules/file.md#filereplace-all-text-in-files-as-root) | Replace all expression matches in files through the root execution dispatcher. |
| [`file.replace-or-append-text-as-root`](modules/file.md#filereplace-or-append-text-as-root) | Replace matching text or append it through the root execution dispatcher. |
| [`file.write-text`](modules/file.md#filewrite-text) | Write text to a regular file using an atomic replacement. |
| [`file.find-by-content`](modules/file.md#filefind-by-content) | Write the regular files below a directory whose content matches an ERE, separated by NUL. |
| [`file.latest-by-name`](modules/file.md#filelatest-by-name) | Write the most recently modified regular file whose base name matches a Bash ERE. |
| [`file.edit`](modules/file.md#fileedit) | Open an editor for a file, using sudoedit only when required. |
| [`file.release`](modules/file.md#filerelease) | Release a file held by other processes. |
| [`file.tree-with-contents`](modules/file.md#filetree-with-contents) | Write the directories and text files below a path, with the contents of each text file. |
| [`file.modified-time-unix-seconds`](modules/file.md#filemodified-time-unix-seconds) | Write the last modification time of a file as Unix seconds. |
| [`file.ripgrep.install`](modules/file.md#fileripgrepinstall) | Install ripgrep with Homebrew on macOS. |

## [`adobe-acrobat-reader`](modules/adobe-acrobat-reader.md)

| 関数 | 説明 |
|---|---|
| [`adobe-acrobat-reader.install`](modules/adobe-acrobat-reader.md#adobe-acrobat-readerinstall) | Install Adobe Acrobat Reader with Homebrew on macOS. |

## [`android`](modules/android.md)

| 関数 | 説明 |
|---|---|
| [`android.sdk.directory`](modules/android.md#androidsdkdirectory) | Write the SDK directory selected by Android Studio or the caller. |
| [`android.cli.install`](modules/android.md#androidcliinstall) | Install the official Android CLI without replacing a working copy on failure. |
| [`android.sdk.install`](modules/android.md#androidsdkinstall) | Create and configure the selected SDK directory and Android CLI. |
| [`android.platform-tools.install`](modules/android.md#androidplatform-toolsinstall) | Install Android Platform Tools and add adb and fastboot to PATH. |
| [`android.sdk-platform.install`](modules/android.md#androidsdk-platforminstall) | Install an Android SDK Platform and verify its android.jar file. |
| [`android.build-tools.install`](modules/android.md#androidbuild-toolsinstall) | Install one stable Build Tools version and add its executables to PATH. |
| [`android.emulator.install`](modules/android.md#androidemulatorinstall) | Install the Android Emulator into the selected SDK. |
| [`android.command-line-tools.install`](modules/android.md#androidcommand-line-toolsinstall) | Install SDK Command-line Tools and verify sdkmanager and avdmanager. |
| [`android.avd.list`](modules/android.md#androidavdlist) | List AVD names in the selected Android SDK environment. |
| [`android.avd.profiles`](modules/android.md#androidavdprofiles) | List hardware profiles available to avdmanager. |
| [`android.system-images.versions`](modules/android.md#androidsystem-imagesversions) | List stable system images as API, tag, ABI, and revision values. |
| [`android.avd.create`](modules/android.md#androidavdcreate) | Create one AVD from a stable Google APIs image without starting it. |
| [`android.avd.port.available`](modules/android.md#androidavdportavailable) | Report whether an even emulator console port and its ADB port are both free. |
| [`android.avd.port.first`](modules/android.md#androidavdportfirst) | Write the first free emulator console port. |
| [`android.avd.start`](modules/android.md#androidavdstart) | Start one AVD and wait for Android to finish booting. |
| [`android.avd.stop`](modules/android.md#androidavdstop) | Stop the named AVD, or the only running AVD when no name is given. |
| [`android.avd.delete`](modules/android.md#androidavddelete) | Delete one named AVD without changing other AVDs. |
| [`android.build-tools.versions`](modules/android.md#androidbuild-toolsversions) | Write available stable Android Build Tools versions in ascending order. |
| [`android.build-tools.latest-version`](modules/android.md#androidbuild-toolslatest-version) | Write the newest available stable Android Build Tools version. |
| [`android.device.wait`](modules/android.md#androiddevicewait) | Wait for an ADB device to connect, optionally selected with --serial. |
| [`android.device.pull`](modules/android.md#androiddevicepull) | Copy files from an ADB device to the host. |
| [`android.device.push`](modules/android.md#androiddevicepush) | Copy files from the host to an ADB device. |
| [`android.logcat.clear`](modules/android.md#androidlogcatclear) | Clear the selected device log buffers. |
| [`android.logcat.once`](modules/android.md#androidlogcatonce) | Write the selected device log buffers once. |
| [`android.logcat.continuous`](modules/android.md#androidlogcatcontinuous) | Stream logs from the selected device. |
| [`android.device.reboot`](modules/android.md#androiddevicereboot) | Reboot the selected device. |
| [`android.device.first`](modules/android.md#androiddevicefirst) | Write the first connected ADB device serial. |
| [`android.device.list`](modules/android.md#androiddevicelist) | List connected ADB device serials. |
| [`android.device.wait-for-path`](modules/android.md#androiddevicewait-for-path) | Wait up to TIMEOUT_SECONDS for a path on the device; return 75 on timeout. |
| [`android.device.screen.capture-once`](modules/android.md#androiddevicescreencapture-once) | Save one screenshot atomically and print its path. |
| [`android.device.select-and-pull`](modules/android.md#androiddeviceselect-and-pull) | Select one requested device path and pull it to the host. |
| [`android.device.bootloader.enter`](modules/android.md#androiddevicebootloaderenter) | Reboot the selected device into its bootloader. |
| [`android.device.bootloader.unlock`](modules/android.md#androiddevicebootloaderunlock) | Request bootloader unlocking and wait for the device to reconnect. |
| [`android.device.verity.disable`](modules/android.md#androiddeviceveritydisable) | Disable dm-verity on a rooted device, reboot it, and wait until ADB reconnects. |
| [`android.device.partition.remount`](modules/android.md#androiddevicepartitionremount) | Make the system partitions of a rooted device writable. |
| [`android.device.build.fingerprint`](modules/android.md#androiddevicebuildfingerprint) | Write the selected device build fingerprint. |
| [`android.device.build.date`](modules/android.md#androiddevicebuilddate) | Write the selected device build timestamp as Unix seconds. |
| [`android.device.slot.suffix`](modules/android.md#androiddeviceslotsuffix) | Write the selected device active slot suffix. |
| [`android.device.build.kernel-version`](modules/android.md#androiddevicebuildkernel-version) | Write the selected device kernel release. |
| [`android.device.screen.capture-continuous`](modules/android.md#androiddevicescreencapture-continuous) | Save repeated screenshots; MAX_COUNT of zero runs until interrupted. |
| [`android.device.partition.sha256`](modules/android.md#androiddevicepartitionsha256) | Write a device partition SHA-256 checksum. |
| [`android.wake.lock`](modules/android.md#androidwakelock) | Hold a kernel wake lock using a tag, defaulting to debug. |
| [`android.wake.unlock`](modules/android.md#androidwakeunlock) | Release a kernel wake lock using the same tag. |
| [`android.wake.list`](modules/android.md#androidwakelist) | Print active kernel wake locks. |
| [`android.device.set-default`](modules/android.md#androiddeviceset-default) | Set the default ADB device for later calls in the current shell by exporting ANDROID_SERIAL. |
| [`android.adb-server.start`](modules/android.md#androidadb-serverstart) | Start the host ADB server. |
| [`android.adb-server.stop`](modules/android.md#androidadb-serverstop) | Stop the host ADB server. |
| [`android.adb-server.restart`](modules/android.md#androidadb-serverrestart) | Stop and then start the host ADB server. |
| [`android.studio.install`](modules/android.md#androidstudioinstall) | Install Android Studio with Homebrew on macOS. |

## [`antigravity`](modules/antigravity.md)

| 関数 | 説明 |
|---|---|
| [`antigravity.install`](modules/antigravity.md#antigravityinstall) | Install Antigravity with Homebrew on macOS. |
| [`antigravity.ide.install`](modules/antigravity.md#antigravityideinstall) | Install Antigravity IDE with Homebrew on macOS. |

## [`archive`](modules/archive.md)

| 関数 | 説明 |
|---|---|
| [`archive.verify`](modules/archive.md#archiveverify) | Verify all recognized archives below a path. |
| [`archive.remove-broken`](modules/archive.md#archiveremove-broken) | Remove archives that fail verification. |
| [`archive.extract-file`](modules/archive.md#archiveextract-file) | Extract one archive or decompress one compressed file. |
| [`archive.compress-tar-gzip`](modules/archive.md#archivecompress-tar-gzip) | Compress paths into a gzip-compressed tar archive. |
| [`archive.extract`](modules/archive.md#archiveextract) | Extract one archive, or every recognized archive below a directory, next to itself. |

## [`asciidoc`](modules/asciidoc.md)

| 関数 | 説明 |
|---|---|
| [`asciidoc.html`](modules/asciidoc.md#asciidochtml) | Convert AsciiDoc to HTML with diagram support. |

## [`aws`](modules/aws.md)

| 関数 | 説明 |
|---|---|
| [`aws.is-ec2-instance`](modules/aws.md#awsis-ec2-instance) | Test whether IMDSv2 is available for the current instance. |
| [`aws.instance-metadata`](modules/aws.md#awsinstance-metadata) | Write one validated EC2 instance metadata value. |
| [`aws.instance-id`](modules/aws.md#awsinstance-id) | Write the current EC2 instance identifier. |
| [`aws.instance-region`](modules/aws.md#awsinstance-region) | Write the current EC2 instance region. |
| [`aws.instance-availability-zone`](modules/aws.md#awsinstance-availability-zone) | Write the current EC2 instance availability zone. |
| [`aws.instance-private-ip`](modules/aws.md#awsinstance-private-ip) | Write the current EC2 instance private IPv4 address. |
| [`aws.instance-tags`](modules/aws.md#awsinstance-tags) | Write all tags for one EC2 instance. |
| [`aws.instance-tag`](modules/aws.md#awsinstance-tag) | Write one EC2 instance tag value. |
| [`aws.wait-for-instance-tag`](modules/aws.md#awswait-for-instance-tag) | Wait for one EC2 instance tag to become available. |
| [`aws.instances-with-tag`](modules/aws.md#awsinstances-with-tag) | Write EC2 instances that have a requested tag. |
| [`aws.auto-scaling-group`](modules/aws.md#awsauto-scaling-group) | Write the Auto Scaling group that contains an EC2 instance. |
| [`aws.instances-in-auto-scaling-group`](modules/aws.md#awsinstances-in-auto-scaling-group) | Write running or pending instances in an Auto Scaling group. |
| [`aws.auto-scaling-group-name`](modules/aws.md#awsauto-scaling-group-name) | Write the current instance's Auto Scaling group name. |
| [`aws.auto-scaling-group-size`](modules/aws.md#awsauto-scaling-group-size) | Write the desired capacity of an Auto Scaling group. |
| [`aws.vpn-client.log.files`](modules/aws.md#awsvpn-clientlogfiles) | Write AWS VPN Client log files as NUL-separated paths. |
| [`aws.vpn-client.log.clear`](modules/aws.md#awsvpn-clientlogclear) | Remove regular log files below the AWS VPN Client log directory. |
| [`aws.vpn-client.log.open`](modules/aws.md#awsvpn-clientlogopen) | Open log files with an editor command, passing each path as one argument. |

## [`brave`](modules/brave.md)

| 関数 | 説明 |
|---|---|
| [`brave.versions`](modules/brave.md#braveversions) | Write Brave versions available to the current platform. |
| [`brave.install`](modules/brave.md#braveinstall) | Install Brave from its official repository or Homebrew. |

## [`chatgpt`](modules/chatgpt.md)

| 関数 | 説明 |
|---|---|
| [`chatgpt.configure-wayland-launchers`](modules/chatgpt.md#chatgptconfigure-wayland-launchers) | Configure ChatGPT desktop launchers to use native Wayland. |
| [`chatgpt.install`](modules/chatgpt.md#chatgptinstall) | Install the newest ChatGPT desktop app, which also runs Codex. |

## [`chrome`](modules/chrome.md)

| 関数 | 説明 |
|---|---|
| [`chrome.profile.export-bookmarks`](modules/chrome.md#chromeprofileexport-bookmarks) | Export a Chrome profile's Bookmarks file. |
| [`chrome.profile.export-preferences`](modules/chrome.md#chromeprofileexport-preferences) | Export a Chrome profile's Preferences file. |
| [`chrome.profile.email`](modules/chrome.md#chromeprofileemail) | Write the first known email address from a Chrome profile. |
| [`chrome.profile.find-by-email`](modules/chrome.md#chromeprofilefind-by-email) | Find Chrome profiles whose known email matches literally. |
| [`chrome.profile.export-user-data-by-email`](modules/chrome.md#chromeprofileexport-user-data-by-email) | Export Chrome Preferences and Bookmarks for profiles whose email matches literally. |
| [`chrome.versions`](modules/chrome.md#chromeversions) | Write Google Chrome versions available to the current platform. |
| [`chrome.install`](modules/chrome.md#chromeinstall) | Install Google Chrome from the Google repository or Homebrew. |

## [`chromium`](modules/chromium.md)

| 関数 | 説明 |
|---|---|
| [`chromium.install`](modules/chromium.md#chromiuminstall) | Install the Chromium web browser. |

## [`claude-code`](modules/claude-code.md)

| 関数 | 説明 |
|---|---|
| [`claude-code.install`](modules/claude-code.md#claude-codeinstall) | Install the newest Claude Code CLI. |

## [`claude-desktop`](modules/claude-desktop.md)

| 関数 | 説明 |
|---|---|
| [`claude-desktop.install`](modules/claude-desktop.md#claude-desktopinstall) | Install the newest Claude Desktop, the app that also runs Claude Code sessions. |

## [`codex`](modules/codex.md)

| 関数 | 説明 |
|---|---|
| [`codex.install`](modules/codex.md#codexinstall) | Install the newest OpenAI Codex CLI. |

## [`device-tree`](modules/device-tree.md)

| 関数 | 説明 |
|---|---|
| [`device-tree.node.list`](modules/device-tree.md#device-treenodelist) | Write the node paths of the Linux device tree. |

## [`dir`](modules/dir.md)

| 関数 | 説明 |
|---|---|
| [`dir.diff`](modules/dir.md#dirdiff) | Run diff for two directories. |
| [`dir.merge`](modules/dir.md#dirmerge) | Merge every entry of SOURCE into DESTINATION by moving it, then remove SOURCE. |
| [`dir.create-with-date-time`](modules/dir.md#dircreate-with-date-time) | Create a directory named with the local date and time and write its path. |
| [`dir.clear`](modules/dir.md#dirclear) | Remove every entry of a directory, including hidden ones, and keep the directory. |
| [`dir.tree.install`](modules/dir.md#dirtreeinstall) | Install tree with Homebrew on macOS. |
| [`dir.ensure-exists`](modules/dir.md#dirensure-exists) | Create a directory and any missing parent directories. |

## [`discord`](modules/discord.md)

| 関数 | 説明 |
|---|---|
| [`discord.install`](modules/discord.md#discordinstall) | Install the newest Discord desktop app. |

## [`display`](modules/display.md)

| 関数 | 説明 |
|---|---|
| [`display.set-mode`](modules/display.md#displayset-mode) | Mirror all displays or extend the desktop across them. |

## [`docker`](modules/docker.md)

| 関数 | 説明 |
|---|---|
| [`docker.container.list-running`](modules/docker.md#dockercontainerlist-running) | List running Docker containers. |
| [`docker.container.list`](modules/docker.md#dockercontainerlist) | List Docker containers. |
| [`docker.container.pull`](modules/docker.md#dockercontainerpull) | Copy files between a Docker container and the host. |
| [`docker.container.push`](modules/docker.md#dockercontainerpush) | Copy a host path into a container. |
| [`docker.container.shell`](modules/docker.md#dockercontainershell) | Run an interactive shell or a command in a container. |
| [`docker.container.logs`](modules/docker.md#dockercontainerlogs) | Follow the log of a container. |
| [`docker.container.stop`](modules/docker.md#dockercontainerstop) | Stop a container. |
| [`docker.container.start`](modules/docker.md#dockercontainerstart) | Start a container. |
| [`docker.container.stop-all`](modules/docker.md#dockercontainerstop-all) | Stop every running container; having none is a success. |
| [`docker.container.remove-all`](modules/docker.md#dockercontainerremove-all) | Remove every container, running or not. |
| [`docker.volume.remove-all`](modules/docker.md#dockervolumeremove-all) | Remove every Docker volume. |
| [`docker.remove-all`](modules/docker.md#dockerremove-all) | Remove every container and then every volume, stopping at the first failure. |
| [`docker.login-artifactory`](modules/docker.md#dockerlogin-artifactory) | Log in to an Artifactory Docker registry using a token on standard input. |
| [`docker.versions`](modules/docker.md#dockerversions) | Write Docker Engine or Docker CLI versions available to the current platform. |
| [`docker.install`](modules/docker.md#dockerinstall) | Install the Docker CLI, and Docker Engine on Linux. |
| [`docker.cli.plugins.register`](modules/docker.md#dockerclipluginsregister) | Link the Homebrew Compose and Buildx plugins in the Docker CLI directory. |
| [`docker.colima.versions`](modules/docker.md#dockercolimaversions) | Write Colima versions available from Homebrew. |
| [`docker.colima.install`](modules/docker.md#dockercolimainstall) | Install Colima with Homebrew on macOS and start it. |
| [`docker.colima.start`](modules/docker.md#dockercolimastart) | Start Colima on a Mac that supports virtualization. |
| [`docker.rancher-desktop.versions`](modules/docker.md#dockerrancher-desktopversions) | Write Rancher Desktop versions available to the current platform. |
| [`docker.rancher-desktop.install`](modules/docker.md#dockerrancher-desktopinstall) | Install Rancher Desktop and start it. |
| [`docker.rancher-desktop.install-package`](modules/docker.md#dockerrancher-desktopinstall-package) | Install the Rancher Desktop package. |
| [`docker.rancher-desktop.start`](modules/docker.md#dockerrancher-desktopstart) | Start Rancher Desktop for the current user. |
| [`docker.rancher-desktop.allow-kvm`](modules/docker.md#dockerrancher-desktopallow-kvm) | Let the current Linux user access the KVM device after logging in again. |
| [`docker.colima.install-package`](modules/docker.md#dockercolimainstall-package) | Install Colima with Homebrew. |
| [`docker.cli.install`](modules/docker.md#dockercliinstall) | Install the Docker CLI with Homebrew. |
| [`docker.cli.credential-helper.install`](modules/docker.md#dockerclicredential-helperinstall) | Install the Docker credential helper with Homebrew. |
| [`docker.cli.plugins.install`](modules/docker.md#dockerclipluginsinstall) | Install the Docker Compose and Buildx CLI plugins with Homebrew. |

## [`dropbox`](modules/dropbox.md)

| 関数 | 説明 |
|---|---|
| [`dropbox.install`](modules/dropbox.md#dropboxinstall) | Install Dropbox with Homebrew on macOS. |

## [`electron`](modules/electron.md)

| 関数 | 説明 |
|---|---|
| [`electron.wayland.enable`](modules/electron.md#electronwaylandenable) | Prefer native Wayland rendering for Electron applications in a Wayland session. |
| [`electron.wayland.disable`](modules/electron.md#electronwaylanddisable) | Remove BashStock's native Wayland preference for Electron applications. |

## [`env`](modules/env.md)

| 関数 | 説明 |
|---|---|
| [`env.dotenv.import`](modules/env.md#envdotenvimport) | Import the variables of a dotenv file into the current process. |
| [`env.set-variable`](modules/env.md#envset-variable) | Set an environment variable for the current shell. |
| [`env.add-path`](modules/env.md#envadd-path) | Add a directory to PATH without creating duplicates. |
| [`env.dotenv.register`](modules/env.md#envdotenvregister) | Load a dotenv file in every new Bash and Zsh session. |

## [`fedora`](modules/fedora.md)

| 関数 | 説明 |
|---|---|
| [`fedora.setup`](modules/fedora.md#fedorasetup) | Apply the common Fedora user configuration, stopping at the first failure. |
| [`fedora.setup-external`](modules/fedora.md#fedorasetup-external) | Install GnuPG, GitHub CLI, and Git Credential Manager on Fedora when they are missing, then Wireshark, the Samba client, and Chromium. |

## [`ffmpeg`](modules/ffmpeg.md)

| 関数 | 説明 |
|---|---|
| [`ffmpeg.install`](modules/ffmpeg.md#ffmpeginstall) | Install FFmpeg with Homebrew on macOS. |

## [`firefox`](modules/firefox.md)

| 関数 | 説明 |
|---|---|
| [`firefox.install`](modules/firefox.md#firefoxinstall) | Install Firefox with Homebrew on macOS. |

## [`flutter`](modules/flutter.md)

| 関数 | 説明 |
|---|---|
| [`flutter.run-chrome-release`](modules/flutter.md#flutterrun-chrome-release) | Run a Flutter project in Chrome in release mode. |
| [`flutter.run-linux-release`](modules/flutter.md#flutterrun-linux-release) | Run a Flutter project as a Linux desktop application in release mode. |
| [`flutter.test`](modules/flutter.md#fluttertest) | Run the Flutter tests of a project with optional flutter test arguments. |
| [`flutter.coverage`](modules/flutter.md#fluttercoverage) | Run the Flutter tests with coverage and write the LCOV HTML report. |
| [`flutter.use-version`](modules/flutter.md#flutteruse-version) | Keep Flutter SDK changes in a retrievable stash and switch versions. |
| [`flutter.versions`](modules/flutter.md#flutterversions) | Write stable Flutter SDK versions for the current platform. |
| [`flutter.dependencies.install`](modules/flutter.md#flutterdependenciesinstall) | Install packages required to build Flutter applications. |
| [`flutter.install`](modules/flutter.md#flutterinstall) | Install dependencies and select a stable Flutter SDK version. |

## [`gdb`](modules/gdb.md)

| 関数 | 説明 |
|---|---|
| [`gdb.attach-pid`](modules/gdb.md#gdbattach-pid) | Attach GDB in batch mode to a process and write the backtrace of every thread. |
| [`gdb.server.start`](modules/gdb.md#gdbserverstart) | Start COMMAND with its arguments under gdbserver listening on PORT. |
| [`gdb.connect`](modules/gdb.md#gdbconnect) | Load ELF in GDB and connect to the GDB server at HOST and PORT. |
| [`gdb.run-until`](modules/gdb.md#gdbrun-until) | Run ELF in GDB with optional program arguments and stop at SYMBOL. |
| [`gdb.core.open`](modules/gdb.md#gdbcoreopen) | Open ELF and a core dump in GDB. |
| [`gdb.attach-by-name`](modules/gdb.md#gdbattach-by-name) | Attach GDB to the first process whose executable name is NAME. |

## [`gh`](modules/gh.md)

| 関数 | 説明 |
|---|---|
| [`gh.install`](modules/gh.md#ghinstall) | Install GitHub CLI with Homebrew or its official Ubuntu or Fedora repository. |

## [`gimp`](modules/gimp.md)

| 関数 | 説明 |
|---|---|
| [`gimp.versions`](modules/gimp.md#gimpversions) | Write GIMP versions available to the current platform. |
| [`gimp.install`](modules/gimp.md#gimpinstall) | Install GIMP, and on Linux the G'MIC plugin from the selected source. |
| [`gimp.gmic.versions`](modules/gimp.md#gimpgmicversions) | Write G'MIC GIMP plugin versions available from the selected source. |
| [`gimp.gmic.install`](modules/gimp.md#gimpgmicinstall) | Install the G'MIC GIMP plugin. |

## [`git`](modules/git.md)

| 関数 | 説明 |
|---|---|
| [`git.commit.edit-via-rebase`](modules/git.md#gitcommitedit-via-rebase) | Start an interactive rebase that stops at one non-merge commit for editing. |
| [`git.clone-shallow`](modules/git.md#gitclone-shallow) | Clone a repository with depth one. |
| [`git.rebase-abort`](modules/git.md#gitrebase-abort) | Abort an in-progress rebase. |
| [`git.rebase-continue`](modules/git.md#gitrebase-continue) | Continue an in-progress rebase. |
| [`git.commit.amend`](modules/git.md#gitcommitamend) | Amend the last commit without changing its message. |
| [`git.commit.create`](modules/git.md#gitcommitcreate) | Create a commit with a message. |
| [`git.commit.uncommit`](modules/git.md#gitcommituncommit) | Remove the last commit while keeping its changes staged. |
| [`git.branch.current`](modules/git.md#gitbranchcurrent) | Write the current branch name. |
| [`git.branch.create`](modules/git.md#gitbranchcreate) | Create a branch at a starting revision. |
| [`git.branch.list`](modules/git.md#gitbranchlist) | List local and remote-tracking branches. |
| [`git.diff.files`](modules/git.md#gitdifffiles) | Show file names changed between two revisions. |
| [`git.diff.patch`](modules/git.md#gitdiffpatch) | Show a patch between two revisions. |
| [`git.diff.uncommitted-patch`](modules/git.md#gitdiffuncommitted-patch) | Show the patch for uncommitted tracked changes. |
| [`git.diff.uncommitted-files`](modules/git.md#gitdiffuncommitted-files) | Show file names changed by uncommitted tracked changes. |
| [`git.diff.latest-patch`](modules/git.md#gitdifflatest-patch) | Show the patch introduced by the latest commit. |
| [`git.diff.latest-files`](modules/git.md#gitdifflatest-files) | Show file names changed by the latest commit. |
| [`git.commit.patch`](modules/git.md#gitcommitpatch) | Write the unified diff that one commit introduced. |
| [`git.commit.revert-without-commit`](modules/git.md#gitcommitrevert-without-commit) | Revert a commit without creating a commit. |
| [`git.commit.revert`](modules/git.md#gitcommitrevert) | Revert a commit and create the revert commit. |
| [`git.fetch`](modules/git.md#gitfetch) | Fetch one remote or all remotes. |
| [`git.fetch-unshallow`](modules/git.md#gitfetch-unshallow) | Convert a shallow clone into a complete history. |
| [`git.stash.patch`](modules/git.md#gitstashpatch) | Show a stash patch. |
| [`git.stash.push`](modules/git.md#gitstashpush) | Save tracked changes and untracked files in a new stash. |
| [`git.stash.pop`](modules/git.md#gitstashpop) | Apply and remove a stash. |
| [`git.stash.drop`](modules/git.md#gitstashdrop) | Delete a stash. |
| [`git.reset`](modules/git.md#gitreset) | Reset a working tree to a revision. |
| [`git.pull-rebase`](modules/git.md#gitpull-rebase) | Update a branch from a remote with rebase. |
| [`git.cherry-pick`](modules/git.md#gitcherry-pick) | Apply one commit, fetching it from a remote only when the repository lacks it. |
| [`git.cherry-pick-continue`](modules/git.md#gitcherry-pick-continue) | Continue an in-progress cherry-pick. |
| [`git.cherry-pick-abort`](modules/git.md#gitcherry-pick-abort) | Abort an in-progress cherry-pick. |
| [`git.push`](modules/git.md#gitpush) | Push a branch to a remote. |
| [`git.push.force-with-lease`](modules/git.md#gitpushforce-with-lease) | Push a branch without overwriting a remote update. |
| [`git.remote.delete-branch`](modules/git.md#gitremotedelete-branch) | Delete a branch on a remote. |
| [`git.submodule.update-all`](modules/git.md#gitsubmoduleupdate-all) | Update all submodules recursively. |
| [`git.commit.discard`](modules/git.md#gitcommitdiscard) | Discard all changes in a working tree. |
| [`git.reset-remote`](modules/git.md#gitreset-remote) | Hard reset the current branch to the branch with the same name on a remote. |
| [`git.pull-base-branch`](modules/git.md#gitpull-base-branch) | Pull the configured base branch with fast-forward-only semantics. |
| [`git.rebase-base-branch`](modules/git.md#gitrebase-base-branch) | Fetch a remote base branch, switch to the local branch, and rebase it onto the remote one. |
| [`git.credentials.remove`](modules/git.md#gitcredentialsremove) | Remove $HOME/.git-credentials and the global credential.helper; both may be absent. |
| [`git.config.enable-origin-all-fetch`](modules/git.md#gitconfigenable-origin-all-fetch) | Make origin fetch every branch in a repository. |
| [`git.config.enable-prune-fetch`](modules/git.md#gitconfigenable-prune-fetch) | Enable pruning on fetch in the global Git configuration. |
| [`git.config.set-default-branch`](modules/git.md#gitconfigset-default-branch) | Set the default branch name of new repositories. |
| [`git.config.enable-rebase-on-pull`](modules/git.md#gitconfigenable-rebase-on-pull) | Enable rebase on pull in the global Git configuration. |
| [`git.config.set-email`](modules/git.md#gitconfigset-email) | Set the global Git email address. |
| [`git.config.set-username`](modules/git.md#gitconfigset-username) | Set the global Git user name. |
| [`git.config.set-http-buffer`](modules/git.md#gitconfigset-http-buffer) | Set the global Git HTTP post buffer. |
| [`git.config.use-gpg-credential-store`](modules/git.md#gitconfiguse-gpg-credential-store) | Make Git Credential Manager store credentials with GPG and pass. |
| [`git.config.use-credential-manager`](modules/git.md#gitconfiguse-credential-manager) | Use Git Credential Manager as the global credential helper. |
| [`git.config.use-osx-keychain`](modules/git.md#gitconfiguse-osx-keychain) | Use the macOS Keychain as the global Git credential helper. |
| [`git.global-ignore.add`](modules/git.md#gitglobal-ignoreadd) | Add patterns to the global Git ignore file that every repository uses. |
| [`git.config.setup`](modules/git.md#gitconfigsetup) | Apply the user identity and the standard global Git settings. |
| [`git.stash.list`](modules/git.md#gitstashlist) | List stashes. |
| [`git.gerrit.push-review`](modules/git.md#gitgerritpush-review) | Push the current HEAD to a Gerrit review reference. |
| [`git.gerrit.push-review-wip`](modules/git.md#gitgerritpush-review-wip) | Push the current HEAD to a Gerrit review reference as work in progress. |
| [`git.sourcetree.install`](modules/git.md#gitsourcetreeinstall) | Install Sourcetree with Homebrew on macOS. |
| [`git.credential-manager.version.list`](modules/git.md#gitcredential-managerversionlist) | Write the installed Git Credential Manager version. |
| [`git.credential-manager.install-package`](modules/git.md#gitcredential-managerinstall-package) | Install an official Git Credential Manager release for this OS and CPU. |
| [`git.install`](modules/git.md#gitinstall) | Install Git from the system package on Ubuntu and Fedora. |
| [`git.credential-manager.configure`](modules/git.md#gitcredential-managerconfigure) | Run the Git Credential Manager configuration command. |
| [`git.credential-manager.install`](modules/git.md#gitcredential-managerinstall) | Install Git Credential Manager, register its path, and configure it. |

## [`go`](modules/go.md)

| 関数 | 説明 |
|---|---|
| [`go.version.list`](modules/go.md#goversionlist) | Write the stable Go versions the platform package source offers, oldest first. |
| [`go.version.latest`](modules/go.md#goversionlatest) | Write the newest stable Go version from go.version.list. |
| [`go.repository.register`](modules/go.md#gorepositoryregister) | Register the official Go package source for the current platform. |
| [`go.install`](modules/go.md#goinstall) | Install Go from the platform package source. |

## [`google-drive`](modules/google-drive.md)

| 関数 | 説明 |
|---|---|
| [`google-drive.install`](modules/google-drive.md#google-driveinstall) | Install Google Drive with Homebrew on macOS. |

## [`gpio`](modules/gpio.md)

| 関数 | 説明 |
|---|---|
| [`gpio.chip.list`](modules/gpio.md#gpiochiplist) | Write the GPIO chips with gpiodetect. |
| [`gpio.line.list`](modules/gpio.md#gpiolinelist) | Write the GPIO lines of one chip, or of every chip, with gpioinfo. |

## [`graphviz`](modules/graphviz.md)

| 関数 | 説明 |
|---|---|
| [`graphviz.versions`](modules/graphviz.md#graphvizversions) | Write Graphviz versions available to the current platform. |
| [`graphviz.install`](modules/graphviz.md#graphvizinstall) | Install Graphviz from the platform package manager. |

## [`i2c`](modules/i2c.md)

| 関数 | 説明 |
|---|---|
| [`i2c.bus.list`](modules/i2c.md#i2cbuslist) | Write the I2C buses with i2cdetect -l. |
| [`i2c.device.list`](modules/i2c.md#i2cdevicelist) | Write the devices on one I2C bus with i2cdetect -y. |

## [`iina`](modules/iina.md)

| 関数 | 説明 |
|---|---|
| [`iina.set-default-app`](modules/iina.md#iinaset-default-app) | Set IINA as the default application for video file extensions on macOS. |
| [`iina.install`](modules/iina.md#iinainstall) | Install IINA with Homebrew on macOS. |

## [`ios`](modules/ios.md)

| 関数 | 説明 |
|---|---|
| [`ios.schemes`](modules/ios.md#iosschemes) | List the schemes, targets, and configurations of the project in the current folder. |
| [`ios.build`](modules/ios.md#iosbuild) | Build a scheme for the iOS Simulator. |
| [`ios.test`](modules/ios.md#iostest) | Run the tests of a scheme on an iOS Simulator. |
| [`ios.simulator.run`](modules/ios.md#iossimulatorrun) | Build a scheme, then install and launch its app on an iOS Simulator. |
| [`ios.device.list`](modules/ios.md#iosdevicelist) | List the devices that Xcode can install apps on, with their names and identifiers. |
| [`ios.device.install`](modules/ios.md#iosdeviceinstall) | Build a scheme for a device and install its app there. |
| [`ios.device.run`](modules/ios.md#iosdevicerun) | Build a scheme for a device, install its app, and launch it. |
| [`ios.archive`](modules/ios.md#iosarchive) | Build a Release archive of a scheme for distribution. |
| [`ios.export`](modules/ios.md#iosexport) | Export an archive as an IPA with an export options property list. |
| [`ios.upload`](modules/ios.md#iosupload) | Upload an IPA to App Store Connect with an App Store Connect API key. |
| [`ios.simulator.container`](modules/ios.md#iossimulatorcontainer) | Write the data folder of an app on the simulator, which the Mac can open directly. |
| [`ios.simulator.pull`](modules/ios.md#iossimulatorpull) | Copy a file or folder from an app's data folder on the simulator to the Mac, like adb pull. |
| [`ios.simulator.push`](modules/ios.md#iossimulatorpush) | Copy a file or folder from the Mac into an app's data folder on the simulator, like adb push. |
| [`ios.simulator.screenshot`](modules/ios.md#iossimulatorscreenshot) | Save a screenshot of the simulator, like adb exec-out screencap. |
| [`ios.simulator.open-url`](modules/ios.md#iossimulatoropen-url) | Open a URL or a deep link on the simulator, like adb shell am start -d. |
| [`ios.simulator.logs`](modules/ios.md#iossimulatorlogs) | Stream the log of the simulator, like adb logcat, optionally only from one process. |
| [`ios.device.files`](modules/ios.md#iosdevicefiles) | List the files in an app's data folder on a device, like adb shell ls. |
| [`ios.device.pull`](modules/ios.md#iosdevicepull) | Copy a file from an app's data folder on a device to the Mac, like adb pull. |
| [`ios.device.push`](modules/ios.md#iosdevicepush) | Copy a file from the Mac into an app's data folder on a device, like adb push. |
| [`ios.simulator.install`](modules/ios.md#iossimulatorinstall) | Install the iOS Simulator runtime of the selected Xcode when no iOS runtime is available. |

## [`jdk`](modules/jdk.md)

| 関数 | 説明 |
|---|---|
| [`jdk.version.list`](modules/jdk.md#jdkversionlist) | Write JDK feature release numbers available to the current platform. |
| [`jdk.version.latest`](modules/jdk.md#jdkversionlatest) | Write the newest JDK feature release number available to the current platform. |
| [`jdk.install`](modules/jdk.md#jdkinstall) | Install a JDK, select it as the default Java, and persist JAVA_HOME and PATH. |
| [`jdk.install-package`](modules/jdk.md#jdkinstall-package) | Install the OpenJDK package for a feature release. |
| [`jdk.select`](modules/jdk.md#jdkselect) | Register an installed JDK on macOS or select the Java alternatives on Linux. |
| [`jdk.set-java-home`](modules/jdk.md#jdkset-java-home) | Set JAVA_HOME to an installed JDK in this shell and shell startup files. |
| [`jdk.register-path`](modules/jdk.md#jdkregister-path) | Add an installed JDK's bin directory to this shell and shell startup files. |

## [`jenkins`](modules/jenkins.md)

| 関数 | 説明 |
|---|---|
| [`jenkins.restart`](modules/jenkins.md#jenkinsrestart) | Restart the Jenkins service through administrator execution. |

## [`jfrog`](modules/jfrog.md)

| 関数 | 説明 |
|---|---|
| [`jfrog.config.clear`](modules/jfrog.md#jfrogconfigclear) | Remove one JFrog CLI server configuration. |
| [`jfrog.config.clear-all`](modules/jfrog.md#jfrogconfigclear-all) | Remove every JFrog CLI server configuration. |
| [`jfrog.config.list`](modules/jfrog.md#jfrogconfiglist) | Display JFrog CLI server configurations. |
| [`jfrog.setup`](modules/jfrog.md#jfrogsetup) | Register and verify a JFrog CLI server. |

## [`keka`](modules/keka.md)

| 関数 | 説明 |
|---|---|
| [`keka.install`](modules/keka.md#kekainstall) | Install the Keka file archiver with Homebrew on macOS. |
| [`keka.set-default-app`](modules/keka.md#kekaset-default-app) | Set Keka as the default application for RAR, 7-Zip, LHA, and ZIPX archives on macOS. |

## [`keyboard`](modules/keyboard.md)

| 関数 | 説明 |
|---|---|
| [`keyboard.mozc.config.open`](modules/keyboard.md#keyboardmozcconfigopen) | Open the Mozc settings dialog on a Linux desktop. |
| [`keyboard.mozc.server.versions`](modules/keyboard.md#keyboardmozcserverversions) | Write Mozc server versions provided for the running operating-system release. |
| [`keyboard.mozc.server.install`](modules/keyboard.md#keyboardmozcserverinstall) | Install the Mozc server, defaulting to the newest version for the running release. |
| [`keyboard.mozc.ibus.versions`](modules/keyboard.md#keyboardmozcibusversions) | Write IBus Mozc versions provided for the running operating-system release. |
| [`keyboard.mozc.ibus.install`](modules/keyboard.md#keyboardmozcibusinstall) | Install IBus Mozc and the Mozc server of the same version. |
| [`keyboard.mozc.ibus.upgrade`](modules/keyboard.md#keyboardmozcibusupgrade) | Install IBus Mozc on Ubuntu, or upgrade it when the release offers a newer version. |
| [`keyboard.mozc.tool.versions`](modules/keyboard.md#keyboardmozctoolversions) | Write Mozc GUI tool versions provided for the running operating-system release. |
| [`keyboard.mozc.tool.install`](modules/keyboard.md#keyboardmozctoolinstall) | Install the Mozc GUI tools. |
| [`keyboard.mozc.config.set-half-width-space`](modules/keyboard.md#keyboardmozcconfigset-half-width-space) | Make Space type a half-width space in Mozc, and Shift+Space a full-width one. |
| [`keyboard.mozc.config.ime.set-henkan-on-muhenkan-off`](modules/keyboard.md#keyboardmozcconfigimeset-henkan-on-muhenkan-off) | Make Convert turn Mozc on and Nonconvert turn it off. |
| [`keyboard.mozc.ibus.set-hiragana-as-default`](modules/keyboard.md#keyboardmozcibusset-hiragana-as-default) | Start Mozc in Hiragana mode and restart IBus. |
| [`keyboard.google-japanese-input.install`](modules/keyboard.md#keyboardgoogle-japanese-inputinstall) | Install Google Japanese Input with Homebrew on macOS. |
| [`keyboard.google-japanese-input.set-half-width-space`](modules/keyboard.md#keyboardgoogle-japanese-inputset-half-width-space) | Make Space type a half-width space in Google Japanese Input, and Shift+Space a full-width one. |
| [`keyboard.google-japanese-input.use-windows-keys`](modules/keyboard.md#keyboardgoogle-japanese-inputuse-windows-keys) | Use the key settings of Windows Japanese input (MS-IME) in Google Japanese Input. |
| [`keyboard.google-japanese-input.enable`](modules/keyboard.md#keyboardgoogle-japanese-inputenable) | Enable Google Japanese Input as an input source. |
| [`keyboard.karabiner-elements.install`](modules/keyboard.md#keyboardkarabiner-elementsinstall) | Install Karabiner-Elements with Homebrew on macOS. |

## [`linux`](modules/linux.md)

| 関数 | 説明 |
|---|---|
| [`linux.setup`](modules/linux.md#linuxsetup) | Apply the common Linux user configuration, stopping at the first failure. |
| [`linux.keyboard.set-system-xkb-layout`](modules/linux.md#linuxkeyboardset-system-xkb-layout) | Set the system keyboard layout. |
| [`linux.keyboard.map-lang-to-henkan-muhenkan`](modules/linux.md#linuxkeyboardmap-lang-to-henkan-muhenkan) | Map the USB LANG1 key to henkan and LANG2 to muhenkan. |
| [`linux.systemd.file`](modules/linux.md#linuxsystemdfile) | Write the path of the file that defines a systemd unit. |
| [`linux.systemd.dependencies`](modules/linux.md#linuxsystemddependencies) | Write the After, Requires, and Wants dependencies of a systemd unit as KEY=VALUE lines. |
| [`linux.systemd.restart`](modules/linux.md#linuxsystemdrestart) | Restart a systemd unit through administrator execution. |
| [`linux.systemd.start`](modules/linux.md#linuxsystemdstart) | Start a systemd unit through administrator execution. |
| [`linux.systemd.stop`](modules/linux.md#linuxsystemdstop) | Stop a systemd unit through administrator execution. |
| [`linux.systemd.enable`](modules/linux.md#linuxsystemdenable) | Enable a systemd unit at boot through administrator execution. |
| [`linux.systemd.disable`](modules/linux.md#linuxsystemddisable) | Disable a systemd unit at boot through administrator execution. |
| [`linux.systemd.status`](modules/linux.md#linuxsystemdstatus) | Write the current state of a systemd unit and return the status of systemctl status. |
| [`linux.systemd.service.list`](modules/linux.md#linuxsystemdservicelist) | Write every loaded systemd service, including stopped ones. |
| [`linux.systemd.service.list-running`](modules/linux.md#linuxsystemdservicelist-running) | Write the running systemd services. |
| [`linux.systemd.service.list-failed`](modules/linux.md#linuxsystemdservicelist-failed) | Write the failed systemd services. |
| [`linux.systemd.service.list-files`](modules/linux.md#linuxsystemdservicelist-files) | Write every systemd service unit file and its enablement state. |
| [`linux.selinux.generate-rule`](modules/linux.md#linuxselinuxgenerate-rule) | Generate SELinux allow rules from the AVC denials of an audit log. |
| [`linux.apt.package.candidates`](modules/linux.md#linuxaptpackagecandidates) | Write APT packages whose names start with PREFIX followed by a digit, with candidate versions. |
| [`linux.apt.package.latest`](modules/linux.md#linuxaptpackagelatest) | Write the APT package name with the newest version suffix after PREFIX. |
| [`linux.apt.deb.install-from-url`](modules/linux.md#linuxaptdebinstall-from-url) | Download a Debian package and install it with its dependencies through APT. |
| [`linux.gnome.keybinding.set-custom`](modules/linux.md#linuxgnomekeybindingset-custom) | Register a GNOME custom keyboard shortcut after removing conflicting shortcuts. |
| [`linux.gnome.input-source.set-layout`](modules/linux.md#linuxgnomeinput-sourceset-layout) | Set GNOME input sources to Mozc followed by one XKB layout. |
| [`linux.gnome.input-source.set-shortcuts`](modules/linux.md#linuxgnomeinput-sourceset-shortcuts) | Set GNOME input-source switching shortcuts and direct US and Mozc shortcuts. |
| [`linux.gnome.input-source.set-henkan-mozc-muhenkan-us`](modules/linux.md#linuxgnomeinput-sourceset-henkan-mozc-muhenkan-us) | Bind Nonconvert to the US input source and Convert to Mozc. |
| [`linux.gnome.input-source.bind-henkan-to-mozc`](modules/linux.md#linuxgnomeinput-sourcebind-henkan-to-mozc) | Bind Convert to the Mozc input source. |
| [`linux.gnome.input-source.bind-muhenkan-to-us`](modules/linux.md#linuxgnomeinput-sourcebind-muhenkan-to-us) | Bind Nonconvert to the US input source. |
| [`linux.gnome.input-source.set-mozc-first`](modules/linux.md#linuxgnomeinput-sourceset-mozc-first) | Put Mozc first in GNOME input sources while keeping the current XKB layout. |
| [`linux.gnome.window.set-button-layout`](modules/linux.md#linuxgnomewindowset-button-layout) | Set the GNOME window title-bar button layout. |
| [`linux.gnome.animation.set`](modules/linux.md#linuxgnomeanimationset) | Turn the GNOME animations on or off. |
| [`linux.gsettings.string-array.add`](modules/linux.md#linuxgsettingsstring-arrayadd) | Add a literal value to a GSettings string array when it is absent. |
| [`linux.gsettings.string-array.remove`](modules/linux.md#linuxgsettingsstring-arrayremove) | Remove every element equal to a literal value from a GSettings string array. |

## [`ltrace`](modules/ltrace.md)

| 関数 | 説明 |
|---|---|
| [`ltrace.attach-pid`](modules/ltrace.md#ltraceattach-pid) | Attach ltrace to a process on Linux. |
| [`ltrace.attach-name`](modules/ltrace.md#ltraceattach-name) | Attach ltrace to the first process whose executable name is NAME. |

## [`mac`](modules/mac.md)

| 関数 | 説明 |
|---|---|
| [`mac.power.wake-on-lan.enable`](modules/mac.md#macpowerwake-on-lanenable) | Let the Mac wake from sleep through the network (Wake on LAN). |
| [`mac.power.wake-on-lan.disable`](modules/mac.md#macpowerwake-on-landisable) | Stop the Mac from waking from sleep through the network (Wake on LAN). |
| [`mac.power.sleep.disable`](modules/mac.md#macpowersleepdisable) | Disable automatic system sleep while preserving display sleep timers. |
| [`mac.power.sleep.enable`](modules/mac.md#macpowersleepenable) | Enable automatic system sleep after ten minutes while preserving display sleep timers. |
| [`mac.system.software-update.enable-automatic-install`](modules/mac.md#macsystemsoftware-updateenable-automatic-install) | Let macOS updates install automatically. |
| [`mac.system.software-update.disable-automatic-install`](modules/mac.md#macsystemsoftware-updatedisable-automatic-install) | Keep macOS updates downloading but stop their automatic installation. |
| [`mac.keyboard.use-function-keys`](modules/mac.md#mackeyboarduse-function-keys) | Make F1 to F12 act as function keys without the fn key. |
| [`mac.keyboard.set-repeat`](modules/mac.md#mackeyboardset-repeat) | Set the delay before key repeat starts and the repeat interval. |
| [`mac.keyboard.use-windows-keys`](modules/mac.md#mackeyboarduse-windows-keys) | Turn the Windows-like key operation of the macOS Japanese input on or off. |
| [`mac.keyboard.set-globe-key`](modules/mac.md#mackeyboardset-globe-key) | Choose what pressing the Globe (fn) key alone does. |
| [`mac.pointer.set-tracking-speed`](modules/mac.md#macpointerset-tracking-speed) | Set the pointer tracking speed of the mouse and the trackpad, and apply it now. |
| [`mac.pointer.set-scrolling-speed`](modules/mac.md#macpointerset-scrolling-speed) | Set the scrolling speed of the mouse and the trackpad, and apply it now. |
| [`mac.pointer.set-double-click-speed`](modules/mac.md#macpointerset-double-click-speed) | Set the double-click speed of the mouse and the trackpad. |
| [`mac.pointer.set-acceleration`](modules/mac.md#macpointerset-acceleration) | Enable or disable pointer acceleration, and apply it now. |
| [`mac.pointer.set-momentum-scrolling`](modules/mac.md#macpointerset-momentum-scrolling) | Enable or disable momentum scrolling for the mouse and the trackpad, and apply it now. |
| [`mac.pointer.natural-scrolling.enable`](modules/mac.md#macpointernatural-scrollingenable) | Turn on natural scrolling, where the content follows the fingers. |
| [`mac.pointer.natural-scrolling.disable`](modules/mac.md#macpointernatural-scrollingdisable) | Turn off natural scrolling, so the content moves against the fingers like a classic scroll wheel. |
| [`mac.pointer.smart-zoom.disable`](modules/mac.md#macpointersmart-zoomdisable) | Turn off smart zoom, the two-finger double tap, on built-in and external trackpads. |
| [`mac.pointer.tap-to-click.enable`](modules/mac.md#macpointertap-to-clickenable) | Let a tap on built-in and external trackpads act as a click. |
| [`mac.pointer.tap-to-click.disable`](modules/mac.md#macpointertap-to-clickdisable) | Make built-in and external trackpads click only when pressed, not when tapped. |
| [`mac.dock.set-autohide-instant`](modules/mac.md#macdockset-autohide-instant) | Show and hide the Dock immediately, without a delay or an animation. |
| [`mac.menu-bar.show-sound`](modules/mac.md#macmenu-barshow-sound) | Always show Sound in the menu bar, so one click chooses the output device. |
| [`mac.dock.hide-recent-applications`](modules/mac.md#macdockhide-recent-applications) | Hide recently used applications in the Dock. |
| [`mac.dock.set-minimize-effect`](modules/mac.md#macdockset-minimize-effect) | Set the effect used when a window is minimized into the Dock. |
| [`mac.dock.set-position`](modules/mac.md#macdockset-position) | Place the Dock on one edge of the screen. |
| [`mac.finder.set-show-hidden-files`](modules/mac.md#macfinderset-show-hidden-files) | Show or hide hidden files in Finder. |
| [`mac.finder.set-show-extensions`](modules/mac.md#macfinderset-show-extensions) | Show or hide every file name extension. |
| [`mac.finder.set-show-path-in-title`](modules/mac.md#macfinderset-show-path-in-title) | Show or hide the full POSIX path in the Finder window title. |
| [`mac.app.terminal.set-show-tab-bar`](modules/mac.md#macappterminalset-show-tab-bar) | Show or hide the tab bar of Terminal windows, even when a window has one tab. |
| [`mac.finder.set-show-sidebar-tags`](modules/mac.md#macfinderset-show-sidebar-tags) | Show or hide the Tags section of the Finder sidebar. |
| [`mac.finder.set-show-tab-bar`](modules/mac.md#macfinderset-show-tab-bar) | Show or hide the tab bar of Finder windows, even when a window has one tab. |
| [`mac.finder.set-show-path-bar`](modules/mac.md#macfinderset-show-path-bar) | Show or hide the path bar at the bottom of Finder windows. |
| [`mac.finder.set-show-status-bar`](modules/mac.md#macfinderset-show-status-bar) | Show or hide the status bar at the bottom of Finder windows. |
| [`mac.finder.set-folders-first`](modules/mac.md#macfinderset-folders-first) | Keep folders above files when Finder sorts by name. |
| [`mac.finder.set-extension-change-warning`](modules/mac.md#macfinderset-extension-change-warning) | Turn the warning on or off that Finder shows before a file name extension changes. |
| [`mac.finder.set-network-ds-store`](modules/mac.md#macfinderset-network-ds-store) | Let Finder write .DS_Store files on network volumes, or stop it. |
| [`mac.finder.set-usb-ds-store`](modules/mac.md#macfinderset-usb-ds-store) | Let Finder write .DS_Store files on USB volumes, or stop it. |
| [`mac.finder.set-search-scope`](modules/mac.md#macfinderset-search-scope) | Choose where a Finder search looks first. |
| [`mac.finder.set-view-style`](modules/mac.md#macfinderset-view-style) | Choose the view that new Finder windows use. |
| [`mac.finder.set-open-shortcut`](modules/mac.md#macfinderset-open-shortcut) | Open the selected Finder items with Command + Return. |
| [`mac.finder.set-trash-shortcut`](modules/mac.md#macfinderset-trash-shortcut) | Move the selected Finder items to the Trash with the forward delete key. |
| [`mac.finder.set-back-forward-shortcuts`](modules/mac.md#macfinderset-back-forward-shortcuts) | Go back and forward in Finder with Option + Left and Option + Right. |
| [`mac.finder.set-back-shortcut`](modules/mac.md#macfinderset-back-shortcut) | Assign Option + Left to Back in Finder. |
| [`mac.finder.set-forward-shortcut`](modules/mac.md#macfinderset-forward-shortcut) | Assign Option + Right to Forward in Finder. |
| [`mac.app.remove-bundled`](modules/mac.md#macappremove-bundled) | Remove the bundled iMovie, Pages, GarageBand, Keynote, and Numbers applications. |
| [`mac.security.quarantine.remove`](modules/mac.md#macsecurityquarantineremove) | Remove the quarantine attribute from the applications below /Applications that carry it. |
| [`mac.security.full-disk-access.target-paths`](modules/mac.md#macsecurityfull-disk-accesstarget-paths) | Write the programs that Full Disk Access must list for a command, a path, or an application. |
| [`mac.security.full-disk-access.show-hint`](modules/mac.md#macsecurityfull-disk-accessshow-hint) | Tell which programs need Full Disk Access in System Settings. |
| [`mac.security.full-disk-access.open`](modules/mac.md#macsecurityfull-disk-accessopen) | Open Full Disk Access in System Settings and show the programs to add in Finder. |
| [`mac.security.full-disk-access.is-granted`](modules/mac.md#macsecurityfull-disk-accessis-granted) | Test whether the application that runs the current shell has Full Disk Access. |
| [`mac.security.full-disk-access.require`](modules/mac.md#macsecurityfull-disk-accessrequire) | Make sure the terminal has Full Disk Access, and stop with a guide when it does not. |
| [`mac.security.gatekeeper.disable`](modules/mac.md#macsecuritygatekeeperdisable) | Ask macOS to allow applications from anywhere and open Privacy & Security. |
| [`mac.animation.reduce`](modules/mac.md#macanimationreduce) | Reduce motion across macOS, or stop reducing it. |
| [`mac.animation.set-window`](modules/mac.md#macanimationset-window) | Turn the window animations on or off. |
| [`mac.animation.set-window-resize-time`](modules/mac.md#macanimationset-window-resize-time) | Set how long windows and sheets take to resize. |
| [`mac.animation.set-scroll`](modules/mac.md#macanimationset-scroll) | Turn the smooth scrolling of Page Down, Space, and scroll bar clicks on or off. |
| [`mac.animation.set-quick-look`](modules/mac.md#macanimationset-quick-look) | Turn the zoom of Quick Look previews on or off. |
| [`mac.animation.set-dock-launch`](modules/mac.md#macanimationset-dock-launch) | Turn the bounce of Dock icons on or off while apps launch. |
| [`mac.animation.set-mission-control-duration`](modules/mac.md#macanimationset-mission-control-duration) | Set how long Mission Control takes to open and close. |
| [`mac.animation.set-finder`](modules/mac.md#macanimationset-finder) | Turn the Finder animations on or off. |
| [`mac.animation.set-mail`](modules/mac.md#macanimationset-mail) | Turn the reply and send animations of Mail on or off. |
| [`mac.setup`](modules/mac.md#macsetup) | Apply the macOS settings and install Homebrew and Python, stopping at the first failure. |
| [`mac.setup-external`](modules/mac.md#macsetup-external) | Install Xcode and the external applications and tools on macOS, stopping at the first failure. |
| [`mac.app.default.set`](modules/mac.md#macappdefaultset) | Make an application the default for file types on macOS, without duti. |
| [`mac.app.default.get`](modules/mac.md#macappdefaultget) | Write the bundle identifier of the default application for a file type on macOS. |
| [`mac.keyboard.add-shortcut`](modules/mac.md#mackeyboardadd-shortcut) | Open the Shortcuts app and guide through the keyboard shortcuts to create. |
| [`mac.keyboard.disable-option-t`](modules/mac.md#mackeyboarddisable-option-t) | Disable the Option+T key binding on macOS. |
| [`mac.homebrew.install`](modules/mac.md#machomebrewinstall) | Install Homebrew with the official installer when it is missing. |
| [`mac.homebrew.install-package`](modules/mac.md#machomebrewinstall-package) | Install Homebrew noninteractively from its official installer. |
| [`mac.homebrew.register-shell`](modules/mac.md#machomebrewregister-shell) | Make Homebrew available to this shell and new Zsh sessions. |
| [`mac.homebrew.update`](modules/mac.md#machomebrewupdate) | Refresh the Homebrew package lists. |
| [`mac.homebrew.upgrade`](modules/mac.md#machomebrewupgrade) | Upgrade the installed Homebrew packages. |
| [`mac.homebrew.cask.disable-quarantine`](modules/mac.md#machomebrewcaskdisable-quarantine) | Install Homebrew casks without the quarantine attribute from now on. |
| [`mac.homebrew.disable-ask`](modules/mac.md#machomebrewdisable-ask) | Let Homebrew install and upgrade without asking for confirmation from now on. |
| [`mac.plist.set`](modules/mac.md#macplistset) | Set a string value for one top-level key in a macOS property list. |
| [`mac.rosetta.install`](modules/mac.md#macrosettainstall) | Install Rosetta when it is missing, accepting its license. |
| [`mac.font.udev-gothic.install`](modules/mac.md#macfontudev-gothicinstall) | Install UDEV Gothic with Homebrew on macOS. |

## [`marta`](modules/marta.md)

| 関数 | 説明 |
|---|---|
| [`marta.install`](modules/marta.md#martainstall) | Install Marta with Homebrew on macOS. |

## [`megasync`](modules/megasync.md)

| 関数 | 説明 |
|---|---|
| [`megasync.install`](modules/megasync.md#megasyncinstall) | Install MEGA Desktop App with Homebrew on macOS. |

## [`mem`](modules/mem.md)

| 関数 | 説明 |
|---|---|
| [`mem.physical-total-bytes`](modules/mem.md#memphysical-total-bytes) | Write the total physical memory in bytes. |
| [`mem.physical-total-gibibytes`](modules/mem.md#memphysical-total-gibibytes) | Write the total physical memory in gibibytes. |
| [`mem.swap.total-bytes`](modules/mem.md#memswaptotal-bytes) | Write the total swap capacity in bytes. |
| [`mem.swap.total-gibibytes`](modules/mem.md#memswaptotal-gibibytes) | Write the total swap capacity in gibibytes. |
| [`mem.total-bytes`](modules/mem.md#memtotal-bytes) | Write the total memory and swap capacity in bytes. |
| [`mem.total-gibibytes`](modules/mem.md#memtotal-gibibytes) | Write the total memory and swap capacity in gibibytes. |
| [`mem.swap.disable-all`](modules/mem.md#memswapdisable-all) | Disable every active swap area through administrator execution. |
| [`mem.swap.remove-all-files`](modules/mem.md#memswapremove-all-files) | Disable every swap file, remove its /etc/fstab entry, and delete it. |
| [`mem.swap.create`](modules/mem.md#memswapcreate) | Create a swap file, enable it, and register it in /etc/fstab. |
| [`mem.swap.list`](modules/mem.md#memswaplist) | List active swap devices. |
| [`mem.swap.ensure-total-size`](modules/mem.md#memswapensure-total-size) | Extend swap capacity up to a target size. |

## [`microsoft-edge`](modules/microsoft-edge.md)

| 関数 | 説明 |
|---|---|
| [`microsoft-edge.versions`](modules/microsoft-edge.md#microsoft-edgeversions) | Write Microsoft Edge versions available to the current platform. |
| [`microsoft-edge.install`](modules/microsoft-edge.md#microsoft-edgeinstall) | Install Microsoft Edge from vendor metadata, the vendor repository, or Homebrew. |

## [`net`](modules/net.md)

| 関数 | 説明 |
|---|---|
| [`net.curl.install`](modules/net.md#netcurlinstall) | Install curl when the command is missing. |
| [`net.wget.install`](modules/net.md#netwgetinstall) | Install wget when the command is missing. |
| [`net.ip.set-static`](modules/net.md#netipset-static) | Replace one Ubuntu Netplan file with a static IPv4 configuration. |
| [`net.interface.default`](modules/net.md#netinterfacedefault) | Write the first default-route interface. |
| [`net.gateway.default`](modules/net.md#netgatewaydefault) | Write the first default-route gateway. |
| [`net.ip.private-v4`](modules/net.md#netipprivate-v4) | Write the primary RFC 1918 IPv4 address of an interface. |
| [`net.ip.private-v6`](modules/net.md#netipprivate-v6) | Write the primary unique local IPv6 address of an interface. |
| [`net.ip.public`](modules/net.md#netippublic) | Write the public IP address reported by ifconfig.me. |
| [`net.dns.test`](modules/net.md#netdnstest) | Test whether a DNS name resolves. |
| [`net.ping`](modules/net.md#netping) | Send ICMP echo requests to a host. |
| [`net.tcp.test`](modules/net.md#nettcptest) | Test whether a TCP connection to HOST and PORT succeeds, without output. |
| [`net.capture-host`](modules/net.md#netcapture-host) | Capture packets addressed to a host. |
| [`net.unused-port`](modules/net.md#netunused-port) | Write a TCP port number the operating system reports as unused. |
| [`net.dns.servers`](modules/net.md#netdnsservers) | Write the configured IPv4 and IPv6 DNS servers, one per line. |
| [`net.dns.manager`](modules/net.md#netdnsmanager) | Write the current DNS manager: systemd-resolved, network-manager, or unknown. |
| [`net.dns.use-systemd-resolved`](modules/net.md#netdnsuse-systemd-resolved) | Make systemd-resolved manage DNS and /etc/resolv.conf. |
| [`net.dns.use-network-manager`](modules/net.md#netdnsuse-network-manager) | Make NetworkManager manage DNS and /etc/resolv.conf directly. |
| [`net.dns.use-google`](modules/net.md#netdnsuse-google) | Configure Google Public DNS while keeping the current DNS manager. |
| [`net.ssh.setup-directory`](modules/net.md#netsshsetup-directory) | Create $HOME/.ssh and give it and its files the modes SSH expects. |
| [`net.ssh.config.update`](modules/net.md#netsshconfigupdate) | Update one key in a marker-managed SSH Host block. |
| [`net.ssh.config.set`](modules/net.md#netsshconfigset) | Create an SSH configuration file when necessary and update one key. |
| [`net.ssh.config.enable-auto-add-keys`](modules/net.md#netsshconfigenable-auto-add-keys) | Enable AddKeysToAgent for an optional SSH Host pattern. |
| [`net.ssh.config.disable-host-key-checking`](modules/net.md#netsshconfigdisable-host-key-checking) | Disable SSH host-key checks for an optional Host pattern. |
| [`net.ssh.key.private-files`](modules/net.md#netsshkeyprivate-files) | List regular files that ssh-keygen can read as private keys. |
| [`net.ssh.key.add`](modules/net.md#netsshkeyadd) | Add one private key to ssh-agent. |
| [`net.ssh.key.add-all`](modules/net.md#netsshkeyadd-all) | Add every detected private key in a directory to ssh-agent. |
| [`net.ssh.key.add-all-private-keys`](modules/net.md#netsshkeyadd-all-private-keys) | Add every detected private key in a directory to ssh-agent. |
| [`net.ssh.key.generate-rsa4096`](modules/net.md#netsshkeygenerate-rsa4096) | Generate a 4096-bit RSA SSH key and write its public key. |
| [`net.ssh.key.generate-ed25519`](modules/net.md#netsshkeygenerate-ed25519) | Generate an Ed25519 SSH key and write its public key. |
| [`net.ssh.kill-all`](modules/net.md#netsshkill-all) | End every SSH process of the current user. |
| [`net.ssh.server.versions`](modules/net.md#netsshserverversions) | Write OpenSSH server versions available to the current platform. |
| [`net.ssh.server.install`](modules/net.md#netsshserverinstall) | Install the OpenSSH server, enable it at boot, and start it. |

## [`node`](modules/node.md)

| 関数 | 説明 |
|---|---|
| [`node.versions`](modules/node.md#nodeversions) | Write complete stable Node.js versions from the selected source. |
| [`node.install-runtime`](modules/node.md#nodeinstall-runtime) | Install Node.js from the selected source. |
| [`node.pnpm.install`](modules/node.md#nodepnpminstall) | Install pnpm with Homebrew on macOS. |
| [`node.install`](modules/node.md#nodeinstall) | Install Node.js, enable Corepack, and configure the pnpm store. |
| [`node.corepack.enable`](modules/node.md#nodecorepackenable) | Enable Corepack and prepare pnpm for the installed Node.js. |
| [`node.pnpm.set-store-directory`](modules/node.md#nodepnpmset-store-directory) | Set the pnpm store directory. |

## [`obs`](modules/obs.md)

| 関数 | 説明 |
|---|---|
| [`obs.install`](modules/obs.md#obsinstall) | Install OBS Studio with Homebrew on macOS. |

## [`onedrive`](modules/onedrive.md)

| 関数 | 説明 |
|---|---|
| [`onedrive.install`](modules/onedrive.md#onedriveinstall) | Install OneDrive with Homebrew on macOS. |

## [`opencode`](modules/opencode.md)

| 関数 | 説明 |
|---|---|
| [`opencode.install`](modules/opencode.md#opencodeinstall) | Install the newest OpenCode command-line application. |

## [`pci`](modules/pci.md)

| 関数 | 説明 |
|---|---|
| [`pci.device.list`](modules/pci.md#pcidevicelist) | Write the PCI devices with lspci. |

## [`picview`](modules/picview.md)

| 関数 | 説明 |
|---|---|
| [`picview.install`](modules/picview.md#picviewinstall) | Install PicView with Homebrew on macOS. |
| [`picview.set-default-app`](modules/picview.md#picviewset-default-app) | Set PicView as the default application for the image types that Preview opens on macOS. |

## [`plantuml`](modules/plantuml.md)

| 関数 | 説明 |
|---|---|
| [`plantuml.versions`](modules/plantuml.md#plantumlversions) | Write PlantUML versions available to the current platform. |
| [`plantuml.install`](modules/plantuml.md#plantumlinstall) | Install PlantUML from the platform package manager. |

## [`postgresql`](modules/postgresql.md)

| 関数 | 説明 |
|---|---|
| [`postgresql.install`](modules/postgresql.md#postgresqlinstall) | Install PostgreSQL with Homebrew on macOS. |

## [`process`](modules/process.md)

| 関数 | 説明 |
|---|---|
| [`process.ids-by-name`](modules/process.md#processids-by-name) | Write the IDs of the processes whose executable name is exactly NAME, one per line. |
| [`process.ids-by-name-regex`](modules/process.md#processids-by-name-regex) | Write the IDs of the processes whose command line matches an ERE evaluated by pgrep -f. |
| [`process.threads-by-pid`](modules/process.md#processthreads-by-pid) | Write the threads of one process. |
| [`process.threads-by-name`](modules/process.md#processthreads-by-name) | Write the threads of the first process whose executable name is NAME. |

## [`python`](modules/python.md)

| 関数 | 説明 |
|---|---|
| [`python.install`](modules/python.md#pythoninstall) | Install Python 3 from the platform package manager. |
| [`python.pipx.versions`](modules/python.md#pythonpipxversions) | Write pipx versions available from the selected source. |
| [`python.pipx.install-package`](modules/python.md#pythonpipxinstall-package) | Install pipx from the selected package source. |
| [`python.pipx.register-path`](modules/python.md#pythonpipxregister-path) | Add the pipx application directory to PATH. |
| [`python.pipx.install`](modules/python.md#pythonpipxinstall) | Install pipx and add its application directory to PATH. |

## [`qmk`](modules/qmk.md)

| 関数 | 説明 |
|---|---|
| [`qmk.toolbox.install`](modules/qmk.md#qmktoolboxinstall) | Install QMK Toolbox with Homebrew on macOS. |
| [`qmk.cli.install`](modules/qmk.md#qmkcliinstall) | Install the QMK CLI with the official installer and diagnose the environment. |

## [`repo`](modules/repo.md)

| 関数 | 説明 |
|---|---|
| [`repo.init`](modules/repo.md#repoinit) | Initialize a Google Repo workspace with shallow history. |
| [`repo.sync`](modules/repo.md#reposync) | Synchronize one path of a Google Repo workspace, forcing the sync. |
| [`repo.write-manifest`](modules/repo.md#repowrite-manifest) | Write the current Google Repo manifest with revisions to a file. |
| [`repo.check`](modules/repo.md#repocheck) | Run git fsck in every project of a Google Repo workspace. |
| [`repo.reset`](modules/repo.md#reporeset) | Hard reset every project of a Google Repo workspace and remove untracked files. |

## [`ruby`](modules/ruby.md)

| 関数 | 説明 |
|---|---|
| [`ruby.version.list`](modules/ruby.md#rubyversionlist) | Write stable Ruby versions that rbenv can install in ascending order. |
| [`ruby.version.latest`](modules/ruby.md#rubyversionlatest) | Write the newest stable Ruby version that rbenv can install. |
| [`ruby.rbenv.configure-shell`](modules/ruby.md#rubyrbenvconfigure-shell) | Configure Bash and Zsh startup files to initialize rbenv and apply it to this shell. |
| [`ruby.install`](modules/ruby.md#rubyinstall) | Install rbenv, configure the shell, and install a Ruby version globally. |
| [`ruby.rbenv.install`](modules/ruby.md#rubyrbenvinstall) | Install rbenv, ruby-build, and the necessary build dependencies. |
| [`ruby.install-version`](modules/ruby.md#rubyinstall-version) | Install a particular Ruby version using rbenv. |
| [`ruby.set-default-version`](modules/ruby.md#rubyset-default-version) | Select an installed Ruby version as the global default. |

## [`rust`](modules/rust.md)

| 関数 | 説明 |
|---|---|
| [`rust.install`](modules/rust.md#rustinstall) | Install Rust using rustup and an optional toolchain version. |
| [`rust.versions`](modules/rust.md#rustversions) | Write the stable Rust versions, oldest first, from the rust-lang/rust releases. |
| [`rust.rustup.install`](modules/rust.md#rustrustupinstall) | Install rustup with Homebrew on macOS. |

## [`samba`](modules/samba.md)

| 関数 | 説明 |
|---|---|
| [`samba.client.versions`](modules/samba.md#sambaclientversions) | Write Samba client versions available to the current platform. |
| [`samba.client.install`](modules/samba.md#sambaclientinstall) | Install the Samba client, smbclient, to use SMB shares of other computers. |
| [`samba.server.versions`](modules/samba.md#sambaserverversions) | Write Samba file server versions available to the current platform. |
| [`samba.server.install`](modules/samba.md#sambaserverinstall) | Install the Samba file server on Ubuntu or Fedora, enable it at boot, and start it. |

## [`screen`](modules/screen.md)

| 関数 | 説明 |
|---|---|
| [`screen.open`](modules/screen.md#screenopen) | Open a GNU Screen session. |
| [`screen.open-serial`](modules/screen.md#screenopen-serial) | Open a serial device in GNU Screen through administrator execution and log the session. |
| [`screen.kill-all`](modules/screen.md#screenkill-all) | End every GNU Screen process of every user through administrator execution. |

## [`security`](modules/security.md)

| 関数 | 説明 |
|---|---|
| [`security.gpg.decrypt`](modules/security.md#securitygpgdecrypt) | Decrypt a GPG file to standard output without adding a newline. |
| [`security.gpg.public-key.armor`](modules/security.md#securitygpgpublic-keyarmor) | Write a public GPG key in ASCII armor. |
| [`security.gpg.secret-key.fingerprints`](modules/security.md#securitygpgsecret-keyfingerprints) | Write the fingerprints of every primary secret GPG key, one per line. |
| [`security.gpg.secret-key.list`](modules/security.md#securitygpgsecret-keylist) | Write the secret GPG keys in the human-readable GPG format. |
| [`security.gpg.setup`](modules/security.md#securitygpgsetup) | Create a GPG key and use it for pass, Git credentials, and Git commit signing. |
| [`security.gpg.key.generate`](modules/security.md#securitygpgkeygenerate) | Generate a GPG primary key and an encryption subkey in one operation. |
| [`security.pass.store.remove`](modules/security.md#securitypassstoreremove) | Remove a pass store and everything in it. |
| [`security.pass.store.init`](modules/security.md#securitypassstoreinit) | Initialize a pass store for a GPG key without removing an existing store. |
| [`security.pass.versions`](modules/security.md#securitypassversions) | Write pass versions available to the current platform. |
| [`security.pass.install`](modules/security.md#securitypassinstall) | Install pass from the platform package manager. |
| [`security.certificate.bundle.install`](modules/security.md#securitycertificatebundleinstall) | Install the public CA bundle provided by the package manager. |
| [`security.certificate.install-ca`](modules/security.md#securitycertificateinstall-ca) | Install a CA certificate into the operating system's trust store. |
| [`security.sudo.start-keep-alive`](modules/security.md#securitysudostart-keep-alive) | Keep the sudo credentials of the calling process fresh in the background. |
| [`security.sudo.passwordless.enable`](modules/security.md#securitysudopasswordlessenable) | Let a user run every command through sudo without entering a password. |
| [`security.sudo.passwordless.disable`](modules/security.md#securitysudopasswordlessdisable) | Remove the passwordless sudo rule that security.sudo.passwordless.enable added. |
| [`security.gpg.install`](modules/security.md#securitygpginstall) | Install GnuPG from the Ubuntu or Fedora repositories. |

## [`serial`](modules/serial.md)

| 関数 | 説明 |
|---|---|
| [`serial.configure`](modules/serial.md#serialconfigure) | Open a serial device with a configured baud rate. |
| [`serial.write`](modules/serial.md#serialwrite) | Write literal data to a serial device. |
| [`serial.write-command`](modules/serial.md#serialwrite-command) | Write a command and terminator to a serial device. |
| [`serial.release`](modules/serial.md#serialrelease) | Release a serial device so another process, such as a Python tool, can open it. |

## [`sound`](modules/sound.md)

| 関数 | 説明 |
|---|---|
| [`sound.open-settings`](modules/sound.md#soundopen-settings) | Open the sound settings, after reporting the current output and input devices. |

## [`sqlite`](modules/sqlite.md)

| 関数 | 説明 |
|---|---|
| [`sqlite.install`](modules/sqlite.md#sqliteinstall) | Install SQLite with Homebrew on macOS. |

## [`storage`](modules/storage.md)

| 関数 | 説明 |
|---|---|
| [`storage.usage`](modules/storage.md#storageusage) | Show human-readable filesystem usage for a path. |
| [`storage.largest-entries`](modules/storage.md#storagelargest-entries) | Write the largest entries of a directory, including the directory itself, in human-readable sizes. |
| [`storage.clear-trash`](modules/storage.md#storageclear-trash) | Empty the Linux desktop trash of the current user through administrator execution. |

## [`strace`](modules/strace.md)

| 関数 | 説明 |
|---|---|
| [`strace.attach-pid`](modules/strace.md#straceattach-pid) | Attach strace to a process on Linux. |
| [`strace.attach-name`](modules/strace.md#straceattach-name) | Attach strace to the first process whose executable name is NAME. |

## [`supabase`](modules/supabase.md)

| 関数 | 説明 |
|---|---|
| [`supabase.versions`](modules/supabase.md#supabaseversions) | Write Supabase CLI versions available to the current platform. |
| [`supabase.install`](modules/supabase.md#supabaseinstall) | Install the Supabase CLI from its Homebrew tap or release packages. |

## [`symlink`](modules/symlink.md)

| 関数 | 説明 |
|---|---|
| [`symlink.create`](modules/symlink.md#symlinkcreate) | Create or replace a symbolic link that points to the absolute path of an existing SOURCE. |
| [`symlink.remove`](modules/symlink.md#symlinkremove) | Remove a symbolic link, using administrator execution only when its directory is not writable. |
| [`symlink.create-in-local-bin`](modules/symlink.md#symlinkcreate-in-local-bin) | Create a symbolic link in a user's local bin directory. |

## [`textproto`](modules/textproto.md)

| 関数 | 説明 |
|---|---|
| [`textproto.set-scalar`](modules/textproto.md#textprotoset-scalar) | Replace or append one top-level scalar field in a textproto file. |

## [`thunderbird`](modules/thunderbird.md)

| 関数 | 説明 |
|---|---|
| [`thunderbird.versions`](modules/thunderbird.md#thunderbirdversions) | Write Thunderbird versions available to the current platform. |
| [`thunderbird.install`](modules/thunderbird.md#thunderbirdinstall) | Install the Thunderbird email client. |

## [`ubuntu`](modules/ubuntu.md)

| 関数 | 説明 |
|---|---|
| [`ubuntu.server-iso-versions`](modules/ubuntu.md#ubuntuserver-iso-versions) | Write the Ubuntu Server LTS versions whose live server ISO is published for an architecture. |
| [`ubuntu.download-server-iso`](modules/ubuntu.md#ubuntudownload-server-iso) | Download an Ubuntu Server live ISO and check it against the official SHA256SUMS. |
| [`ubuntu.setup`](modules/ubuntu.md#ubuntusetup) | Apply the common Ubuntu user configuration, stopping at the first failure. |
| [`ubuntu.setup-external`](modules/ubuntu.md#ubuntusetup-external) | Install GnuPG, GitHub CLI, and Git Credential Manager when they are missing, then Wireshark, the Samba client, and Chromium. |
| [`ubuntu.setup-desktop`](modules/ubuntu.md#ubuntusetup-desktop) | Apply the Ubuntu user configuration and desktop settings, stopping at the first failure. |

## [`usb`](modules/usb.md)

| 関数 | 説明 |
|---|---|
| [`usb.device.list`](modules/usb.md#usbdevicelist) | Write the USB devices with lsusb. |
| [`usb.partition.select`](modules/usb.md#usbpartitionselect) | Select a USB partition, or a USB disk without partitions, and write its device path. |
| [`usb.filesystem.repair`](modules/usb.md#usbfilesystemrepair) | Select a USB file system, unmount it, and repair it through administrator execution. |
| [`usb.filesystem.format-fat32`](modules/usb.md#usbfilesystemformat-fat32) | Select a USB partition, unmount it, and format it as FAT32 through administrator execution. |

## [`user`](modules/user.md)

| 関数 | 説明 |
|---|---|
| [`user.name`](modules/user.md#username) | Write the effective user's name. |
| [`user.primary-group`](modules/user.md#userprimary-group) | Write the effective user's primary group name. |
| [`user.is-root`](modules/user.md#useris-root) | Test whether the effective user is root. |
| [`user.exists`](modules/user.md#userexists) | Test whether a local user account exists. |
| [`user.create-system`](modules/user.md#usercreate-system) | Create a non-login system account. |
| [`user.create-login`](modules/user.md#usercreate-login) | Create a local administrator account with a home directory and password. |
| [`user.add-to-group`](modules/user.md#useradd-to-group) | Add a user to a supplementary group through administrator execution. |
| [`user.directory.create-english-links`](modules/user.md#userdirectorycreate-english-links) | Link the English XDG user directory names to the directories of the current locale. |

## [`utm`](modules/utm.md)

| 関数 | 説明 |
|---|---|
| [`utm.open`](modules/utm.md#utmopen) | Open the UTM application on macOS. |
| [`utm.versions`](modules/utm.md#utmversions) | Write UTM release versions. |
| [`utm.install`](modules/utm.md#utminstall) | Install UTM from its release disk image on macOS. |

## [`vlc`](modules/vlc.md)

| 関数 | 説明 |
|---|---|
| [`vlc.set-default-app`](modules/vlc.md#vlcset-default-app) | Set VLC as the default application for every MIME type it declares. |

## [`vscode`](modules/vscode.md)

| 関数 | 説明 |
|---|---|
| [`vscode.remove-user-data`](modules/vscode.md#vscoderemove-user-data) | Remove the VS Code user data directory. |
| [`vscode.set-default-app`](modules/vscode.md#vscodeset-default-app) | Set VS Code as the default application for text and source file types on macOS. |
| [`vscode.versions`](modules/vscode.md#vscodeversions) | Write VS Code versions available to the current platform. |
| [`vscode.show-extensions`](modules/vscode.md#vscodeshow-extensions) | Open the Extensions view in VS Code. |
| [`vscode.install`](modules/vscode.md#vscodeinstall) | Install VS Code from the Microsoft repository or Homebrew. |

## [`webex`](modules/webex.md)

| 関数 | 説明 |
|---|---|
| [`webex.install`](modules/webex.md#webexinstall) | Install Webex with Homebrew on macOS. |

## [`wireshark`](modules/wireshark.md)

| 関数 | 説明 |
|---|---|
| [`wireshark.versions`](modules/wireshark.md#wiresharkversions) | Write Wireshark versions available to the current platform. |
| [`wireshark.install`](modules/wireshark.md#wiresharkinstall) | Install Wireshark and let the current user capture packets. |
| [`wireshark.install-package`](modules/wireshark.md#wiresharkinstall-package) | Install the Wireshark packages for the current platform. |
| [`wireshark.capture.allow-group`](modules/wireshark.md#wiresharkcaptureallow-group) | Allow the wireshark group to capture packets on Ubuntu. |
| [`wireshark.capture.add-current-user`](modules/wireshark.md#wiresharkcaptureadd-current-user) | Add the current Linux user to the wireshark capture group. |

## [`xcode`](modules/xcode.md)

| 関数 | 説明 |
|---|---|
| [`xcode.command-line-tools.install`](modules/xcode.md#xcodecommand-line-toolsinstall) | Install the Xcode Command Line Tools from Software Update when they are missing. |
| [`xcode.command-line-tools.upgrade`](modules/xcode.md#xcodecommand-line-toolsupgrade) | Update Xcode Command Line Tools without removing the installed tools. |
| [`xcode.app-store.open`](modules/xcode.md#xcodeapp-storeopen) | Open the App Store page of Xcode when Xcode is not installed, without waiting. |
| [`xcode.install`](modules/xcode.md#xcodeinstall) | Install Xcode from the App Store and make it ready for command-line builds. |
| [`xcode.wait-for-install`](modules/xcode.md#xcodewait-for-install) | Open the App Store if needed and wait for Xcode to be installed. |
| [`xcode.select`](modules/xcode.md#xcodeselect) | Select the installed Xcode for command-line builds. |
| [`xcode.license.accept`](modules/xcode.md#xcodelicenseaccept) | Accept the license for the selected Xcode. |
| [`xcode.run-first-launch`](modules/xcode.md#xcoderun-first-launch) | Install the first-launch components for the selected Xcode. |

## [`zoom`](modules/zoom.md)

| 関数 | 説明 |
|---|---|
| [`zoom.install`](modules/zoom.md#zoominstall) | Install Zoom with Homebrew on macOS. |
