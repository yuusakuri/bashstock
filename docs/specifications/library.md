# BashStockライブラリ仕様

この文書は、BashStockの実行環境、読み込み、関数名、入出力、終了状態を定義します。

## 対応する実行環境

配布物の公開APIは次の環境で動作します。
関数ごとの外部コマンドは、呼び出された関数が実行前に確認します。

| 対象 | 対応範囲 |
| --- | --- |
| シェル | Bash 3.2以上 |
| Python | 3.6.9以上 |
| OS | macOS（Apple silicon、最新のメジャーリリース）、Ubuntu、Fedora |

Linux向けの導入関数は、Fedora 34と、Ubuntu 18.04以降のすべてのLTSメジャー版で、実行中のOSに適合するソフトウェアを導入して動作させます。
Ubuntuの対象は18.04、20.04、22.04、24.04、26.04と、それ以降のLTSメジャー版です。
版を省略した場合は、そのOSで動作する最新安定版を選びます。
版を指定した場合も、依存パッケージと実行環境に適合することを確認します。

## 読み込み

利用者は単一の配布ファイル`bashstock.sh`を`source`します。
このファイルには関数定義、OS別実装、管理者権限の実行処理、MIT Licenseの本文が含まれます。
ほかのソースファイルや内部コマンドを配置する必要はありません。

読み込み処理は、関数の定義、実行中のOSに対応する実装の選択、自身の絶対パスの記録を行います。
通信、入力待ち、権限昇格は行わず、正常時は出力を書きません。
自身のパスを取得できない場合は終了状態66を返し、読み込み済みとして記録しません。
外部の`BASHSTOCK_ROOT`や`_BASHSTOCK_FILE`によって、読み込み先や記録するパスは変わりません。

同じシェルで2回目以降に読み込んだ場合は、最初に定義した関数と、その後に設定した補完を保持して終了状態0を返します。
読み込み済みの状態は、すべての定義が完了した時点で記録します。

対話型Bashでは、最初の読み込み時にTab補完を自動で登録します。
非対話型Bashでは自動登録しません。
読み込み後に補完用の関数を定義した場合は、`arg.completion.register-all`を呼び出して登録できます。

## 公開関数の名前空間

公開関数は`domain.action`、または`domain`と`action`の間に`category`を置いた`domain.category.action`で命名します。
`category`の下位概念にも同じ条件を満たす下位概念がある場合は、`domain.category.category.action`のように`category`を重ねます。
名前空間の各要素と関数名には小文字の`kebab-case`を使用し、要素の間を`.`で区切ります。

区切りに`::`を使用しない理由は、Bashの補完が`COMP_WORDBREAKS`に含まれる`:`で単語を分割し、関数名の補完で`:`をエスケープして、それ以降の補完が働かなくなるためです。
`.`は単語の区切りに含まれないため、名前空間を含む関数名を先頭から補完できます。

`domain`は、関数が主に扱う値、資源、または機能を単数形の名詞で表します。
`action`は、処理を表す動詞句、述語、または取得する値を表す名詞句です。

`domain`ごとに一つのモジュール`src/<domain>.sh`を持ち、その`domain`の公開関数と内部関数をすべてそのモジュールへ置きます。
複数の`domain`で共有する内部関数だけを持つモジュール（`package`など）は、公開関数を持ちません。

`category`は、`domain`が所有する下位概念に独自の操作や値があり、その下位概念を示さないと関数名の意味が失われる場合に使用します。
関数の個数だけを基準に階層を増やさず、同じ下位概念に属する公開関数へ同じ`category`を使用します。

| 関数 | 区切り方 |
| --- | --- |
| `string.upper` | 文字列そのものを変換するため、`string`の直下に置きます。 |
| `path.config-home` | パスとして返す一つの値を表すため、`path`の直下に置きます。 |
| `git.commit.edit-via-rebase` | Gitが所有するコミットを操作し、ブランチ、差分、stashとは異なる語彙を持つため、`commit`を下位概念にします。 |
| `arg.completion.dispatch` | 引数処理が所有する補完機構を操作するため、`completion`を下位概念にします。 |
| `android.device.bootloader.enter` | 接続した機器が所有するブートローダーを操作し、画面やパーティションとは異なる操作を持つため、`device`の下に`bootloader`を置きます。 |

