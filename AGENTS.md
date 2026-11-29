# このリポジトリで開発する際の指針

「写真散歩の二択」は、写真2枚の違いを撮影者の意図に照らして説明する、1画面のiPhoneアプリ。新しいセッションでは [アーキテクチャと状態遷移](Docs/Architecture.md)と [判定・データのポリシー](Docs/Policies.md) を先に確認する。

## 変更先の選び方

- `App/Screens/Comparison/` では表示とフォーカスをViewに置く。操作は `ComparisonIntent` として送り、画面の状態を変えるコードは `ComparisonStore` に集約する。表示条件は `ComparisonState` から導出する。
- `App/Core/` に比較の契約と結果型、`App/Infrastructure/` に画像読み込みとAI呼び出しを置く。起動点で依存を組み立てる。ViewやStoreから基盤の具象型を生成しない。
- 製品版は `PhotoComparing` 経由で `OnDevicePhotoComparator` を使う。撮影意図とラベル付き画像2枚を1セッション・1リクエストで渡す。見える根拠を先に生成するため、基盤内の `GeneratedComparison` の宣言順は `reason` → `selected`。プロンプトと `@Guide` は一緒に見直す。
- `App/` の共有コードを追加したら、Xcodeで製品版・操作確認版の両方にターゲット所属を設定する。iOS 27の画像入力APIと実機用の起動点は製品版だけに、明るさで選ぶテストサービスは `SimulatorChecks/` だけに置く。
- 写真・撮影意図・判定理由はメモリ内で扱う。画像は向きを補正し、全構図を保った同じ画素を表示と推論に使う。外部パッケージ・サーバーは使わない。

## 変更後の確認

リポジトリ直下で `xcodebuild -version` と `xcodebuild -showsdks` を確認する。実行先は `xcrun simctl list devices available` で選ぶ。XcodeBuildMCPを使う場合もプロジェクト、スキーム、シミュレータをそのセッションで確認する。

| 変更 | 確認すること |
| --- | --- |
| 画面・キーボード・写真選択 | `PhotoWalkSimulator` のUIテスト。ピッカーの先頭2枚には明るさが異なる画像を使う。入力中に「比べる」が押せること、キャンセル後の入力、A/B交換後の結果消去を確認する |
| Store・状態遷移・読み込み | iOS 27 SDKで `PhotoWalkChoice` の単体テスト。比較中の二重実行、差し替え失敗からの再試行、入れ替え時の撮影意図と画素の対応を確認する |
| 指示文・画像添付・出力型 | iOS 27 SDKで製品版をビルドし、対応iPhoneで [実機確認](Docs/Policies.md#実機確認) を行う。同じ写真を入れ替えた前後の選択と理由を見比べる |

シミュレータ用の再現コマンド（`<UDID>` は使用する端末のID）。

```sh
xcodebuild -project PhotoWalkChoice.xcodeproj -scheme PhotoWalkSimulator \
  -destination 'platform=iOS Simulator,id=<UDID>' -parallel-testing-enabled NO test
```

検証結果は、製品版のビルド、シミュレータのUI、実機でのモデル推論を区別して記録する。初回公開時点ではiOS 26.5でUIテストを実行済み。iOS 27 SDKでの製品版フルビルドと実機での選択の一貫性は未確認。

配信処理は [Scripts/app-store](Scripts/app-store)、署名・検証・公開手順は [Docs/AppStore.md](Docs/AppStore.md) を更新する。配信ツールの分岐は `bash Tests/app-store.sh` でAppleへの送信なしに検証できる。
