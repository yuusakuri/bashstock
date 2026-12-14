# BashStock

BashStockは、macOS、Ubuntu、FedoraのBashスクリプトと対話型Bashから読み込んで使う関数ライブラリです。
文字列、パス、ファイル、時刻、OS設定、パッケージ導入、Git、Android機器の操作などを、同じ名前規則と終了状態で呼び出せます。

配布物は単一のファイル`bashstock.sh`です。
各関数は説明、引数、終了状態、例を持ち、端末からも参照できます。

## インストール

次の1行を端末で実行します。
初回はインストール、2回目以降は最新の公開リリースへの更新になります。

```bash
curl -fsSL https://raw.githubusercontent.com/yuusakuri/bashstock/main/install.sh | bash
```

新しく開いたBashとZshの端末から、すべての公開関数を使えます。
特定の版を指定する場合は、末尾を`bash -s -- --version VERSION`とします。
インストーラーは公開リリースを取得します。

インストーラーで導入したBashStockは、次の関数で最新の公開リリースへ更新できます。
更新した関数は、新しく開いた端末で使えます。

```bash
bashstock.update
```

対話型BashではTab補完も有効になります。
Bashの通常起動とログイン起動、Zshの起動に必要な読み込み行はインストーラーが登録します。
ログイン用の`.bash_profile`を新しく作る場合は、`.profile`と`.bashrc`も読み込むようにします。
`.profile`がすでに`.bashrc`を読み込んでいれば、二度は読み込みません。
Zshの関数は別プロセスのBashで動作します。
関数が変更・追加・削除したエクスポート済みの環境変数とカレントディレクトリは、呼び出しの後にZshへ反映されるため、`env.dotenv.import`や`android.device.set-default`もBashと同じ結果になります。
エクスポートしないシェル変数やシェルのオプションは反映されません。
Zshから`security.sudo.start-keep-alive`を呼び出すと、そのZshが終了するまで認証を更新し続けます。
端末から管理者権限が必要な関数を呼び出すと、BashとZshのどちらでも必要に応じてsudoのパスワード入力を求めます。
標準入力がパイプでも、制御端末があれば認証入力を利用できます。
制御端末がない場合は、認証が必要なら入力を待たず終了状態77を返します。

`bashstock.sh`には全機能とMIT Licenseの本文が含まれ、単独で配置できます。
読み込んでいるBashStockのバージョンは、`bashstock.version`で確かめられます。

```bash
bashstock.version
```

自動化で使用するバージョンを固定する場合は、特定のリリースから取得した`bashstock.sh`をスクリプトと一緒に管理します。
配布ファイルの実行権限は必要ありません。

## 使い方

公開関数は名前空間を含む名前で呼び出します。
結果は標準出力へ書かれ、成否は終了状態で返ります。

```bash
string.upper 'hello'
path.normalize './foo/../bar'
regex.is-match 'v1.2.3' '^v[0-9]+' && printf 'version tag\n'
```

複数の設定値を受け取る関数は、`--name VALUE`形式の名前付き引数を使います。
対話型Bashでは、引数名と一部の値をTab補完できます。

```bash
archive.compress-tar-gzip --output backup.tar.gz Documents Pictures
```

公開関数の名前は`bashstock.help.search`で正規表現検索できます。
結果には一致する関数名が1行に1件並びます。

```bash
bashstock.help.search '^docker\..*\.install$'
```

関数の説明、引数、終了状態、例は、読み込んだ後に`bashstock.help.show`で表示できます。

```bash
bashstock.help.show string.trim
```

実装のコードは`bashstock.help.source`で、説明のコメントごと表示できます。
1行目に、定義のあるファイルと行番号が出ます。
ファイルと行番号だけが必要なときは`bashstock.help.location`を使い、エディターでその場所を開けます。
Zshでは関数がBashを呼び出すだけなので、`type`では中身が見えませんが、`bashstock.help.source`ならBashで動くコードを表示します。

