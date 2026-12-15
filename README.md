# BashStock

BashStockは、文字列やファイルの処理、OSの設定、開発ツールの導入などに使えるBashの関数ライブラリです。
macOS、Ubuntu、Fedoraで使え、インストーラーで導入するとBashとZshの端末から呼び出せます。

## インストールと更新

次のコマンドを端末で実行し、新しい端末を開きます。

```bash
curl -fsSL https://raw.githubusercontent.com/yuusakuri/bashstock/main/install.sh | bash
```

インストール後は、次の関数で最新の公開リリースへ更新できます。
更新した関数を使うには、新しい端末を開きます。

```bash
bashstock.update
```

## 最初の使い方

```bash
string.upper 'hello'              # HELLO
bashstock.help.show string.upper  # 引数、終了状態、実行例を表示
```

Bashスクリプトでは、リリースに添付された`bashstock.sh`を`source`で読み込んで使います。
スクリプトと一緒に配布ファイルを管理すると、使用する版を固定できます。

## ドキュメント

- [インストールと使い方](docs/how-to/install-and-use.md)では、版の指定、スクリプトからの読み込み、関数の探し方を説明します。
- [端末の設定](docs/how-to/configure-computer.md)では、macOSの初期設定、証明書、デバイス名、ディスプレイ、画面ロックを扱います。
- [関数リファレンス](docs/reference/functions.md)では、公開関数の引数、出力、終了状態、実行例を確認できます。
- [ドキュメント一覧](docs/README.md)には、iOS、HHKB、開発、テスト、リリースの文書があります。

開発に参加する場合は、[コントリビューションガイド](CONTRIBUTING.md)を参照してください。
脆弱性の報告方法は[SECURITY.md](SECURITY.md)に記載しています。

## ライセンス

BashStockは[MIT License](LICENSE)で提供します。
