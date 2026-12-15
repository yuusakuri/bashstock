# 名前付き引数とTab補完の仕様

この文書は、BashStockの公開関数が使う名前付き引数の表記と、Tab補完の契約を定義します。

## 対象

複数の設定値を受け取る公開関数を対象にします。
1つか2つの必須値だけを受け取る関数は、名前付き引数にせず位置引数を使えます。

## 表記

値を取る引数は`--name VALUE`の形式にします。
真偽値を表す引数は値を取らず、指定すると真になります。
次は、架空の関数`example.run`を使った記述例です。

```bash
example.run --name sample --shell /bin/zsh
example.run --name sample --force
```

引数名は`--`に続く小文字のkebab-case形式（例：`--output-directory`）にします。
GNUの長いオプションと同じ表記を使い、`--name=VALUE`の結合形と短いオプションは受け付けません。

## 関数内の解析

関数内ではBashの`while`と`case`で引数を解析します。
値を取る引数では、`case`の中で`arg.require-next "$#" "$1"`を呼び出してから値をローカル変数へ代入します。
すべての引数を読み終えた後、`arg.require`などで必須引数を検査します。
次の例では、引数を読み取った後に、指定された値を表示します。

```bash
example.run() {
  local name=''
  local shell='/bin/bash'
  local force='false'

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --name)
        arg.require-next "$#" "$1" || return "$?"
        name="$2"
        shift 2
        ;;
      --shell)
        arg.require-next "$#" "$1" || return "$?"
        shell="$2"
        shift 2
        ;;
      --force)
        force='true'
        shift
        ;;
      *)
        arg.unknown "$1" || return "$?"
        ;;
    esac
  done

  arg.require --name "${name}" || return "$?"

  printf 'name=%s\nshell=%s\nforce=%s\n' "${name}" "${shell}" "${force}"
}
```

引数名からローカル変数への対応は、この`case`で明示します。
引数仕様を表す独自の記法は使いません。

### 検査関数

`src/arg.sh`が提供する検査関数は次の表で説明します。
すべて失敗時に終了状態64を返し、標準エラー出力へ診断を書きます。

| 関数 | 検査内容 |
| --- | --- |
| `arg.require-next ARGC OPTION` | `OPTION`の次に値が続くことを、残り引数数`ARGC`から検査します。 |
| `arg.require NAME VALUE` | `VALUE`が空でないことを検査します。 |
| `arg.integer NAME VALUE` | `VALUE`が10進整数であることを検査します。 |
| `arg.one-of NAME VALUE CANDIDATE...` | `VALUE`が`CANDIDATE`のいずれかと一致することを検査します。 |
| `arg.unknown OPTION` | `case`の`*)`分岐で、認識できない引数を報告します。 |

関数内では値をローカル変数へ直接代入し、利用者の入力を`eval`や動的なコマンド文字列に渡しません。

## Tab補完

名前付き引数を公開する関数は、同じ名前空間に`_<公開関数名>-args`形式のTab補完用内部関数を一つ定義します。
公開関数が`example.run`の場合は`_example.run-args`、`service.restart`の場合は`_service.restart-args`とします。
下位名前空間を持つ関数（`git.stash.patch`など）は`_git.stash.patch-args`とします。

補完用内部関数は、引数なしで呼び出されると利用可能な引数名を1行ずつ標準出力へ書きます。
直前の引数名を1つ受け取って呼び出されると、その引数の値候補を1行ずつ標準出力へ書きます。
候補がない場合は何も書きません。

```bash
_example.run-args() {
  case "${1-}" in
    --shell)
      printf '%s\n' /bin/bash /bin/zsh
      ;;
    '')
      printf '%s\n' --name --shell --force
      ;;
  esac
}
```

`src/arg.sh`の`arg.completion.dispatch`は、補完対象の公開関数名から補完用内部関数名を組み立てて呼び出します。
`arg.completion.register-all`は、呼び出された時点で定義されているすべての`_*.*-args`関数を検出し、対応する公開関数へ`complete -F arg.completion.dispatch`を登録します。

読み込み時の自動登録と手動登録は、[読み込みの仕様](library.md#読み込み)を参照してください。

公開関数と対応する補完用内部関数は、同じ機能ファイルに定義します。

補完実装はBash 3.2で利用できる機能だけを使います。

## 検証項目

名前付き引数とTab補完を持つ公開関数を追加または変更するときは、次を確認します。

- `_<公開関数名>-args`が返す引数を対応する公開関数が受理すること。
- 公開すると定めた名前付き引数がすべて補完候補に含まれること。
- 値補完が対象引数の直後だけで動作すること。
- 補完定義を持つ公開関数へ`arg.completion.dispatch`が登録されること。

`scripts/lint`は`scripts/check-completion`を実行し、名前付き引数を解析する公開関数に補完用内部関数があること、補完用内部関数がその引数をすべて列挙することを検査します。
名前付き引数は、関数と、関数が`"$@"`を渡す内部の解析関数の`case`分岐と`"$1" == '--name'`の比較から読み取ります。
[test/arguments.bats](../../test/arguments.bats)は、補完用内部関数が列挙する引数を対応する公開関数が受理することと、この契約を検証する例を含みます。
