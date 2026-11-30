# BashStockへのコントリビューション

この文書では、開発環境の準備、検証、実装、PR作成の手順を説明します。

## 開発環境

次のツールはBashStockの開発と検証に使用します。
利用者向けの実行環境は[ライブラリ仕様](docs/specifications/library.md)で定義します。

| ツール | 用途 |
| --- | --- |
| Bash 3.2以上 | ビルドスクリプト、検査スクリプト、テスト、配布物を実行します。 |
| Python 3.6.9以上 | Pythonを使う関数とセットアップを実行します。実装は3.6.9と互換性のある構文・標準ライブラリAPIを使用します。 |
| Git | ソース、履歴、Bats-coreとshdocのサブモジュールを取得します。 |
| just 1.58.0 | 開発コマンドを実行します。 |
| ShellCheck | Bashソースを静的解析します。 |
| GNU Awk（`gawk`） | shdocで関数リファレンスを生成します。 |

## セットアップ

リポジトリを取得し、Bats-coreとshdocのサブモジュールを初期化します。

```bash
git clone https://github.com/yuusakuri/bashstock.git
cd bashstock
git submodule update --init --recursive
```

## 開発コマンド

`just`を引数なしで実行すると、利用できるコマンドを表示します。

| コマンド | 実行内容 |
| --- | --- |
| `just build` | `src/`の実装と`LICENSE`から単一の配布ファイル`dist/bashstock.sh`を生成し、構文を検査します。 |
| `just docs` | `src/`のDocコメントから`docs/reference/functions.md`と`docs/reference/modules/`を生成します。 |
| `just lint` | ソースと配布ファイルのBash構文、ShellCheck、Docコメント、文書の書き方、生成済みリファレンスとの差分、名前付き引数とTab補完の対応、正規表現の判定のサブシェル化、差分の空白エラーを検査します。 |
| `just test` | 配布物を生成してから単体テスト（`test/*.bats`）を実行します。どのOSとCPUでも実行でき、最初に実行環境と、足りないコマンドでスキップするテストを表示します。 |
| `just verify` | 静的検査、配布物の生成、全テストを順に実行します。 |
| `just bump VERSION` | リリース用のブランチとPRを作成します。手順は[リリース手順](docs/how-to/release.md)で説明します。 |

開発では`src/`の名前空間別ファイルと`src/runtime/`の実行制御を編集します。
公開関数は、最上位の名前空間と同じ名前のファイル（`git.commit.create`なら`src/git.sh`）へ置きます。
`scripts/build`が基盤モジュールの結合順を管理し、それ以外のモジュールは名前順に結合します。
生成した`dist/bashstock.sh`は直接編集せず、テストではこの配布ファイルを読み込みます。
`dist/`はローカルとCIで生成するため、Gitの追跡対象には含めません。

## 実装規則

公開関数の名前空間、内部関数、入出力、終了状態は[ライブラリ仕様](docs/specifications/library.md)に従います。
名前付き引数を持つ関数は[名前付き引数とTab補完の仕様](docs/specifications/named-arguments.md)に従います。

- 変数と引数は引用符で囲みます。
- ファイルパスの列挙にはヌル文字区切りを使用します。
- 利用者の入力を`eval`へ渡しません。
- 外部コマンドを使わずに実装できる処理は、Bashの組み込み機能を使用します。
- PythonコードはPython 3.6.9で動作する構文と標準ライブラリAPIに限ります。
- 正規表現の判定は`( [[ ... =~ ... ]] )`のようにサブシェルで行い、呼び出し元の`BASH_REMATCH`を変えません。
- ライブラリの読み込みと公開関数の実行では、呼び出し元のシェルオプション、`IFS`、カレントディレクトリを保持します。
- 新しい動作には正常系と異常系のテストを用意します。
- 単体テストはOSとCPUに依存させず、分岐する関数は`_platform.identifier`や`uname`を置き換えて検査します。実際にマシンを変えるテストは`test/integration/`に置きます。テストの種類と実行環境は[テスト構成](docs/testing/strategy.md)に従います。
- 関数にはライブラリ仕様のDocコメントの規則に従ってshdoc形式のコメントと実行例を付け、変更後は`just docs`で`docs/reference/`を再生成します。

## 文書の書き方

READMEと`docs/`の文書は、次の規則でそろえます。
`just lint`は、空白と1行1文の規則を検査します。

- 日本語で、「です・ます」の文体で書きます。
- 段落は1行に1文で書きます。表と箇条書きの中は、この規則の対象外です。
- 日本語と英数字やコードの間に空白を入れません。
- 冒頭の段落で、その文書が何を説明するかを書きます。
- 用語は「利用者」「アカウント」「実行環境」「コンテナ」にそろえます。
- 新しい文書は、READMEの「ドキュメント」の表へ追加します。

## PRの作成

PRは一つの目的へ絞り、変更後の動作と確認方法を説明します。
ブランチ名、コミットメッセージ、レビュー、マージは[Git規則](https://github.com/yuusakuri/dev-rules/blob/main/guidelines/development/git-guidelines.md)に従います。

```bash
just verify
```
