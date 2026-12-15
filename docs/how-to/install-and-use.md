# BashStockのインストールと使い方

このガイドでは、BashStockを端末やスクリプトで使い、公開関数を調べる方法を説明します。
対応するOS、Bash、Pythonの範囲は[ライブラリ仕様](../specifications/library.md#対応する実行環境)に記載しています。

## 端末にインストールする

次のコマンドで最新の公開リリースをインストールします。

```bash
curl -fsSL https://raw.githubusercontent.com/yuusakuri/bashstock/main/install.sh | bash
```

新しい端末を開き、`bashstock.version`で読み込まれた版を確かめます。

版を指定するときは、次の例の`0.12.0`を使用したい版に置き換えます。

```bash
curl -fsSL https://raw.githubusercontent.com/yuusakuri/bashstock/main/install.sh |
  bash -s -- --version 0.12.0
```

インストーラーは、既定で`~/.local/share/bashstock`に配布ファイルを置き、BashとZshの起動ファイルに読み込みを登録します。
`XDG_DATA_HOME`を設定している場合は、そのディレクトリの下の`bashstock`に配置します。

インストーラーで導入したBashStockは、`bashstock.update`で最新の公開リリースへ更新できます。
更新後は新しい端末を開きます。

## Bashスクリプトで版を固定する

使用する版の[GitHub Release](https://github.com/yuusakuri/bashstock/releases)から`bashstock.sh`を取得し、スクリプトと一緒に管理します。
配布ファイルには全関数とライセンスが含まれ、`source`で読み込めるため実行権限は不要です。

```bash
#!/usr/bin/env bash
source "$(dirname -- "${BASH_SOURCE[0]}")/bashstock.sh" || exit "$?"
string.upper 'hello'
```

## 関数を呼び出す

関数は`string.upper`や`path.normalize`のように、名前空間を含む名前で呼び出します。
結果を文字列で返す関数は標準出力に書き、呼び出しの成否は終了状態で返します。

```bash
path.normalize './foo/../bar'
regex.is-match 'v1.2.3' '^v[0-9]+' && printf 'version tag\n'
```

名前付き引数を受け取る関数は、`--name VALUE`の形式で設定値を指定します。
対話型Bashでは、公開関数の名前、名前付き引数、一部の引数値をTabで補完できます。

```bash
archive.compress-tar-gzip --output backup.tar.gz Documents Pictures
```

管理者権限が必要な関数は、制御端末があれば、標準入力がパイプの場合も必要に応じてsudoの認証を求めます。
制御端末がなく認証を確認できない場合は、入力を待たずに終了状態77を返します。
必要なコマンドや対応OSは、[関数リファレンス](../reference/functions.md)で各関数の終了状態を確認してください。

## 関数と実装を調べる

`bashstock.help.search`は公開関数名を正規表現で検索し、一致した名前を1行ずつ表示します。
`bashstock.help.show`は関数の説明、引数、終了状態、実行例を表示します。

```bash
bashstock.help.search '^docker\..*\.install$'
bashstock.help.show string.trim
```

`bashstock.help.source`は、定義のあるファイルと行番号に続いて、Docコメントと実装を表示します。
`bashstock.help.location`は、エディターなどへ渡せるようにファイルと行番号だけを表示します。
Zshからも、これらの関数で実際に動くBashのコードを調べられます。

```bash
bashstock.help.source mac.setup | less
code -g "$(bashstock.help.location mac.setup)"
```
