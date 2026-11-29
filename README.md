# 写真散歩

写真を1枚選び、「夕方の静けさを出したい」のように撮影意図を添えると、iPhoneの端末内モデルが、写真から伝わることと次の一枚で試せる撮り方を返すSwiftUIアプリです。「2枚を比べる」に切り替えると、意図に合う一枚を理由付きで選びます。

## アーキテクチャ

画面は [Screens/Comparison](App/Screens/Comparison)、画像読み込みと端末内AIは [Infrastructure](App/Infrastructure)、共通の比較契約と結果型は [Core](App/Core) に置いています。

SwiftUIの画面は操作を `ComparisonIntent` として送り、`ComparisonStore` が更新した `ComparisonState` を表示します。製品版とシミュレータ版はこの画面とStoreを共有し、起動時に比較サービスを差し替えます。[各ディレクトリの責務と状態遷移](Docs/Architecture.md)

## 実行

iOS 27 SDKを含むXcodeで `PhotoWalkChoice.xcodeproj` を開きます。署名用のTeamを選び、iOS 27以降でApple Intelligenceが有効なiPhoneを実行先に指定してRunします。

## 検証

**シミュレータで操作する**　Xcodeで `PhotoWalkSimulator` スキームとiOS 26.5以降のiPhoneシミュレータを選び、Runします。写真の選択、表示、入力と状態管理は製品版と同じコードです。このターゲットではテスト用のアドバイスと、明るさによる比較結果を表示します。実機向けの `PhotoWalkChoice` はiOS 27の端末内モデルを使います。

同じスキームでProduct → Testを実行すると、UIテストがシステムの写真ピッカーを開き、2枚を選んで比較・入れ替えを操作します。入れ替えテストには、ピッカーの先頭に平均の明るさが異なる2枚を用意します。初期状態のシミュレータでは標準の写真を使えます。テスト結果のAttachmentsから判定画面を確認できます。[iPhone 17での実行画面](Docs/SimulatorComparison.jpg) · [ComparisonUITests](UITests/ComparisonUITests.swift)

Xcodeで `PhotoWalkChoice` スキームを選び、Product → Test で回帰テストを実行します。テストでは大きさの異なる画像とテスト用の比較サービスを使い、入れ替え後のラベル・撮影意図・結果の扱いと、読み込み失敗後の再試行を確認します。[ComparisonTests](Tests/ComparisonTests.swift)

端末内モデルが実際に同じ写真を選ぶかは、対応iPhone上で2回の出力を見比べます。[写真の取り扱い・AIの判断方針・実機確認](Docs/Policies.md)

開発時の変更先とテストの選び方は [AGENTS.md](AGENTS.md) にまとめています。

## App Store 配信

`Scripts/app-store check` でXcodeとSDKを確認します。製品ビルドの作成、検証、送信から審査提出までの手順は [App Storeで配信する](Docs/AppStore.md) にまとめています。
