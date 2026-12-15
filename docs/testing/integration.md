# 統合テストの条件と期待結果

この文書では、OSの設定やソフトウェアの導入を実際に行うテストについて、操作と期待結果を説明します。
実行の契機と手元での実行方法は[テスト構成](strategy.md)を参照してください。

## 実行環境

対象OSの組み合わせと各ジョブの実行条件は、[Integrationワークフロー](../../.github/workflows/installers.yml)に定義しています。

| 環境 | 対象 |
| --- | --- |
| Ubuntu 18.04、20.04、22.04、24.04、26.04のamd64・arm64コンテナ | Docker、公式Node.js、JDK、Go、Rust、Ruby、pipx、VS Code、Google Chrome、Microsoft Edgeの導入・再実行・起動とAPTリポジトリ |
| Ubuntu 20.04、22.04、24.04、26.04のamd64・arm64コンテナ | Claude Desktopの導入・更新とAnthropicのAPTリポジトリ |
| Ubuntu 18.04〜26.04、Fedora 43・44のamd64・arm64コンテナ | Claude Codeの導入・更新とAnthropicのAPT・DNFリポジトリ、Codexの版指定と更新、ChatGPTデスクトップアプリの導入 |
| macOSのGitHub Actions実行環境 | Claude Desktop、Claude Code、Codex、ChatGPTのHomebrew caskによる導入 |
| Ubuntu 18.04〜26.04、Fedora 34・43・44のamd64・arm64コンテナ（別ジョブ） | Flutter SDKの導入・版の切替とLinuxアプリのビルド・起動 |
| Fedora 34、43、44のamd64・arm64コンテナ | Docker、公式Node.js、JDK、Go、Rust、Ruby、pipx、VS Code、Google Chrome、Microsoft Edgeの導入・再実行・起動とDNFリポジトリ |
| Ubuntu 18.04〜26.04、Fedora 34・43・44のamd64・arm64でsystemdをPID 1にしたコンテナ | FedoraではDockerサービスと一般利用者のコンテナ実行、Ubuntuでは`ubuntu.setup`と再ログイン後の設定 |
| Ubuntu 22.04、24.04のamd64・arm64 GitHub Actions実行環境 | Dockerサービス、デーモン、コンテナ実行。DNS管理方式の切替とGoogle Public DNSの設定 |
| macOSのGitHub Actions実行環境 | `mac.setup`と`mac.setup-external`の二度の実行、設定・既定アプリ・導入アプリの確認、Xcode Command Line ToolsとRosetta |
| macOSのGitHub Actions実行環境 | OfficeとTeamsの導入、Wordの単体更新、arm64の実行ファイル |
| macOSのGitHub Actions実行環境 | Android SDK構成要素、AVDの作成・削除。Hypervisor.Frameworkが使える実行環境では起動・停止も確認する |
| Ubuntu 24.04のGitHub Actions実行環境 | Android SDK構成要素、KVMを使うAVDの作成・起動・停止・削除 |
| Ubuntu 18.04〜26.04、Fedora 34・43・44のamd64コンテナ（KVMを渡す） | Android SDK構成要素、KVMを使うAVDの作成・起動・停止・削除。Ubuntu 18.04ではEmulator以外の構成要素の導入と、Emulatorがglibc不足で終了状態69を返すこと。Ubuntu 24.04とFedora 44のarm64コンテナでは、Platform Tools、Build Tools、Emulatorがx86_64版しかないため非対応として終了状態69を返すこと |

Dockerのパッケージ検査では、systemdが動かないコンテナ用にサービス操作を置き換え、パッケージ、実行ファイル、リポジトリには実物を使います。
Dockerサービスは、Ubuntuの実行環境と、systemdをPID 1で動かすFedoraのコンテナで検査します。

## OSとデスクトップの設定