```bash
bashstock.help.source mac.setup | less
code -g "$(bashstock.help.location mac.setup)"
```

## デバイス名

macOS、Ubuntu、Fedoraのデバイス名は、次の関数で設定します。
名前には1〜63文字の半角英字（大文字・小文字）・数字・ハイフンを使い、先頭と末尾は英字か数字にします。

```bash
system.set-host-name Workstation-01
system.host-name
```

`mac.setup`、`ubuntu.setup`、`fedora.setup`は、Gitの設定の前にデバイス名を聞きます。
`HOST_NAME=Workstation-01`のように環境変数で渡すと聞かれず、何も入力せずにEnterを押すと今の名前のままです。

表示用の名前は入力どおりの`Workstation-01`を保持します。
macOSではComputerName、UbuntuとFedoraではprettyに設定します。
ネットワーク用の名前は小文字の`workstation-01`にします。
macOSではLocalHostNameとHostName、UbuntuとFedoraではstaticとtransientに設定し、`system.host-name`もこの小文字の名前を返します。
Ubuntuの既存の`127.0.1.1`の名前も追従し、別名やコメントは保持します。

## ディスプレイ

macOS、Ubuntu、Fedoraで、ディスプレイをミラー（全部に同じ画面）か拡張（並べて広く使う）にします。

```bash
display.set-mode          # ミラー
display.set-mode extend   # 拡張
```

macOSのミラーは、画面がいちばん大きい外部ディスプレイを元にし、そのディスプレイのデフォルトの解像度を保ちます。
内蔵ディスプレイは、同じ画面を縮小して表示します。
UbuntuとFedoraのミラーは、すべてのモニターが対応する解像度のうち最大のものを使います。
GNOMEは変更のあとに設定を保持するか確認するため、「変更を保持」を選びます。
`mac.setup`は、`display.set-mode`でミラーにします。

## スピーカーとマイク

スピーカーやマイクをつないでも音がそちらから出ない（入らない）ときは、サウンドの設定画面を開きます。
macOS、Ubuntu、Fedoraで使えます。

```bash
sound.open-settings          # サウンド設定の先頭
sound.open-settings output   # 出力
sound.open-settings input    # 入力
```

開く前に、現在の出力と入力の機器名を表示します。
Zoom、Teams、ブラウザなどはアプリの中で機器を選ぶため、アプリの設定も確認します。
UbuntuとFedoraでは、出力と入力が同じページにあるため、どの引数でもサウンド設定を開きます。
macOSの`mac.setup`は、メニューバーにサウンドを常に表示し（`mac.menu-bar.show-sound`）、クリック1回で出力の機器を選べるようにします。

## iOSアプリのビルドと配布

`.xcworkspace`か`.xcodeproj`のあるフォルダで、スキームを指定して実行します。
ビルドの中間ファイルは、そのフォルダの`build/DerivedData`に置きます。
`xcbeautify`が入っていれば、`xcodebuild`の出力を読みやすくして表示します。

```bash
ios.schemes                           # スキームの一覧
ios.build MyApp                       # シミュレーター向けにビルド
ios.test MyApp                        # シミュレーターでテスト
ios.simulator.run MyApp               # シミュレーターで起動
ios.device.list                       # 実機の一覧
ios.device.install MyApp "iPhone"     # 実機にインストール（IOS_DEVICEがあれば名前は省略可）
ios.device.run MyApp "iPhone"         # 実機にインストールして起動
ios.archive MyApp                     # 配布用のアーカイブ（build/MyApp.xcarchive）
ios.export build/MyApp.xcarchive ExportOptions.plist   # IPAの書き出し（build/export）
ios.upload build/export/MyApp.ipa     # App Store Connectへアップロード
```

`adb`の`shell`、`pull`、`push`などに当たる関数もあります。
シミュレーターは起動中のもの（または`IOS_SIMULATOR`）、実機は`IOS_DEVICE`を使います。

