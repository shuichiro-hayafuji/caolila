# 写真散歩の二択

写真を2枚選び、「夕方の静けさを出したい」のように撮影意図を添えると、iPhoneの端末内モデルが1枚を選び、画面に見える違いから理由を返すSwiftUIアプリです。

## アーキテクチャ

製品版は1画面のiPhoneアプリです。操作確認用ターゲットは同じ画面と画面モデルを共有し、比較サービスを差し替えます。SwiftUIとObservationで画面を更新し、入力と実行状態を画面モデルが管理します。Foundation Modelsの呼び出しは比較サービスにまとめています。

| 責務 | 実装 | 変更する場面 |
| --- | --- | --- |
| 起動と依存の組み立て | [PhotoWalkChoiceApp](App/PhotoWalkChoiceApp.swift) | 端末内の比較サービスを画面モデルに渡す。モデルの寿命はSwiftUIの `@State` が管理する |
| 画面と操作 | [ComparisonView](App/ComparisonView.swift)、[PhotoCard](App/PhotoCard.swift) | 写真枠・入力欄・選択マークの配置、フォーカス、アクセシビリティを変える |
| 比較の状態 | [ComparisonModel](App/ComparisonModel.swift) | 比較ボタンの有効条件、二重実行の防止、入力変更後の結果消去、エラー表示を変える |
| 写真1枠の状態 | [PhotoSlot](App/PhotoSlot.swift) | 写真の読み込み、向きの補正、差し替え、再試行を変える |
| 端末内での判定 | [PhotoComparing](App/PhotoComparing.swift)、[OnDevicePhotoComparator](App/OnDevicePhotoComparator.swift)、[ComparisonResult](App/ComparisonResult.swift) | モデルの利用可否、指示文、添付ラベル、生成結果の型を変える |

写真を選ぶと、画面モデルが対応するA・Bの枠に読み込みを依頼します。各枠は表示と推論に同じ画像を使います。「比べる」を押すと、画面モデルはその時点の2枚と撮影意図を `PhotoComparing` に渡します。サービスが返した選択と理由を画面モデルに反映すると、SwiftUIが表示を更新します。

比較の状態は待機・比較中・成功・失敗のいずれかです。写真や意図を変更すると待機に戻ります。「AとBを入れ替える」では読み込み済みの2枠を交換し、前の結果を消して撮影意図を引き継ぎます。各写真の読み込み状態は独立しているため、片方の失敗だけを再試行できます。

## 実行

iOS 27 SDKを含むXcodeで `PhotoWalkChoice.xcodeproj` を開きます。署名用のTeamを選び、iOS 27以降でApple Intelligenceが有効なiPhoneを実行先に指定してRunします。

## 検証

**シミュレータで操作する**　Xcodeで `PhotoWalkSimulator` スキームとiOS 26.5以降のiPhoneシミュレータを選び、Runします。写真の選択、表示、入力と状態管理は製品版と同じコードです。このターゲットは明るさを比べるテスト用サービスを使い、画面にその旨を表示します。実機向けの `PhotoWalkChoice` はiOS 27の端末内モデルを使います。

同じスキームでProduct → Testを実行すると、UIテストがシステムの写真ピッカーを開き、2枚を選んで比較・入れ替えを操作します。入れ替えテストには、ピッカーの先頭に平均の明るさが異なる2枚を用意します。初期状態のシミュレータでは標準の写真を使えます。テスト結果のAttachmentsから判定画面を確認できます。[iPhone 17での実行画面](Docs/SimulatorComparison.jpg) · [ComparisonUITests](UITests/ComparisonUITests.swift)

Xcodeで `PhotoWalkChoice` スキームを選び、Product → Test で回帰テストを実行します。テストでは大きさの異なる画像とテスト用の比較サービスを使い、入れ替え後のラベル・撮影意図・結果の扱いと、読み込み失敗後の再試行を確認します。[ComparisonTests](Tests/ComparisonTests.swift)

端末内モデルが実際に同じ写真を選ぶかは、対応iPhone上で2回の出力を見比べます。[写真の取り扱い・AIの判断方針・実機確認](Docs/Policies.md)

開発時の変更先とテストの選び方は [AGENTS.md](AGENTS.md) にまとめています。