| ID | 条件と操作 | 期待結果 | 実行箇所 |
| --- | --- | --- | --- |
| S01 | sudoを使う一般利用者が、日本語名のXDGディレクトリがある状態で`ubuntu.setup`を二度実行する | 起動ファイルの各行が一つだけで、新しいログインセッションで`.env`の値、`EDITOR`、補完の大文字小文字無視が有効になる | [`ubuntu-setup.sh`](../../test/integration/ubuntu-setup.sh) |
| S02 | S01の後に利用者ディレクトリ、グループ、Git、SSHを確認する | 英語名のリンクが日本語名のディレクトリを指し、既存の内容が残る。新しいセッションで`dialout`に属し、Gitの各設定と`.ssh`の700が設定される | [`ubuntu-setup.sh`](../../test/integration/ubuntu-setup.sh) |
| S03 | GNOMEの入力ソースがJP配列だけの状態で、`ubuntu.setup-desktop`をD-Busセッション内で実行する | 新しいセッションで入力ソースがMozcとUSの順になり、`/etc/default/keyboard`がUS配列になる。BashStockのhwdbのファイルは作られない（変換・無変換はLinuxが最初から扱うため）。Mozcはひらがなで始まり、GNOMEのボタン配置も共通設定になり、GNOMEのアニメーションが無効になる | [`ubuntu-setup.sh`](../../test/integration/ubuntu-setup.sh) |
| S04 | `ubuntu.setup-desktop`が設定したGNOMEのショートカットを、S03の後に`linux.gnome.input-source.set-henkan-mozc-muhenkan-us`でもう一度設定する | GNOMEのショートカットで変換がMozc、無変換がUSを選択し、登録が重複しない | [`ubuntu-setup.sh`](../../test/integration/ubuntu-setup.sh) |
| S05 | S03の後に`keyboard.mozc.config.ime.set-henkan-on-muhenkan-off`を二度実行し、`mozc_emacs_helper`でMozcのサーバーにキーを送る | 変換を押すと、オフ・入力文字なし・入力中・変換中のどの状態でもひらがな入力になり、無変換を押すと、入力文字なし・入力中・変換中のどの状態でもオフになる。半角／全角のオン・オフと、Space（変換）は変わらない。設定ファイルのほかの項目（Spaceの半角）は残る。設定ファイルは、Mozcが読むディレクトリ（Mozc 2.26より前のUbuntu 18.04・20.04では`~/.mozc`、それ以外では`~/.config/mozc`）にある | [`ubuntu-setup.sh`](../../test/integration/ubuntu-setup.sh) |
| P01 | macOS実行環境で、`mac.setup`が呼び出す設定関数（sudoのpassword不要化、環境変数、起動ファイル、`HOMEBREW_CASK_OPTS`、`HOMEBREW_NO_ASK`、Git、キー・Dock・trackpad・ディスプレイ・メニューバーのサウンド・Finder・`mac.setup-hhkb`のウインドウのタイル表示と全画面表示のキー・ターミナルのタブバー、標準アプリの削除、Full Disk Accessの案内、Gatekeeper、フルディスクアクセスの確認、アニメーションの設定、キーボードショートカットの案内）と、`mac.setup-external`の`EDITOR`の設定、全体のGitの除外設定、Xcodeの準備（`xcode.install`。Xcodeが入っている環境なので、選択とライセンスと初回起動だけを行う）を二度実行する。Homebrew・Pythonの導入とquarantine属性の削除はM01に任せる | すべて成功し、二度目も設定が重複しない。sudoはpasswordなしで通る | `CI`の[`macos-preferences.sh`](../../test/integration/macos-preferences.sh) |
| P02 | P01の後にdefaults（アニメーションの設定関数で書いた値を含む）、`DefaultKeyBinding.dict`、起動ファイル、Git設定を読む | 各値が設定どおりで（起動ファイルには`HOMEBREW_NO_ASK`も一行ずつある）、新しいZshとBashのセッションで`.env`の値、`EDITOR`、`HOMEBREW_CASK_OPTS`が有効になる | `CI`の[`macos-preferences.sh`](../../test/integration/macos-preferences.sh) |
| P03 | macOSでcurlの証明書設定を二度実行する | `~/corp-ca.pem`に証明書があり、curlの既定の設定にそのファイルを参照する`cacert`が一行だけある | `CI`の[`macos-preferences.sh`](../../test/integration/macos-preferences.sh) |
| M01 | 使い捨てのmacOS実行環境で`mac.setup`と`mac.setup-external`を順に二度実行する | どちらもすべての手順が成功し、終了状態0を返す。Command Line Toolsが導入済みの実行環境では、最初の手順は何もしない。Hypervisor.frameworkがない実行環境では、`mac.setup-external`がColimaとDocker CLIを起動せずに導入だけして先へ進む。`mac.setup-external`の最後でXcodeが選ばれ、iOSシミュレーターの実行環境がある | [`macos-setup.sh`](../../test/integration/macos-setup.sh) |
| M02 | M01の後に設定と起動ファイルを読む | キー・Dock・trackpadのdefaults、`DefaultKeyBinding.dict`のOption+T、Gitの設定が変わり、新しいZshとBashのセッションで`.env`の値と`EDITOR`が有効になる。起動ファイルの各行は一つだけ | [`macos-setup.sh`](../../test/integration/macos-setup.sh) |
| M03 | M01の後に導入物と既定アプリを確認する | 各formulaとcaskが導入済みで、標準アプリが削除され、アプリにquarantine属性が残らない。既定アプリのなかったMarkdown・JSON・シェルスクリプトはVS Code、MKVはIINA、RARはKekaで開く設定になる（txtやmp4、PNGのように既定アプリがある種類は、LaunchServicesが設定を受け付けても確認する人がいない実行環境では変わらないため記録だけにする）。QMK ToolboxとIINAが起動する | [`macos-setup.sh`](../../test/integration/macos-setup.sh) |
| M04 | QMK Toolboxを現在の版・古い版で指定し、Command Line Toolsを更新し、Rosettaを導入する | 現在の版は成功し、古い版は終了状態69。clangでCプログラムをビルドして実行でき、x86_64のコマンドが動く | [`macos-setup.sh`](../../test/integration/macos-setup.sh) |
| M05 | 使い捨てのmacOS実行環境でOffice一式とTeamsを導入し、Wordを単体で入れ直す | 各アプリの実行ファイルが`arm64`に対応し、Wordの単体導入後も`arm64`で使える | [`microsoft-office-macos.sh`](../../test/integration/microsoft-office-macos.sh) |