```bash
cd "$(ios.simulator.container com.example.MyApp)"                # アプリのデータフォルダ（adb shell）
ios.simulator.pull com.example.MyApp Documents/app.sqlite        # adb pull
ios.simulator.push com.example.MyApp seed.sqlite Documents/      # adb push
ios.simulator.screenshot                                         # adb exec-out screencap
ios.simulator.open-url myapp://item/42                           # adb shell am start -d
ios.simulator.logs MyApp                                         # adb logcat
ios.device.files com.example.MyApp                               # adb shell ls
ios.device.pull com.example.MyApp Documents/app.sqlite           # adb pull
ios.device.push com.example.MyApp seed.sqlite Documents/app.sqlite   # adb push
```

シミュレーターは、`IOS_SIMULATOR`か、最新のiOSの最初のiPhoneを使います。
フォルダにワークスペースやプロジェクトが複数あるときは、`IOS_PROJECT`で指定します。
アップロードには、App Store ConnectのAPIキーの`ASC_KEY_ID`と`ASC_ISSUER_ID`を設定し、キーファイルを`~/.appstoreconnect/private_keys`に置きます。

## macOSの初期設定とアカウント作成

組織のCA証明書が必要なネットワークでは、管理者から受け取った信頼できる証明書を登録してからセットアップを実行します。
`security.certificate.install-ca`は必要に応じてsudoの認証を求め、macOSのシステムキーチェーンへ登録します。

```bash
security.certificate.install-ca ./organization-root-ca.crt
mac.setup
```

`mac.setup`は、最初にXcode Command Line Toolsをソフトウェアアップデートから導入します。
Appleは新しいmacOSにしかCommand Line Toolsを提供しないため、macOSが古くて見つからない場合は、何も変えずにシステム設定のソフトウェアアップデートを開いて終了します。
macOSを更新してから、もう一度実行します。
続けて、現在の利用者のsudoをパスワードなしで実行できるように設定し、設定後もその状態を維持します。
Ubuntuの`ubuntu.setup`とFedoraの`fedora.setup`も、最初に同じ設定をします。
`mac.setup`は、Homebrewの導入前にシステムキーチェーンとシステムルートの認証局証明書を`~/corp-ca.pem`に書き出し、curlが参照するように設定します。
終わりに、作るキーボードショートカットが一覧にあれば、ショートカットアプリを開いて手順を表示します（今は一覧が空です）。
アニメーションを無効にする前に、ターミナルにフルディスクアクセスがあるかを確かめます。
ない場合はシステム設定を開き、オンにしてEnterを押すまで待ちます。
それでも有効にならない場合は、ターミナルを開き直してからもう一度実行するよう表示して終了します。
どの手順も失敗した時点で終了し、失敗した手順を表示します。
原因を直してからもう一度実行すると、成功済みの設定は重複せずに最初から実行し直します。
Homebrewのインストーラーや`brew install`の確認（`Press RETURN/ENTER`や`[y/n]`）は表示せずに進みます。
`brew`が確認しない設定（`HOMEBREW_NO_ASK=1`）は起動ファイルにも書き込むため、以後の`brew install`や`brew upgrade`も確認なしで実行します。
証明書の検証に失敗した場合は、信頼するCA証明書を登録してから同じコマンドを実行します。

macOSの自動画面ロックは、画面が消えるかスクリーンセーバーが始まってからパスワードを求める設定です。
次の関数で無効化や有効化ができ、実行時には現在の利用者のログインパスワードを求めます。

```bash
system.disable-auto-lock      # 自動画面ロックを無効にする
system.enable-auto-lock       # すぐにパスワードを要求する
system.enable-auto-lock 300   # 5分後にパスワードを要求する
```

yuusakuri/qmk_firmwareのHHKBを使う場合は、`mac.setup-hhkb`も実行します。

```bash
mac.setup-hhkb
```

