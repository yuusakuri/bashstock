# HHKBのIMEとウインドウのキーを設定する

左右Altの単押しで入力を切り替え、macOSでウインドウの配置を操作する手順です。
対象は、[yuusakuri/qmk_firmware](https://github.com/yuusakuri/qmk_firmware)のファームウェアを使うHHKBです。
キーボードはUS ANSI配列で、交換用コントローラーのHHKB Alternate Controllerを搭載した構成です。
QMKでのキーボード識別子は`hhkb/ansi`です。

[コミット6f094edf1e11513ab82850c2991c33abb9cb8bab](https://github.com/yuusakuri/qmk_firmware/commit/6f094edf1e11513ab82850c2991c33abb9cb8bab)にある`alt_convert_non_convert`キーマップを使います。
同じフォルダにあるほかのキーマップは、このHHKB向けには保守していません。

| キーマップ | Windows／Linux用レイヤーの左Altの単押し | Windows／Linux用レイヤーの右Altの単押し |
| --- | --- | --- |
| [`alt_convert_non_convert`](https://github.com/yuusakuri/qmk_firmware/tree/6f094edf1e11513ab82850c2991c33abb9cb8bab/keyboards/hhkb/ansi/keymaps/alt_convert_non_convert) | 無変換（`KC_INT5`）で英数入力 | 変換（`KC_INT4`）で日本語入力 |

## レイヤーを切り替える

このキーマップには、Windows／Linux用（`WIN`）とmacOS用（`MAC`）の2つのレイヤーがあります。
使うOSに合わせて、次のキーで切り替えてください。

| キー | 選ばれるレイヤー |
| --- | --- |
| `Fn + W` | Windows／Linux用（`WIN`） |
| `Fn + E` | macOS用（`MAC`） |

選んだレイヤーはキーボードに保存されるため、USBを抜き差ししても変わりません。
最初はWindows／Linux用です。

`Fn`は右Shiftの右にも、スペースの左にもあります。

## Windows／Linuxで使う

Ubuntu／FedoraのIBus Mozcでは、左Altの単押しを英数入力、右Altの単押しを日本語入力に設定できます。
単押しと長押しの判定はキーボードが行い、長押しでは通常のAltキーとしてショートカットを使えます。

変換と無変換でIMEを切り替える方法は2つあります。
GNOMEでは`linux.gnome.input-source.set-henkan-mozc-muhenkan-us`を使います。
GNOME以外のデスクトップでは`keyboard.mozc.config.ime.set-henkan-on-muhenkan-off`を使います。

| 関数 | 変換 | 無変換 | 使える環境 |
| --- | --- | --- | --- |
| `linux.gnome.input-source.set-henkan-mozc-muhenkan-us` | 入力ソースをMozcにする | 入力ソースをUSにする | GNOME |
| `keyboard.mozc.config.ime.set-henkan-on-muhenkan-off` | Mozcをオンにする | Mozcをオフにする | Mozcを使うすべてのデスクトップ |

GNOMEのショートカットはMozcより先にキーを受け取ります。
`linux.gnome.input-source.set-henkan-mozc-muhenkan-us`を設定すると、`keyboard.mozc.config.ime.set-henkan-on-muhenkan-off`の設定は働きません。

`keyboard.mozc.config.ime.set-henkan-on-muhenkan-off`は、Mozcのキー設定をMS-IMEの設定をもとにしたカスタムのキー設定にします。
入力中や変換中でも、変換でオン、無変換でオフになります。
以前に選んでいたキー設定は置き換わります。

GNOMEでは、IBus Mozcを導入済みのセッションでBashStockを読み込み、次の順番で実行してください。

```bash
linux.gnome.input-source.set-layout us
linux.keyboard.set-system-xkb-layout us
keyboard.mozc.ibus.set-hiragana-as-default
linux.gnome.input-source.set-henkan-mozc-muhenkan-us
```

GNOME以外のデスクトップでは、US配列をデスクトップの設定で選び、次のコマンドを実行してください。

```bash
linux.keyboard.set-system-xkb-layout us
keyboard.mozc.ibus.set-hiragana-as-default
keyboard.mozc.config.ime.set-henkan-on-muhenkan-off
```

ログイン画面とコンソールのキーボード配列（`linux.keyboard.set-system-xkb-layout`）の設定には、管理者権限を使います。
そのほかの設定は、普段デスクトップを使用する利用者の権限で実行してください。

このレイヤーが送る変換と無変換は、Linuxが最初から変換・無変換として扱います。
そのため、キーの対応付けは要りません。

Ubuntuでは、`ubuntu.setup-desktop`でも同じ設定を行えます。
`ubuntu.setup-desktop`は、変換と無変換の切り替えに`linux.gnome.input-source.set-henkan-mozc-muhenkan-us`を使います。

## macOSで使う

macOS用のレイヤー（`Fn + E`）では、次の配置になります。
Aの左をCommandにしているため、CommandのショートカットをWindowsのControlと同じ指で押せます。

| キー | 単押し | 長押し |
| --- | --- | --- |
| Aの左 | Command | Command |
| スペースの左 | Fn | Fn |
| スペースの右 | 右Control | 右Control |
| 左Alt | 英数（`KC_LNG2`） | Option |
| 右Alt | かな（`KC_LNG1`） | Option |

macOSは左右Altの単押しで送られる英数・かなキーを受け取り、入力ソースを切り替えます。

Karabiner-ElementsでCommandやControlの配置を変えている場合は、HHKBを対象外にしてください。
対象外にしないと、HHKBが送ったCommandが別のキーに置き換わります。
HHKBは、ベンダーID 18504（16進数で`4848`）、製品ID 1のUSBキーボードとして認識されます。

### ウインドウを配置する

macOS用のレイヤーに切り替え、BashStockで次のコマンドを実行します。
設定前から開いていたアプリは開き直してください。

```bash
mac.setup-hhkb
```

| キー | 動作 |
| --- | --- |
| `右Control + Fn + ;` | ウインドウを左半分に配置 |
| `右Control + Fn + '` | ウインドウを右半分に配置 |
| `右Control + Fn + [` | ウインドウを画面全体に広げる |
| `右Control + Fn + /` | ウインドウを元のサイズに戻す |
| `Fn + -`（F11） | 全画面表示の切り替え |

表の最初の4つのキー操作にCommandを加えると、操作スペースの左右移動、Mission Control、手前のアプリのウインドウ表示に切り替わります。
`mac.setup-hhkb`が登録するウインドウと全画面表示のショートカットは、Macの内蔵キーボードにも適用されます。