### 関数名

| 種類 | 規則 | 例 |
| --- | --- | --- |
| 値の取得 | `get-`を付けず、値を表す名詞句を使用します。 | `system.host-name` |
| 状態の述語 | `is-`で始め、終了状態で真偽を返します。 | `path.is-directory` |
| 存在の述語 | `exists`を使用します。 | `shell.command.exists` |
| ファイルやディレクトリの確保 | 存在しない場合に作成する操作には`ensure`を使用します。 | `file.ensure`、`dir.ensure` |
| 関係の述語 | 関係を表す動詞を使用します。 | `array.contains` |
| 変換 | 動詞を先頭に置きます。 | `string.encode-url` |
| 数量 | 要素数と文字数には`length`、バイト数には`byte-length`を使用します。 | `string.byte-length` |
| 複数結果 | 複数形を使用します。 | `regex.capture-groups` |
| 単位 | 単位を省略せず複数形で記載します。 | `time.unix-milliseconds` |
| 導入済みの版の選択 | 使う版を切り替える操作には`select`を使用します。 | `jdk.select`、`ruby.select` |

PATHへの追加やグループへの加入など、対象を引数で指定できる操作には既存の公開関数を使います。

## 内部関数

Bashには関数の可視性を制限する仕組みがないため、内部関数は最上位の名前空間の先頭に`_`を付けます。
先頭の`_`により、公開関数の名前空間を入力してTab補完したときに内部関数は候補に含まれません。
公開関数へ従属する内部関数は、公開関数と同じ名前空間に置き、`_<公開関数名>-<役割>`と命名します。

| 用途 | 公開関数 | 内部関数 |
| --- | --- | --- |
| 名前付き引数の補完 | `user.create` | `_user.create-args` |
| 下位名前空間にある関数の補完 | `git.commit.edit-via-rebase` | `_git.commit.edit-via-rebase-args` |
| 一つの公開関数に従属する検査 | `file.replace-text` | `_file.replace-text-validate` |
| 名前空間内で共有する検査 | 対象外 | `_file.validate-regular-file` |

内部関数は公開APIの互換性保証に含めません。

## Docコメント

