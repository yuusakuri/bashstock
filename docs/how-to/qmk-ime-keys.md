# HHKB の Alt 単押しで IME を切り替える

対象は、[yuusakuri/qmk_firmware](https://github.com/yuusakuri/qmk_firmware) のファームウェアを使う HHKB です。キーボードは US ANSI 配列で、交換用コントローラーの HHKB Alternate Controller を搭載した構成です。QMK でのキーボード識別子は `hhkb/ansi` です。

[コミット dff041c2f65a5d734a84d313821c8d13424d67d1](https://github.com/yuusakuri/qmk_firmware/commit/dff041c2f65a5d734a84d313821c8d13424d67d1) にある次のキーマップに対応します。

| キーマップ | Windows／Linux 用レイヤーの左 Alt の単押し | Windows／Linux 用レイヤーの右 Alt の単押し |
| --- | --- | --- |
| [`alt_convert_non_convert`](https://github.com/yuusakuri/qmk_firmware/tree/dff041c2f65a5d734a84d313821c8d13424d67d1/keyboards/hhkb/ansi/keymaps/alt_convert_non_convert) | 無変換（`KC_INT5`）で英数入力 | 変換（`KC_INT4`）で日本語入力 |
| [`alt_lang`](https://github.com/yuusakuri/qmk_firmware/tree/dff041c2f65a5d734a84d313821c8d13424d67d1/keyboards/hhkb/ansi/keymaps/alt_lang) | LANG2（`KC_LNG2`）で英数入力 | LANG1（`KC_LNG1`）で日本語入力 |

## レイヤーを切り替える

どちらのキーマップにも、Windows／Linux 用（`WIN`）と macOS 用（`MAC`）の 2 つのレイヤーがあります。使う OS に合わせて、次のキーで切り替えてください。

| キー | 選ばれるレイヤー |
| --- | --- |
| `Fn + W` | Windows／Linux 用（`WIN`） |
| `Fn + E` | macOS 用（`MAC`） |

選んだレイヤーはキーボードに保存されるため、USB を抜き差ししても変わりません。最初は Windows／Linux 用です。

macOS 用のレイヤーでは、スペースの左のキーが Control になります。そのため、`Fn` には右 Shift の右にあるキーを使ってください。

## Windows／Linux で使う

Ubuntu／Fedora の GNOME と IBus Mozc では、どちらのキーマップも左 Alt の単押しを英数入力、右 Alt の単押しを日本語入力に設定できます。単押しと長押しの判定はキーボードが行い、長押しでは通常の Alt キーとしてショートカットを使えます。

IBus Mozc を導入済みの GNOME セッションで BashStock を読み込み、次の順番で実行してください。

```bash
gnome::keyboard-layout::set-us
mozc::ibus::set-hiragana-as-default
keyboard::setup-ime-keys
gnome::input-source::setup-ime-keys
```

キーの対応付けには管理者権限を使います。GNOME と Mozc の設定は、普段デスクトップを使用する利用者の権限で実行してください。設定後は USB キーボードを接続し直してください。

`keyboard::setup-ime-keys` はすべての USB キーボードを対象にします。特定のキーボードだけを対象にする場合は、ベンダー ID と製品 ID をそれぞれ 4 桁の 16 進数で指定します。

```bash
keyboard::setup-ime-keys 4653 0001
```

Ubuntu では、`ubuntu::setup-desktop` でも一連の設定を行えます。

## macOS で使う

macOS 用のレイヤー（`Fn + E`）では、次の配置になります。A の左を Command、スペースの左を Control にしているため、Command のショートカットを Windows の Control と同じ指で押せます。

| キー | 単押し | 長押し |
| --- | --- | --- |
| A の左 | Command | Command |
| スペースの左 | Control | Control |
| スペースの右 | Command | Command |
| 左 Alt | 英数（`KC_LNG2`） | Option |
| 右 Alt | かな（`KC_LNG1`） | Option |

どちらのキーマップでも、macOS 用のレイヤーの左右 Alt は英数キーとかなキーとして動きます。macOS は英数キーとかなキーで入力ソースを切り替えるため、追加の設定は不要です。

Karabiner-Elements で Command や Control の配置を変えている場合は、HHKB を対象外にしてください。対象外にしないと、HHKB が送った Command が別のキーに置き換わります。HHKB は、ベンダー ID 18504（16 進数で `4848`）、製品 ID 1 の USB キーボードとして認識されます。
