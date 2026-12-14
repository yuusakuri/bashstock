# テスト構成

この文書では、BashStockのテストの種類、置き場所、実行する環境と契機を説明します。
テストは、実行するマシンを変えるかどうかで3種類に分けます。

| 種類 | 置き場所 | 実行する環境 | 契機 | 所要時間 |
| --- | --- | --- | --- | --- |
| 単体テスト | `test/*.bats` | 開発に使うどのマシンでも実行できます。OS、CPU、ネットワーク、root権限は模擬します。 | 毎回のプッシュとPR（`CI`）。ローカルでは`just test` | 数分 |
| システムテスト | `test/integration/`のうち、`CI`から呼ぶもの | 使い捨てのGitHub Actions実行環境と、テストが作るコンテナ | 毎回のプッシュとPR（`CI`） | 数分 |
| 統合テスト | `test/integration/` | 使い捨てのGitHub Actions実行環境とコンテナ | 手動実行、毎月1日3:00 UTC、リリースPR（`Integration`） | 最長1時間 |

## 単体テスト

単体テストは、実行するマシンのOSとCPUに結果が左右されないように書きます。
関数がOS、CPU、外部コマンドの有無で分岐する場合は、テストの中で`_platform.identifier`、`uname`、`_android.cli-artifact`などを置き換えます。
ネットワーク、root権限、利用者のホームディレクトリは使いません。

`CI`は単体テストを次の環境で実行し、OSやCPUに依存するテストを見つけます。

| 環境 | CPU | Bash |
| --- | --- | --- |
| Ubuntu（`ubuntu-latest`） | x86_64 | 5 |
| Ubuntu（`ubuntu-24.04-arm`） | arm64 | 5 |
| macOS（`macos-latest`） | arm64 | Homebrewの5と、macOS標準の3.2 |
| Fedora 44のコンテナ | x86_64 | 5 |

`scripts/test`は、テストを始める前にBashの版、OS、CPUを表示し、次の項目を確認します。

- Bats-coreのサブモジュールと、`dist/bashstock.sh`があること
- 必須のコマンド（`awk`、`find`、`git`、`grep`、`gzip`、`mktemp`、`python3`、`tar`）があること。ない場合は、テストを始めずに終了状態69で終了します。
- 任意のコマンド（`bzip2`、`file`、`ssh`、`ssh-keygen`、`unzip`、`xz`、`zip`、`zsh`、`zstd`）があること。ない場合は、そのコマンドを使うテストをスキップすると表示します。
- rootで実行していないこと。rootの場合は、一般利用者を前提にしたテストをスキップすると表示します。

## システムテストと統合テスト

`test/integration/`のスクリプトは、OSの設定、パッケージ、機器名を実際に変えます。
そのため、使い捨ての実行環境でだけ実行します。

各スクリプトは、何かを変える前に`integration.require`で必要な環境を宣言します。
環境が合わない場合は、足りない条件をすべて表示し、何も変えずに終了状態69で終了します。

```text
integration: languages.sh on macOS 27.0.1 arm64, Bash 3.2.57(1)-release
integration: languages.sh does not run on this machine. It needs:
  - a container (Docker or Podman)
  - Linux
  - root
```

| 条件 | 意味 |
| --- | --- |
| `container` | DockerまたはPodmanのコンテナの中です。 |
| `runner` | GitHub Actions実行環境そのものです。その上のコンテナは含みません。 |
| `disposable` | 上の2つのどちらかです。 |
| `os=NAME` | `darwin`、`linux`、`ubuntu`、`fedora`のいずれかです。 |
| `root`、`sudo` | rootで実行するか、パスワードなしでsudoを使える一般利用者で実行します。 |
| `systemd` | systemdがPID 1です。 |
| `kvm` | `/dev/kvm`を読み書きできます。 |
| `full-disk-access` | macOSがこのプロセスにフルディスクアクセスを与えています。アクセスはシステム設定でしか与えられないため、`mac.setup`を実行する`macos-setup.sh`は、アクセスのあるランナーでだけ動きます。`macos-preferences.sh`は、アクセスがなければ、アクセスが必要な設定（メール）だけを飛ばします。 |
| `command=NAME`、`variable=NAME` | コマンドがあるか、環境変数が設定されています。 |

Ubuntuのコンテナでaptを使うスクリプトは、`integration.require`の直後に`integration.prepare-apt`を実行します。
aptがダウンロードを5回までやり直すようにし、amd64ではarchive.ubuntu.comとsecurity.ubuntu.comに加えて、GitHubのUbuntuの実行環境が使うAzure内のミラー（azure.archive.ubuntu.com）も配布元にします。
どちらか一方につながれば、一覧とパッケージを取れます。
arm64のports.ubuntu.comにはAzure内のミラーがないため、やり直しだけを設定します。

