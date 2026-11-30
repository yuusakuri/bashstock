# HHKBのAlt単押しでIMEを切り替える

対象は、[yuusakuri/qmk_firmware](https://github.com/yuusakuri/qmk_firmware)のファームウェアを使うHHKBです。
キーボードはUS ANSI配列で、交換用コントローラーのHHKB Alternate Controllerを搭載した構成です。
QMKでのキーボード識別子は`hhkb/ansi`です。

[コミットdff041c2f65a5d734a84d313821c8d13424d67d1](https://github.com/yuusakuri/qmk_firmware/commit/dff041c2f65a5d734a84d313821c8d13424d67d1)にある次のキーマップに対応します。

| キーマップ | Windows／Linux用レイヤーの左Altの単押し | Windows／Linux用レイヤーの右Altの単押し |
| --- | --- | --- |
| [`alt_convert_non_convert`](https://github.com/yuusakuri/qmk_firmware/tree/dff041c2f65a5d734a84d313821c8d13424d67d1/keyboards/hhkb/ansi/keymaps/alt_convert_non_convert) | 無変換（`KC_INT5`）で英数入力 | 変換（`KC_INT4`）で日本語入力 |
| [`alt_lang`](https://github.com/yuusakuri/qmk_firmware/tree/dff041c2f65a5d734a84d313821c8d13424d67d1/keyboards/hhkb/ansi/keymaps/alt_lang) | LANG2（`KC_LNG2`）で英数入力 | LANG1（`KC_LNG1`）で日本語入力 |

## レイヤーを切り替える

どちらのキーマップにも、Windows／Linux用（`WIN`）とmacOS用（`MAC`）の2つのレイヤーがあります。
使うOSに合わせて、次のキーで切り替えてください。

| キー | 選ばれるレイヤー |
| --- | --- |
| `Fn + W` | Windows／Linux用（`WIN`） |
| `Fn + E` | macOS用（`MAC`） |

選んだレイヤーはキーボードに保存されるため、USBを抜き差ししても変わりません。
最初はWindows／Linux用です。

macOS用のレイヤーでは、スペースの左のキーがControlになります。
そのため、`Fn`には右Shiftの右にあるキーを使ってください。

## Windows／Linuxで使う

Ubuntu／FedoraのGNOMEとIBus Mozcでは、どちらのキーマップも左Altの単押しを英数入力、右Altの単押しを日本語入力に設定できます。
単押しと長押しの判定はキーボードが行い、長押しでは通常のAltキーとしてショートカットを使えます。

IBus Mozcを導入済みのGNOMEセッションでBashStockを読み込み、次の順番で実行してください。

```bash
gnome.keyboard-layout.set-us
mozc.ibus.set-hiragana-as-default
keyboard.setup-ime-keys
gnome.input-source.setup-ime-keys
```

キーの対応付けには管理者権限を使います。
GNOMEとMozcの設定は、普段デスクトップを使用する利用者の権限で実行してください。
設定後はUSBキーボードを接続し直してください。

`keyboard.setup-ime-keys`はすべてのUSBキーボードを対象にします。
特定のキーボードだけを対象にする場合は、ベンダーIDと製品IDをそれぞれ4桁の16進数で指定します。

```bash
keyboard.setup-ime-keys 4653 0001
```

Ubuntuでは、`ubuntu.setup-desktop`でも一連の設定を行えます。

## macOSで使う

macOS用のレイヤー（`Fn + E`）では、次の配置になります。
Aの左をCommand、スペースの左をControlにしているため、CommandのショートカットをWindowsのControlと同じ指で押せます。

| キー | 単押し | 長押し |
| --- | --- | --- |
| Aの左 | Command | Command |
| スペースの左 | Control | Control |
| スペースの右 | Command | Command |
| 左Alt | 英数（`KC_LNG2`） | Option |
| 右Alt | かな（`KC_LNG1`） | Option |

どちらのキーマップでも、macOS用のレイヤーの左右Altは英数キーとかなキーとして動きます。
macOSは英数キーとかなキーで入力ソースを切り替えるため、追加の設定は不要です。

Karabiner-ElementsでCommandやControlの配置を変えている場合は、HHKBを対象外にしてください。
対象外にしないと、HHKBが送ったCommandが別のキーに置き換わります。
HHKBは、ベンダーID 18504（16進数で`4848`）、製品ID 1のUSBキーボードとして認識されます。