右Control＋Fn＋`;` `'` `[` `/`で、ウインドウを左半分・右半分に配置し、画面全体に広げ、前のサイズに戻せるようになります（macOSが受け取るのはControl＋Option＋Command＋矢印です）。
F11は、全画面表示を切り替えます。
macOSのキー設定は内蔵キーボードにも効き、既定のキーを変えるため、`mac.setup`とは分けています。
Control＋矢印は、操作スペースの切り替えとMission ControlというmacOSの既定のままです。
設定より前に開いていたアプリは、開き直すと新しいキーが使えます。

ログインできる管理者アカウントは、ログイン名と表示名を指定して作成します。
引数を省略すると使い方を表示し、パスワードの入力を終えると作成結果を表示します。

```bash
user.create-login alice 'Alice Example'
```

作成するアカウントは、OSの初期設定で最初に作るアカウントと同様に、ホームディレクトリ、パスワード、sudoを使える管理者権限を持ちます。
macOSでは、実行元の管理者がSecure Tokenを持つ場合、その管理者のパスワード入力によって新しいアカウントにもSecure Tokenを付与します。
Secure TokenはFileVaultでディスクのロックを解除する際に必要な資格です。
付与できなかった場合は、その旨を表示します。

## 対応環境

| 対象 | 対応範囲 |
| --- | --- |
| シェル | Bash 3.2以上 |
| Python | 3.6.9以上 |
| OS | macOS（Apple silicon、最新のメジャーリリース）、Ubuntu、Fedora |

macOSの関数は、最新のメジャーリリースでの設定のキー、ファイルの場所、画面の動きに合わせています。
古いリリース向けの代わりの処理は持ちません。

外部コマンドを使う関数は、そのコマンドがない場合に終了状態69を返します。
必要なコマンドとOSは、[関数リファレンス](docs/reference/functions.md)の各関数の終了状態に記載しています。

## ドキュメント

| 文書 | 内容 |
| --- | --- |
| [関数リファレンス](docs/reference/functions.md) | 公開関数の一覧と、名前空間ごとの引数、出力、終了状態、例です。 |
| [ライブラリ仕様](docs/specifications/library.md) | 読み込み、名前空間、Docコメント、入出力、終了状態、シェル状態の契約です。 |
| [名前付き引数とTab補完の仕様](docs/specifications/named-arguments.md) | 引数の表記と補完関数の契約です。 |
| [アーキテクチャ](docs/explanation/architecture.md) | ソース、配布物、モジュール、OS別実装の関係です。 |
| [テスト構成](docs/testing/strategy.md) | 単体テスト、システムテスト、統合テストの置き場所、実行環境、契機です。 |
| [統合テストの条件と期待結果](docs/testing/integration.md) | 導入関数や設定関数を実際の環境で検査する条件と期待結果です。 |
| [HHKBのIME設定](docs/how-to/qmk-ime-keys.md) | [yuusakuri/qmk_firmware](https://github.com/yuusakuri/qmk_firmware)のHHKB（`hhkb/ansi`）で、左右Altの単押しを英数入力と日本語入力に設定します。Windows／Linux用とmacOS用のレイヤーの切り替え方法も説明します。 |
| [リリース手順](docs/how-to/release.md) | リリース用のPRからGitHub Releaseへ配布物を公開する手順です。 |

関数の選定根拠は、[bash-commons](docs/explanation/function-selection/bash-commons.md)、[Lobash](docs/explanation/function-selection/lobash.md)、[Pure Bash Bible](docs/explanation/function-selection/pure-bash-bible.md)、[util-scripts](docs/explanation/function-selection/util-scripts.md)、[PSWinUtil](docs/explanation/function-selection/pswinutil.md)ごとに整理しています。

## 貢献方法

開発環境、開発コマンド、実装規則、PRの作成方法は[CONTRIBUTING.md](CONTRIBUTING.md)を参照してください。
脆弱性の報告方法は[SECURITY.md](SECURITY.md)に記載しています。

## ライセンス

BashStockは[MIT License](LICENSE)で提供します。
開発に使うBats-coreとshdocのライセンス本文は、それぞれ`vendor/bats-core`と`vendor/shdoc`に格納されています。