## DockerとDNS

| ID | 条件と操作 | 期待結果 | 実行箇所 |
| --- | --- | --- | --- |
| D01 | 対象OSで`docker.versions`を呼ぶ | 導入可能な版が一つ以上返る | [`docker-package.sh`](../../test/integration/docker-package.sh) |
| D02 | 返された最新版を指定して`docker.install`を呼ぶ | 終了状態が0で、導入済みのDocker Engineが指定版と一致する | [`docker-package.sh`](../../test/integration/docker-package.sh) |
| D03 | 同じ版で二度目の導入を行う | 終了状態が0で、版が変わらない | [`docker-package.sh`](../../test/integration/docker-package.sh) |
| D04 | 導入済みのDocker CLI、Compose、Buildxを起動する | 各コマンドが版を表示して終了する | [`docker-package.sh`](../../test/integration/docker-package.sh) |
| D05 | リポジトリ定義と鍵を検査する | 権限が0644で、APTは定義を読み込める | [`docker-package.sh`](../../test/integration/docker-package.sh) |
| D06 | Ubuntuのsystemd上で同じ版を二度導入する | サービスが有効かつ起動中である | [`docker-host.sh`](../../test/integration/docker-host.sh) |
| D07 | Dockerデーモンで`hello-world`を動かす | イメージの取得とコンテナの実行が成功する | [`docker-host.sh`](../../test/integration/docker-host.sh) |
| D08 | 一つ前の版を指定して導入し、最新版を再び指定する | 両方の導入が成功し、各段階で実際の版が指定値と一致する | [`docker-package.sh`](../../test/integration/docker-package.sh) |
| D09 | systemdをPID 1にしたFedoraの各版のコンテナで、sudoを使う一般利用者が最新版を二度導入する（UbuntuのDockerサービスは、Ubuntu 22.04・24.04の実行環境で動く`docker-host.sh`が確かめる） | 導入済みの版が指定値と一致し、サービスが有効かつ起動中である | [`docker-service.sh`](../../test/integration/docker-service.sh) |
| D10 | 導入後に始めたログインセッションで、sudoを使わずに`hello-world`を動かす | 利用者がdockerグループに入り、コンテナの実行が成功する | [`docker-service.sh`](../../test/integration/docker-service.sh) |
| N01 | Ubuntuの実行環境で`net.dns.use-systemd-resolved`と`net.dns.use-google`をそれぞれ二度実行し、systemd-resolvedを再起動する。実行環境の`resolv.conf`は、systemd-resolvedへのリンクの場合と通常のファイルの場合がある | `resolv.conf`がstubを指す。元がリンクならバックアップを作らず、通常のファイルなら一度だけバックアップする。drop-inは0644でsystemd-resolve利用者が読め、再起動後も8.8.8.8・8.8.4.4が設定され、名前解決できる | [`dns-host.sh`](../../test/integration/dns-host.sh) |
| N02 | NetworkManagerを入れ、ダミー接続とWireGuard接続がある状態で`net.dns.use-network-manager`と`net.dns.use-google`を実行し、NetworkManagerを再起動する | `resolv.conf`がNetworkManagerの実行時ファイルを指し、元のリンクがバックアップされる。ダミー接続だけにGoogle Public DNSとignore-auto-dnsが設定され、WireGuard接続と、Dockerが管理するdocker0のDNSは変わらない。再起動後も設定が残る | [`dns-host.sh`](../../test/integration/dns-host.sh) |
| N03 | `net.dns.use-systemd-resolved`で戻す | systemd-resolvedが管理し、Google Public DNSで名前解決できる | [`dns-host.sh`](../../test/integration/dns-host.sh) |
| N04 | DNS管理方式を判別できないコンテナで`net.dns.use-google`を実行する | 終了状態69を返し、設定ファイルを作らない | [IntegrationのDNSジョブ](../../.github/workflows/installers.yml#L189) |

## 言語処理系とFlutter

| ID | 条件と操作 | 期待結果 | 実行箇所 |
| --- | --- | --- | --- |
| J01 | 公式配布物からNode.js 16.20.2を導入し、同じ版で再実行する | 両方成功し、Node.js、npm、Corepack、pnpmが起動する | [`languages.sh`](../../test/integration/languages.sh) |
| J04 | J01のNode.jsでOpenCodeを二度導入する | 両方成功し、`$HOME/.local/bin/opencode --version`が版番号を表示する | [`languages.sh`](../../test/integration/languages.sh) |
| J02 | OSのJDK最新版を導入・再実行し、小さなJavaプログラムをコンパイルして動かす | 版とJAVA_HOMEが一致し、実行結果が期待値になる | [`languages.sh`](../../test/integration/languages.sh) |
| J03 | OSのGoを導入・再実行し、小さなGoプログラムを動かす | 両方成功し、実行結果が期待値になる | [`languages.sh`](../../test/integration/languages.sh) |
| R01 | 公式Rustツールチェーンを導入・再実行し、小さなプログラムをコンパイルして動かす | rustcとcargoが起動し、プログラムが期待値を返す。起動設定を読んだ新しいBashでもcargoが使える | [`languages.sh`](../../test/integration/languages.sh) |
| R02 | Ruby 3.4.5を導入・再実行し、小さなプログラムを動かす | 指定版のRubyとgemが起動し、プログラムが期待値を返す。起動設定を読んだ新しいBashでもRubyが使える | [`languages.sh`](../../test/integration/languages.sh) |
| X01 | Ubuntu 18.04以外でOSのパッケージからpipxを導入・再実行する | 両方成功し、起動設定を読んだ新しいBashの`pipx --version`が最新の提供版と一致し、`pipx list`が動く。pipxで導入したアプリケーションが起動設定のPATHから起動する | [`languages.sh`](../../test/integration/languages.sh) |
| X02 | Ubuntu 18.04で配布元を省略して導入し、続けて`official`を指定して二度導入する | 省略時は終了状態69を返す。`official`ではPython 3.6で動く最新のpipxが入り、`pipx list`が動く | [`languages.sh`](../../test/integration/languages.sh) |
| F01 | Flutterを二度導入し、起動設定を読んだ新しいBashから`flutter`を探す | 導入先の`flutter`が見つかり、最新の安定版を表示し、Dartも起動する | [`flutter.sh`](../../test/integration/flutter.sh) |
| F02 | 一つ前の安定版へ`flutter.use-version`で切り替え、版を省略して`flutter.install`で戻す | 各段階の版が指定どおりになる | [`flutter.sh`](../../test/integration/flutter.sh) |
| F03 | Linux向けアプリを作り、テストを実行し、リリースビルドして仮想ディスプレイで起動する | テストとビルドが成功し、アプリが終了せずに動き続ける。FlutterがLinuxデスクトップに対応しないUbuntu 18.04ではテストまで行う | [`flutter.sh`](../../test/integration/flutter.sh) |
| F04 | arm64のUbuntu 18.04、20.04とFedora 34で導入する | 最新版のDart SDKがglibc 2.34を必要とするため、必要なglibcの版を表示して終了状態69を返し、PATHへ追加しない | [`flutter.sh`](../../test/integration/flutter.sh) |

## デスクトップアプリとAIツール

| ID | 条件と操作 | 期待結果 | 実行箇所 |
| --- | --- | --- | --- |
| V01 | 各OSで版を省略してVS Codeを導入し、`vscode.versions`の最新版を指定して再実行する | 導入済みの版が一覧の最新版と一致し、`code --version`が同じ版を表示する。Ubuntu 18.04ではglibc 2.27で動く1.85系が選ばれる | [`desktop-apps.sh`](../../test/integration/desktop-apps.sh) |
| B01 | 仮想ディスプレイでVS Codeを起動する | VS Codeのウィンドウが表示される | [`desktop-apps.sh`](../../test/integration/desktop-apps.sh) |
| B02 | Google Chromeを導入し、ヘッドレスでHTMLを描画してから仮想ディスプレイで起動する | 描画結果に元の要素が含まれ、ウィンドウが表示される | [`desktop-apps.sh`](../../test/integration/desktop-apps.sh) |
| B03 | amd64でMicrosoft Edgeを導入し、仮想ディスプレイで起動する。arm64では導入を試す | amd64ではウィンドウが表示される。arm64ではMicrosoftがLinux版を公開していないため終了状態69を返す | [`desktop-apps.sh`](../../test/integration/desktop-apps.sh) |
| C01 | Ubuntu 22.04以降でClaude Desktopを二度導入する | 両方成功し、パッケージが導入され、`claude-desktop`コマンドが存在する | [`claude-desktop.sh`](../../test/integration/claude-desktop.sh) |
| C03 | リポジトリ定義と鍵を検査する | 公式手順と同じ定義が一件だけあり、鍵の権限が0644で、`apt-get update`がエラーも警告も出さない | [`claude-desktop.sh`](../../test/integration/claude-desktop.sh) |
| C04 | Ubuntu 20.04で導入する | 終了状態69を返し、リポジトリを登録せず、パッケージも導入しない | [`claude-desktop.sh`](../../test/integration/claude-desktop.sh) |
| C05 | 公開指紋と異なる署名鍵を受け取る | 終了状態65を返し、リポジトリを登録せず、パッケージも導入しない | [`setup.bats`](../../test/setup.bats) |
| I01 | Ubuntu 20.04以降とFedoraでClaude Codeを二度導入する | 両方成功し、`/usr/bin/claude --version`が動く。鍵の権限が0644で、リポジトリの更新がエラーも警告も出さない | [`ai-apps-linux.sh`](../../test/integration/ai-apps-linux.sh) |
| I02 | Ubuntu 18.04でClaude Codeを導入する | 終了状態69を返し、リポジトリを登録しない | [`ai-apps-linux.sh`](../../test/integration/ai-apps-linux.sh) |
| I03 | Codexを二度導入する | 両方成功し、`$HOME/.local/bin/codex --version`が動き、`$HOME/.local/bin`がPATHの設定に入る | [`ai-apps-linux.sh`](../../test/integration/ai-apps-linux.sh) |
| I04 | Ubuntu 24.04以降とFedora 43以降でChatGPTを二度導入する | 両方成功し、パッケージが導入され、`/usr/bin/chatgpt`が存在する。それより古いOSでは終了状態69を返し、パッケージを導入しない | [`ai-apps-linux.sh`](../../test/integration/ai-apps-linux.sh) |
| I05 | macOSでClaude Desktop、Claude Code、Codex、ChatGPTを導入する | `Claude.app`と`ChatGPT.app`が入り、`claude --version`と`codex --version`が動く | [`ai-apps-macos.sh`](../../test/integration/ai-apps-macos.sh) |

## 開発ツールとサービス

| ID | 条件と操作 | 期待結果 | 実行箇所 |
| --- | --- | --- | --- |
| T01 | 各OSでpassを二度導入し、使い捨ての鍵で項目を暗号化して取り出す | 両方の導入が成功し、取り出した値が保存した値と一致する | [`tools.sh`](../../test/integration/tools.sh) |
| T02 | GraphvizとPlantUMLを導入し、DOTとシーケンス図をSVGに変換する | 生成したSVGに図の要素が含まれる | [`tools.sh`](../../test/integration/tools.sh) |
| T03 | GIMPとG'MICプラグインを導入する。OSにプラグインのパッケージがないUbuntu 26.04では、配布元を省略した場合と`official`を指定した場合を試す | `gimp --version`が動き、G'MICがGIMPのプラグインディレクトリに入る。Ubuntu 26.04の省略時は終了状態69、`official`ではamd64にGIMP 3用のプラグインが入り、公式配布物のないarm64では終了状態69を返す | [`tools.sh`](../../test/integration/tools.sh) |
| T04 | UbuntuでURLのdebを導入する | 依存関係を解決して導入され、コマンドが動く | [`tools.sh`](../../test/integration/tools.sh) |
| T05 | Git Credential Managerを二度導入する | 公式配布物の版が動き、Gitのcredential helperに登録される | [`tools.sh`](../../test/integration/tools.sh) |
| T06 | Ubuntuの実行環境でSSHサーバーを二度導入し、鍵でlocalhostに接続する | サービスが有効かつ起動中で、接続したコマンドの結果が返る | [`tools-host.sh`](../../test/integration/tools-host.sh) |
| T07 | Supabase CLIを二度導入し、使い捨てのプロジェクトで`supabase init`・`start`・`status`・`stop`を実行する | すべて成功する | [`tools-host.sh`](../../test/integration/tools-host.sh) |
| T08 | 最新のUbuntu Server ISOを取得する | 公式`SHA256SUMS`と一致したISOが保存される | [`tools-host.sh`](../../test/integration/tools-host.sh) |
| T09 | QMK CLIを二度導入し、ファームウェアの作業ツリーを用意して小さなキーボードのファームウェアをビルドする | 導入と起動確認が成功し、HEXファイルが作られる | [`tools-host.sh`](../../test/integration/tools-host.sh) |
| T10 | 各OSのコンテナでWiresharkを二度導入する | `tshark`が動き、`dumpcap`が`wireshark`グループのもので、現在の利用者がそのグループに入る。Ubuntuでは一般利用者のキャプチャーを許す答えが保存されている | [`tools.sh`](../../test/integration/tools.sh) |
| T11 | 各OSのコンテナでSambaのクライアントを二度導入し、続けてファイルサーバーを二度導入する（systemdがないため、`systemctl`は呼び出しを記録するだけにする） | クライアントだけの段階では`smbclient`が動き、サーバーのpackageは入らない。サーバーの導入では、両方の回でファイルサーバー（Ubuntuは`smbd`、Fedoraは`smb`）の有効化と起動を求め、`testparm`が動く | [`tools.sh`](../../test/integration/tools.sh) |
| T12 | Ubuntuの実行環境でSambaのクライアントを導入し、ファイルサーバーを二度導入して、`smbclient`で匿名で共有の一覧を取る | `smbd`が有効かつ起動中で、一覧に`IPC$`が含まれる | [`tools-host.sh`](../../test/integration/tools-host.sh) |
| T13 | Ubuntuの実行環境でWiresharkを二度導入し、新しいログインで`dumpcap -D`を実行する | 現在の利用者が`wireshark`グループに入り、sudoを使わずにインターフェースの一覧が出る | [`tools-host.sh`](../../test/integration/tools-host.sh) |

## Android SDKと仮想端末

| ID | 条件と操作 | 期待結果 | 実行箇所 |
| --- | --- | --- | --- |
| A01 | 専用のホームとSDKにAndroid CLI、Platform Tools、SDK Platform、Build Tools、Command-line Tools、Emulatorを導入する | 各実行ファイルが起動し、`android.jar`が存在する | [`android-macos.sh`](../../test/integration/android-macos.sh)、[`android-linux.sh`](../../test/integration/android-linux.sh)、[`android-container.sh`](../../test/integration/android-container.sh) |
| A02 | Platform ToolsとBuild Toolsの導入を繰り返す | 二度目も成功し、実行ファイルが使える | [`android-macos.sh`](../../test/integration/android-macos.sh)、[`android-linux.sh`](../../test/integration/android-linux.sh)、[`android-container.sh`](../../test/integration/android-container.sh) |
| A03 | API 35のAVDを作り、同名でもう一度作る | 初回は成功し、二度目は既存のAVDを保持して失敗する | [`android-macos.sh`](../../test/integration/android-macos.sh)、[`android-linux.sh`](../../test/integration/android-linux.sh)、[`android-container.sh`](../../test/integration/android-container.sh) |
| A04 | AVDを起動し、停止して削除する | Androidの起動完了を確認でき、削除後に一覧から消える | [`android-linux.sh`](../../test/integration/android-linux.sh)、[`android-container.sh`](../../test/integration/android-container.sh)、Hypervisor.frameworkが使えるmacOS上の[`android-macos.sh`](../../test/integration/android-macos.sh) |
| A05 | 起動したAVDへ空白を含む名前のファイルを送受信し、画面を保存して再起動する | 内容が一致し、画像が保存され、再起動後に端末が再接続する | [`android-linux.sh`](../../test/integration/android-linux.sh) |
| A06 | arm64のLinuxで`android.sdk.install`を呼ぶ | 終了状態69を返し、Android CLIとSDKディレクトリを作らない | [`android-container.sh`](../../test/integration/android-container.sh) |
| A07 | 不正な引数、未対応CPU、異なるSDKパスを渡す | 対応するエラーを返し、既存の導入先を変更しない | [`android-install.bats`](../../test/android-install.bats)など |

## デバイス名

`CI`は、macOS・Ubuntuの使い捨ての実行環境と、systemdを動かすUbuntu・Fedoraのコンテナで、[デバイス名のシステムテスト](../../test/integration/host-name.sh)を実行します。
大文字と小文字が混在する名前を二度設定し、表示名の表記が保たれ、ネットワーク用の名前だけが小文字になることを確認します。
Linuxではsystemd-hostnamedを再起動した後にも永続名を確認します。
[単体テスト](../../test/host_name.bats)では、不正な名前、権限不足、書き込みの失敗、確認時の不一致と復元も検査します。