`src/`と`scripts/`の関数は、関数定義の直前に英語の[shdoc](https://github.com/reconquest/shdoc)形式のDocコメントを持ちます。
Docコメントは`# @description`で始まり、関数定義の行まで空行を挟まずに続けます。

```bash
# @description Convert ASCII lowercase letters to uppercase.
#
# Letters outside ASCII are left unchanged, whatever the locale.
#
# @arg $1 string Value to convert.
# @stdout The converted value.
# @exitcode 0 The value was written.
# @exitcode 64 The argument count is not one.
# @example
#   string.upper 'Hello World'
#   # HELLO WORLD
string.upper() {
  if [[ "$#" -ne 1 ]]; then
    _arg.invalid
    return 64
  fi
  _string.translate-ascii "$1" upper
}
```

公開関数は次のタグを持ちます。

| タグ | 内容 |
| --- | --- |
| `@description` | 処理の責務です。1行目は`functions.md`の一覧に表示する要約にします。 |
| `@arg $N TYPE TEXT`、`@option --name <VALUE> TEXT`、`@noargs` | 位置引数、名前付き引数、または引数を取らないことです。省略可能な引数は`Optional`と既定値を書きます。 |
| `@stdout`、`@stderr`、`@stdin`、`@set` | 出力、診断、入力、変更する変数のうち、関数が扱うものです。 |
| `@exitcode CODE TEXT` | 成功を含む、関数が返す終了状態です。外部コマンドの終了状態をそのまま返す場合は`@exitcode other`で示します。 |
| `@example` | 2文字下げた実行例です。必須です。 |

`@example`の中で`#`から始まる行は、直前のコードが標準出力へ書く内容です。
`test/examples.bats`は、環境に依存しない`string`、`array`、`regex`、`number`、`path`の例を実行し、記載した出力と一致することを検査します。

内部関数と`scripts/`の関数は`@description`だけを必須とし、内部関数には`@internal`を付けます。
各モジュールは先頭に`@file`、`@brief`、`@description`を持ちます。
Docコメントに`TODO`は残しません。
`scripts/lint`はこれらの規則を検査します。

`scripts/docs`は、Docコメントから`docs/reference/functions.md`と`docs/reference/modules/`を生成します。
`scripts/docs --check`は生成結果とcommit済みのファイルを比較し、`scripts/lint`から実行されます。
読み込んだ関数のDocコメントは、`bashstock.help.show 関数名`で端末に表示できます。

## 入出力

値を返す関数は、結果だけを標準出力へ書きます。
述語関数は、条件が成立すると終了状態0、成立しないと終了状態1を返し、出力を書きません。
利用者が対処できる診断は標準エラー出力へ書きます。

公開関数は引数の個数、形式、組み合わせが不正なとき、終了状態64を返す直前に内部関数`_arg.invalid`を呼び出します。
`_arg.invalid`は、呼び出した関数の名前、Docコメントの`@arg`、`@option`、`@example`、`bashstock.help.show`の案内を標準エラー出力へ書きます。
そのため、関数ごとに使い方の文面を持つ必要はありません。
引数以外の理由で64を返す場合や、すでに具体的な診断を書いている場合は、`_arg.invalid`を呼び出しません。

公開関数は`exit`を呼び出さず、呼び出し元が後続処理を選べるように終了状態を返します。

## 終了状態

| 終了状態 | 意味 |
| ---: | --- |
| `0` | 処理に成功したか、述語の条件が成立しました。 |
| `1` | 述語の条件が成立しないか、検索対象が見つかりません。 |
| `64` | 引数の個数、形式、組み合わせが不正です。 |
| `65` | 入力データの形式が不正です。 |
| `66` | 入力ファイルまたは必要な入力元を利用できません。 |
| `69` | 必要なコマンド、モジュール、実行環境を利用できません。 |
| `73` | 利用者などの対象を作成できません。 |
| `74` | 入出力または状態の復元に失敗しました。 |
| `75` | 一時的な外部処理または待機が完了しません。 |
| `77` | 必要な権限を取得できません。 |

## 正規表現

正規表現を受け取る関数は、評価方式と評価範囲を関数の契約として定義します。

| 関数 | 正規表現 | 評価範囲 |
| --- | --- | --- |
| `regex.is-match` | Bashの`[[ =~ ]]`が解釈するPOSIX拡張正規表現 | 入力文字列 |
| `regex.capture-group` | Bashの`[[ =~ ]]`が解釈するPOSIX拡張正規表現 | 入力文字列 |
| `regex.capture-groups` | Bashの`[[ =~ ]]`が解釈するPOSIX拡張正規表現 | 入力文字列 |
| `file.contains-match` | Pythonの`re`が解釈する正規表現 | ファイルの各行 |
| `file.replace-matches` | Pythonの`re`が解釈する正規表現 | 各行のすべての一致 |
| `file.replace-text` | Bashの`[[ =~ ]]`が解釈するPOSIX拡張正規表現 | 各行の最初の一致 |
| `file.replace-text-as-root` | Bashの`[[ =~ ]]`が解釈するPOSIX拡張正規表現 | 各行の最初の一致 |
| `file.replace-text-in-files` | Bashの`[[ =~ ]]`が解釈するPOSIX拡張正規表現 | 各ファイルの各行にある最初の一致 |
| `file.replace-text-in-files-as-root` | Bashの`[[ =~ ]]`が解釈するPOSIX拡張正規表現 | 各ファイルの各行にある最初の一致 |
| `file.replace-or-append-text` | Bashの`[[ =~ ]]`が解釈するPOSIX拡張正規表現 | 各行の最初の一致 |
| `file.replace-or-append-text-as-root` | Bashの`[[ =~ ]]`が解釈するPOSIX拡張正規表現 | 各行の最初の一致 |

ファイル置換関数は置換値をリテラル文字列として扱います。
ただし`file.replace-matches`は置換値をPythonの`re.sub`の置換テンプレートとして扱い、`\1`や`\g<name>`でグループを、`\n`で改行を挿入します。

## シェル状態

公開関数は、グローバル変数、現在のディレクトリ、`IFS`、ロケール、シェルオプション、呼び出し元の`BASH_REMATCH`を呼び出し前の状態に保ちます。
一時的な設定は関数のローカル変数またはサブシェルへ閉じ込めます。
`BASH_REMATCH`は関数内の`local`では保護できないため、正規表現の判定は`( [[ ... =~ ... ]] )`のサブシェルで行います。
`scripts/lint`がこの書き方を検査します。

Tab補完の登録は、対話型Bashでの初回読み込み時、または`arg.completion.register-all`を明示的に呼び出した場合に実行します。
ライブラリは呼び出し元の`set -e`、`set -u`、`pipefail`を変更せず、失敗を終了状態で返します。
`env.dotenv.import`など、シェルの状態を設定する関数は、その関数のリファレンスに記載された値を変更します。

### Zshから呼び出す場合

インストーラーが登録した関数は、別プロセスのBashで実行します。
関数による環境変数の追加・変更・削除と、カレントディレクトリの変更は、呼び出し元のZshに反映します。
エクスポートしていないシェル変数や、シェルオプションは反映しません。
`security.sudo.start-keep-alive`は、呼び出したZshが終了するまで認証を更新します。

## ファイル更新と権限

通常権限と管理者権限のどちらでも実行できる操作では、管理者権限を使う公開関数を`-as-root`で終わる名前にします。
管理者権限を使う関数は、`shell.command.run-as-root`から現在のBash実行ファイルを起動し、読み込み時に記録した`bashstock.sh`の絶対パス、`--internal-root`、操作名、引数を渡します。
同じ配布ファイルを別プロセスで実行するため、配布ファイル自体の実行権限は必要ありません。

実行側は、許可された操作名を固定の一覧で確認し、root権限を確認してから処理を実行します。
実行形式の誤りや一覧にない操作名は終了状態64、root権限の不足は終了状態77を返します。
ファイル操作、利用者作成、所有者の操作は、実行側でも引数を検査します。
内部の実行形式は公開APIの互換性保証に含めません。

制御端末を利用できる場合は、`sudo -v`による認証入力を利用できます。
Zshから別プロセスのBashを起動した場合も同じです。
制御端末を利用できない場合は`sudo -n`を使い、認証を確認できなければ案内を表示し、入力を待たずに終了状態77を返します。
利用者自身が管理する配布ファイルを管理者権限で実行するため、そのファイルを信頼して利用する構成です。

読み込んだ配布ファイルを移動した場合は、新しいBashプロセスで移動先から読み込みます。

ファイル更新関数は通常ファイルを同じディレクトリの一時ファイルで置き換え、所有者、グループ、モード、ACL、拡張属性を保持します。
複数ファイルを更新する関数は、すべての入力を検査してから更新を開始し、途中で失敗した場合は保存した内容を復元します。

## OS別処理

`platform`名前空間は、macOS、Ubuntu、Fedoraで同じ内部関数を定義します。
公開関数はOS固有コマンドを直接呼び出さず、`platform`の内部関数を通して実行します。

時間関数はPython 3標準の`time`と`datetime`を使用し、単調時計、起動後時計、Unix時刻、UTC日時、UTCオフセット付きローカル日時を同じ形式で返します。
