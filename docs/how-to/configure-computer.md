# BashStockで端末を設定する

このガイドでは、端末の初期設定と、必要な項目だけを設定する方法を説明します。
実行前に[インストールと使い方](install-and-use.md)に沿ってBashStockを利用できる状態にしてください。

## macOSをセットアップする

`mac.setup`は、Homebrewの導入、Git、キーボード、ディスプレイ、Finderなどの設定をまとめて行います。
現在の利用者のsudoをパスワードなしで使えるようにし、iMovie、Pages、GarageBand、Keynote、Numbersなどを削除します。
また、macOSアップデートの自動インストールを無効にし、`/Applications`内のアプリから隔離属性を削除します。
その後、Gatekeeperで「すべてのアプリケーションを許可」する設定へ案内します。
以後のHomebrewの操作でもインストール前などの確認を省くように設定します。
実行前に、全手順と対象を`bashstock.help.show mac.setup`で確認してください。

組織のCA証明書が必要なネットワークでは、管理者から受け取った証明書を先に登録します。
この関数は証明書をmacOSのシステムキーチェーンに登録するため、必要に応じてsudoの認証を求めます。

```bash
security.certificate.install-ca ./organization-root-ca.crt
```

```bash
mac.setup
```

セットアップはXcode Command Line Toolsの導入から始まります。
ソフトウェアアップデートにCommand Line Toolsが表示されない場合は、案内に従ってmacOSを更新し、もう一度実行します。
Homebrewの導入前には、システムとシステムルートのキーチェーンから信頼済みのTLS認証局証明書を`~/corp-ca.pem`に書き出し、curlの設定にそのファイルを登録します。
証明書を後から登録・更新した場合や、curlの設定だけを行いたい場合は、次の関数を実行します。

```bash
security.certificate.configure-curl
```

セットアップ中にフルディスクアクセスを求められたら、システム設定で利用中のターミナルを許可し、案内に従います。
許可が反映されない場合は、ターミナルを開き直してから`mac.setup`を再実行します。
手順が途中で失敗した場合は、表示された原因を解消して再実行すると、成功済みの設定も重複せずに適用されます。

Xcodeや開発ツール、外部アプリもまとめて導入するときは、`mac.setup`の完了後に次の関数を実行します。
Xcodeが未導入なら、途中で開くApp Storeでインストールします。

```bash
mac.setup-external
```

UbuntuとFedoraでは、それぞれ`ubuntu.setup`と`fedora.setup`を使います。
どちらも現在の利用者がsudoをパスワードなしで使えるようにします。
導入するものや設定の範囲は、実行前に各関数のヘルプで確認してください。

## macOSでOfficeとTeamsを更新する

更新対象のアプリを閉じ、必要なコマンドを選んで実行します。
署名を確認したMicrosoftのパッケージを使い、インストール時に管理者権限が必要です。

| コマンド | インストールまたは更新するアプリ |
| --- | --- |
| `microsoft-office.install` | Word、Excel、PowerPoint、Outlook、OneNote、Microsoft AutoUpdate、Teams |
| `microsoft-office.install word` | Word |
| `microsoft-teams.install` | Teams |

## デバイス名を設定する

macOS、Ubuntu、Fedoraで、デバイスの表示名とネットワーク用の名前を設定します。
名前は1〜63文字で、半角英字・数字・ハイフンを使い、先頭と末尾は英字か数字にします。

```bash
system.set-host-name Workstation-01
system.host-name
```

表示名には`Workstation-01`の大文字・小文字をそのまま使います。
ネットワーク用の名前と`system.host-name`の出力は、小文字の`workstation-01`です。
Ubuntuでは`/etc/hosts`に既存の`127.0.1.1`の名前があれば更新し、別名やコメントは保持します。

`mac.setup`、`ubuntu.setup`、`fedora.setup`は、Gitの設定の前にデバイス名を求めます。
`HOST_NAME=Workstation-01`のように環境変数で指定でき、入力を求められたときに何も入力せずEnterを押すと現在の名前を保持します。

## ディスプレイとサウンドを設定する

macOSと、Ubuntu・FedoraのGNOMEデスクトップで使えます。
使いたい表示に合わせて次のコマンドを選びます。
`mac.setup`を実行するとミラー表示になります。

| コマンド | 表示 |
| --- | --- |
| `display.set-mode` | 同じ画面をすべてのディスプレイに映す |
| `display.set-mode extend` | 複数のディスプレイで画面を広げる |

ミラー表示では、macOSは最も大きい外部ディスプレイの既定の解像度を使い、内蔵ディスプレイは同じ画面を縮小して表示します。
UbuntuとFedoraでは、すべてのディスプレイが対応する中で最も高い解像度を使います。
GNOMEで確認画面が表示されたら「変更を保持」を選びます。

スピーカーやマイクを切り替える場合は、次のコマンドでサウンド設定を開きます。
開く前に現在の入出力機器が表示されます。

```bash
sound.open-settings          # サウンド設定の先頭
sound.open-settings output   # 出力
sound.open-settings input    # 入力
```

UbuntuとFedoraでは、入出力は同じ設定ページにあります。
`mac.setup`を実行したMacでは、メニューバーのサウンドアイコンから出力先も選べます。
ZoomやTeamsなどで音が切り替わらない場合は、そのアプリの入出力設定も確認してください。

## 自動画面ロックを切り替える

画面が消えるかスクリーンセーバーが始まったときに、再開時のパスワードを求めるかどうか設定できます。
Macでは、次のコマンドを実行すると現在の利用者のログインパスワードを求められます。

| コマンド | パスワードを求めるタイミング |
| --- | --- |
| `system.disable-auto-lock` | 自動では求めない |
| `system.enable-auto-lock` | 画面が消えるかスクリーンセーバーが始まるとすぐ |
| `system.enable-auto-lock 300` | 画面が消えるかスクリーンセーバーが始まってから5分後 |

同じコマンドは、UbuntuとFedoraのGNOMEデスクトップでも使えます。

## ログイン用のアカウントを作る

macOS、Ubuntu、Fedoraでは、ログイン名と表示名を指定してローカルの管理者アカウントを作成できます。
引数を省略すると使い方を表示し、両方を指定すると新しいアカウントのパスワードを端末で求めます。

```bash
user.create-login alice 'Alice Example'
```

新しいアカウントにはホームディレクトリとsudoを使う権限があります。
macOSで作成元の管理者がSecure Tokenを持つ場合は、その管理者のパスワードを入力すると新しいアカウントにもSecure Tokenが付与されます。
Secure TokenはFileVaultでディスクのロックを解除するために使い、付与できなかった場合は結果が表示されます。
