# BashStockのアーキテクチャ

この文書では、ソースから配布ファイルを作る仕組みと、Bash・Zshから関数を実行する仕組みを説明します。
呼び出し側から見た動作は[ライブラリ仕様](../specifications/library.md)で定義します。

## ソースと配布ファイル

| パス | 担当する処理 |
| --- | --- |
| `src/*.sh` | 名前空間ごとに一つのファイルで、文字列、数値、パス、ファイル、時刻、利用者、AWSなどの関数を定義します。 |
| `src/os.sh`、`src/os-darwin.sh`、`src/os-ubuntu.sh`、`src/os-fedora.sh` | OSの判定と、OSごとの内部処理を定義します。 |
| `src/runtime/header.sh` | 多重読み込みを確認し、配布ファイル自身の絶対パスを記録します。 |
| `src/runtime/operations.sh` | 管理者権限のプロセス起動、操作名の対応付け、権限の確認を担当します。 |
| `src/runtime/footer.sh` | 対話型Bashの補完登録と読み込み完了の記録、または内部コマンドの実行を行います。 |
| `src/bashstock.sh` | ライブラリの版を返し、読み込んだ関数のshdocコメントを`bashstock.help.show`で端末に表示します。 |
| `scripts/build` | ソースとライセンス文を結合し、`dist/bashstock.sh`を生成します。 |
| `scripts/docs` | `vendor/shdoc`で`src/`のshdocコメントから`docs/reference/`を生成します。 |
| `install.sh` | GitHub Releaseの配布ファイルを取得し、BashとZshの起動ファイルへ読み込みを登録します。 |

```mermaid
flowchart LR
  Source[機能別ソース]
  Runtime[読み込みと実行の制御]
  License[LICENSE]
  Build[scripts/build]
  File[dist/bashstock.sh]
  Checks[構文検査・静的解析・テスト]
  Release[GitHub Release]
  Source --> Build
  Runtime --> Build
  License --> Build
  Build --> File
  File --> Checks
  Checks --> Release
```

`scripts/build`は、ほかのモジュールが依存する基盤モジュールを固定の順序で結合し、OS別実装の後に残りのモジュールを名前順で結合します。
すべてのOS別実装をファイルへ含め、読み込み時に該当する実装を選びます。
生成した一時ファイルの構文を確認してから、`dist/bashstock.sh`として配置します。
生成に失敗した場合は、既存の配布ファイルを保持します。

関数のshdocコメントを含めるため、`bashstock.help.show`は配布ファイルだけで関数の説明を表示できます。
`dist/`はローカルとCIで生成します。

## BashとZshへの登録

`install.sh`は、通常のBashの起動用に`~/.bashrc`、ログイン起動用に既存の`~/.bash_profile`または`~/.bash_login`へ読み込みを登録します。
どちらのログイン用ファイルもなければ`~/.bash_profile`を作り、既存の`~/.profile`と`~/.bashrc`を順に読み込みます。
`~/.profile`の読み込みでBashStockがすでに読み込まれていた場合は、そこから`~/.bashrc`も読み込んだものとして繰り返しを避けます。

Zshでは`${ZDOTDIR:-$HOME}/.zshrc`に`bashstock.zsh`を登録します。
`bashstock.zsh`は公開関数と同じ名前の関数を用意し、呼び出すたびに別プロセスのBashで`bashstock.sh`を読み込みます。
Bash側の`_bashstock.run-for-zsh`は、関数が変更した環境とカレントディレクトリをZshで読み込める形式にして一時ファイルへ書き出します。
ZshはBashの終了後にそのファイルを読み込み、削除します。
一時ファイルを使う方法なら、関数が始めたバックグラウンド処理が書き出し先を開いたままでも、Zshの呼び出しは完了できます。
`security.sudo.start-keep-alive`は、Zshが`BASHSTOCK_CALLER_PID`で渡したIDから呼び出し元の終了を検知します。

## 管理者権限の実行

ファイル更新などで使う`_bashstock.run-as-root`は、読み込み時に記録した配布ファイルの絶対パスを`shell.command.run-as-root`へ渡し、別のBashプロセスでそのファイルを実行します。

```mermaid
flowchart LR
  Public[公開関数]
  Wrapper[_bashstock.run-as-root]
  Runner[shell.command.run-as-root]
  Process[同じbashstock.shを別プロセスで実行]
  Dispatch[操作名・権限・引数の検査]
  Operation[ファイル操作またはOS別処理]
  Public --> Wrapper --> Runner --> Process --> Dispatch --> Operation
```

内部の実行形式は`bash bashstock.sh --internal-root 操作名 引数`です。
実行側で固定の一覧から操作を選び、読み込み時と同じ処理を使います。
認証を求められる条件と失敗時の終了状態は、[ファイル更新と権限の仕様](../specifications/library.md#ファイル更新と権限)を参照してください。

配布前の確認と公開の流れは、[テスト構成](../testing/strategy.md)と[リリース手順](../how-to/release.md)を参照してください。