| スクリプト | 内容 | 必要な環境 | ワークフロー |
| --- | --- | --- | --- |
| `macos-preferences.sh` | `mac.setup`の設定関数を二度適用して読み戻します。 | macOSの実行環境 | `CI` |
| `host-name.sh` | 機器名を二度設定して読み戻します。 | 実行環境またはコンテナ | `CI` |
| `host-name-containers.sh` | systemdを起動したUbuntuとFedoraのコンテナで`host-name.sh`を実行します。 | Docker | `CI` |
| `docker-package.sh`、`languages.sh`、`desktop-apps.sh`、`tools.sh` | Docker、言語処理系、エディターとブラウザー、各種ツールを導入して起動します。この順に同じコンテナで実行します。 | rootのLinuxコンテナ | `Integration` |
| `flutter.sh`、`claude-desktop.sh`、`ai-apps-linux.sh` | Flutter、Claude Desktop、Claude Code・Codex・ChatGPTを導入します。 | rootのLinuxコンテナ | `Integration` |
| `ai-apps-macos.sh`、`macos-setup.sh`、`android-macos.sh` | macOSでのアプリ導入、`mac.setup`全体、Android SDKを確かめます。 | macOSの実行環境 | `Integration` |
| `microsoft-office-macos.sh` | OfficeとTeamsを導入し、Wordを単体で入れ直して、Appleシリコン向けの実行ファイルを確かめます。 | macOSの実行環境 | `Integration` |
| `boot-systemd-container.sh` | コンテナのPID 1として実行し、systemdと検査用の利用者を用意します。 | rootのLinuxコンテナ | `Integration` |
| `docker-service.sh`、`ubuntu-setup.sh` | Dockerサービスと、`ubuntu.setup`とデスクトップ設定を確かめます。 | systemdを起動したコンテナと、sudoを使える利用者 | `Integration` |
| `dns-host.sh`、`docker-host.sh`、`tools-host.sh` | DNSの切替、Dockerサービス、SSHサーバーなどを確かめます。 | Ubuntuの実行環境 | `Integration` |
| `android-container.sh`、`android-linux.sh` | Android SDKとAVDを確かめます。 | Linuxのコンテナまたは実行環境と、KVM | `Integration` |

各スクリプトが確かめる条件と期待結果は、[統合テストの条件と期待結果](integration.md)で説明します。

## 実行の契機

| ワークフロー | 契機 | 内容 |
| --- | --- | --- |
| `CI` | 毎回のプッシュとPR | lint、単体テスト、システムテスト |
| `Integration` | 手動実行（Actionsタブ、または`gh workflow run installers.yml --ref BRANCH`）、毎月1日3:00 UTC、リリースPR、OfficeやTeamsの導入に関するPR | 統合テスト |
| `Release` | リリースPRのマージ | `just verify`と公開 |

GitHubのmacOS実行環境は台数が少なく、空きを待つ間にジョブが取り消されることがあります。
そのため`CI`は、macOSでの単体テストとシステムテストを1つのジョブにまとめ、1回の実行で使うmacOSの実行環境を1台にします。
ジョブが「The job was not acquired by Runner」で取り消された場合は、テストの失敗ではないため、`gh run rerun RUN_ID --failed`で再実行します。

リリースPRは`src/settings.sh`の版だけを変えるため、`Integration`はその変更と`release/`で始まるブランチ名でリリースPRを見分けます。
統合テストの結果を確かめてから、リリースPRをマージします。
OfficeやTeamsの関数、または専用の統合テストに関するPRでは、OfficeとTeamsを導入するテストを実行します。
導入処理を変えるPRでは、マージ前に`Integration`を手動で実行します。

## ローカルでの実行

単体テストはどのマシンでも実行できます。

```bash
just test
```

Dockerがあるマシンでは、テスト自身がコンテナを作るシステムテストも実行できます。

```bash
./scripts/build
bash test/integration/host-name-containers.sh
```

コンテナで実行する統合テストは、Linuxコンテナの中で実行します。
Apple siliconのMacではコンテナがarm64になり、ベンダーがarm64版を提供しないものは非対応として終了状態69を返すことを確かめます。
x86_64での結果は`Integration`で確かめます。

```bash
./scripts/build
docker run --rm -v "$PWD/dist/bashstock.sh:/opt/bashstock.sh:ro" -v "$PWD/test/integration:/opt/integration:ro" \
  ubuntu:24.04 bash -c 'cd /opt/integration && bash docker-package.sh && bash languages.sh'
```
