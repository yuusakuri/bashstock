# iOSアプリをビルドして配布する

macOSでXcodeを使い、iOSアプリをシミュレーターと実機で確認してから配布する手順です。
例の`MyApp`はXcodeのスキーム名、`com.example.MyApp`はアプリのバンドルIDに置き換えてください。

## シミュレーターでビルドとテストを行う

ワークスペースまたはプロジェクトがあるディレクトリで実行します。
ワークスペースが一つあればそれを使い、ワークスペースがなくプロジェクトが一つあればそのプロジェクトを使います。
使うファイルを明示する場合は、`IOS_PROJECT`に`.xcworkspace`または`.xcodeproj`を指定します。

```bash
ios.schemes              # スキームの一覧
ios.build MyApp          # シミュレーター向けにビルド
ios.test MyApp           # シミュレーターでテスト
ios.simulator.run MyApp  # ビルドし、シミュレーターで起動
```

ビルドの中間ファイルは、既定で実行したディレクトリの`build/DerivedData`に置きます。
`xcbeautify`が入っていれば、`xcodebuild`の出力を整形して表示します。
ビルドはシミュレーター全般に向けて行い、テストと起動では既定で利用可能な最新のiOSにある最初のiPhoneシミュレーターを使います。
別のシミュレーターを使う場合は、名前または識別子を`IOS_SIMULATOR`に設定します。
iOSの実行環境がなければ、`ios.simulator.install`で導入できます。

## 実機にインストールする

`ios.device.list`で、Xcodeが利用できる実機の名前と識別子を確認します。
`ios.device.install`と`ios.device.run`には名前か識別子を渡せます。
`IOS_DEVICE`を設定していれば、これらのコマンドで実機の指定を省略できます。

```bash
ios.device.list
ios.device.install MyApp 'iPhone'
ios.device.run MyApp 'iPhone'
```

## アプリのデータやログを確認する

シミュレーターでは、`IOS_SIMULATOR`が設定されていればその機器を使い、省略時は起動中のシミュレーターを使います。
実機のファイル操作では`IOS_DEVICE`に名前か識別子を設定します。

```bash
open "$(ios.simulator.container com.example.MyApp)"               # アプリのデータフォルダを開く
ios.simulator.pull com.example.MyApp Documents/app.sqlite        # ファイルを取り出す
ios.simulator.push com.example.MyApp seed.sqlite Documents/      # ファイルを送る
ios.simulator.screenshot                                        # スクリーンショットを保存
ios.simulator.open-url myapp://item/42                           # アプリ用のURLを開く
ios.simulator.logs MyApp                                         # アプリのログを表示
```

```bash
export IOS_DEVICE='iPhone'
ios.device.files com.example.MyApp
ios.device.pull com.example.MyApp Documents/app.sqlite
ios.device.push com.example.MyApp seed.sqlite Documents/app.sqlite
```

## App Store Connectへアップロードする

`ios.archive`はアーカイブを既定で`build/MyApp.xcarchive`に作成し、`ios.export`は指定した`ExportOptions.plist`に従って`build/export`へIPAを書き出します。
アップロードの前に、App Store ConnectのAPIキーの`ASC_KEY_ID`と`ASC_ISSUER_ID`を設定し、キーファイルを`~/.appstoreconnect/private_keys`に置きます。

```bash
ios.archive MyApp
ios.export build/MyApp.xcarchive ExportOptions.plist
ios.upload build/export/MyApp.ipa
```

引数や出力先の詳細は、[iOS関数のリファレンス](../reference/modules/ios.md)を参照してください。
