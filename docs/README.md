# BashStockのドキュメント

BashStockの使い方、公開関数の仕様、開発と保守に必要な文書を目的別に案内します。

## 利用ガイド

- [インストールと使い方](how-to/install-and-use.md)では、版の指定、スクリプトへの組み込み、関数ヘルプを説明します。
- [端末の設定](how-to/configure-computer.md)では、OSの初期設定、ディスプレイとサウンド、自動画面ロック、アカウント作成を説明します。
- [iOSアプリのビルドと配布](how-to/build-ios-apps.md)では、シミュレーターと実機での動作確認、アプリのデータ操作、配布を説明します。
- [HHKBのIMEとウインドウのキー設定](how-to/qmk-ime-keys.md)では、左右Altの単押しによる入力切り替え、OS別レイヤー、macOSでのウインドウ操作を説明します。

## リファレンスと仕様

- [関数リファレンス](reference/functions.md)には、公開関数の一覧、引数、出力、終了状態、実行例があります。
- [ライブラリ仕様](specifications/library.md)では、対応環境、読み込み、命名、入出力、終了状態を定義します。
- [名前付き引数とTab補完の仕様](specifications/named-arguments.md)では、引数の形式と補完関数の書き方を定義します。

## 開発と保守

- [コントリビューションガイド](../CONTRIBUTING.md)では、開発環境の準備、検証コマンド、実装と文書の規則を説明します。
- [アーキテクチャ](explanation/architecture.md)では、ソースと配布物の関係、シェルからの読み込み、権限を伴う操作の実行方法を説明します。
- [テスト構成](testing/strategy.md)では、テストの種類、実行環境、実行方法を説明します。
- [統合テストの条件と期待結果](testing/integration.md)では、機能ごとの確認項目と期待結果を説明します。
- [リリース手順](how-to/release.md)では、リリース用のPRを作り、配布物を公開する手順を説明します。
- [セキュリティ](../SECURITY.md)では、脆弱性の報告方法を説明します。

## 関数の選定

関数の採用可否と、その判断の根拠を参考にしたプロジェクトごとに確認できます。

- [bash-commons](explanation/function-selection/bash-commons.md)
- [Lobash](explanation/function-selection/lobash.md)
- [Pure Bash Bible](explanation/function-selection/pure-bash-bible.md)
- [util-scripts](explanation/function-selection/util-scripts.md)
- [PSWinUtil](explanation/function-selection/pswinutil.md)
