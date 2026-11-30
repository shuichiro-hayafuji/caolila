# 写真散歩のアーキテクチャ

写真の選択、撮影意図の編集、アドバイスと比較は、SwiftUIとObservationによるMVI形式の単方向フローで扱う。Viewは現在の状態を描画し、ユーザー操作をIntentとしてStoreに渡す。Storeが次の状態を公開するとSwiftUIが画面を更新する。

## ディレクトリと依存関係

| 場所 | 責務 |
| --- | --- |
| [App/Screens/Comparison](../App/Screens/Comparison) | `ComparisonView` と `PhotoCard` が表示と操作を担当する。`ComparisonIntent` は画面の操作、`ComparisonState` は画面全体の状態を表す。`ComparisonStore` が操作と非同期処理の結果を状態に反映する |
| [App/Core](../App/Core) | 画面と基盤で共有する契約。`PhotoComparing` がモデルの利用可否、アドバイス、比較を公開する。`PhotoFeedback` は観察と提案、`ComparisonResult` は選んだ枠と日本語の理由を返す |
| [App/Infrastructure](../App/Infrastructure) | `PhotoLoader` はPhotosPickerの選択から向きを補正した画像を作る。`OnDevicePhotoComparator` は画像添付、プロンプト、構造化出力とエラーの変換を担当する |
| [App/PhotoWalkChoiceApp.swift](../App/PhotoWalkChoiceApp.swift) | 製品版の起動点。`@State` でStoreを保持し、画像の読み込み関数と端末内の比較サービスを注入する |
| [SimulatorChecks](../SimulatorChecks) | 操作確認版の起動点。画面・Store・画像読み込みを共有し、比較サービスに明るさを使うテスト実装を渡す |

画面と基盤はどちらもCoreに依存する。両者を接続するのは起動点で、画面は基盤の具象型を参照しない。Foundation Modelsの生成用型は基盤内に閉じ、生成後にCoreの結果型へ変換する。

## 操作と状態遷移

画面は起動点からStoreを受け取り、値型の `ComparisonState` を参照する。`TextField` と `PhotosPicker` のBindingも、読み取りはState、書き込みはIntentの送信にそろえる。テキスト入力のBindingは、連続入力の途中でもStoreから最新の文字列を読む。キーボードのフォーカスはView内の `@FocusState` が管理する。利用者が入力する撮影意図の文字列は `shootingIntent` に保持する。

| Intent | Storeの処理と表示への反映 |
| --- | --- |
| `changeMode` | アドバイスと比較を切り替え、以前の結果を消す。写真と撮影意図を引き継ぎ、1枚モードではAの写真を使う |
| `selectPhoto` | 前の結果を消し、指定枠を読み込み中にする。同じ枠の古いタスクはキャンセルし、後から返っても採用しない。成功したらプレビューを更新する |
| `selectRetake` | 講評から撮り直した写真を選ぶと、元の写真をA、撮り直した写真をBにして比較モードに進む。撮影意図を引き継ぎ、読み込み後に比較を始める。選択をキャンセルすると講評画面に戻る。読み込み中に撮影意図・写真・モードを変えると、比較は手動で開始する |
| `retryPhoto` | 読み込みに失敗した枠の選択項目を再利用する。前のプレビューは新しい画像が読めるまで保持する |
| `editShootingIntent` | 文字列が変われば結果と生成エラーを消去する。空白だけの入力では実行できない |
| `swapPhotos` | 読み込み済みのA・Bを枠ごと交換する。撮影意図を引き継ぎ、以前の判定を消す |
| `analyze` | モードに必要な枚数、空白を除いた意図、モデルの準備状態を確認し、実行中に移ってからサービスを1回呼ぶ。失敗時は入力を保持して再試行できる |

分析の状態は待機、実行中、比較成功、アドバイス成功、失敗の5つ。これと独立して、各写真枠が空・読み込み中・準備完了・読み込み失敗の状態を持つ。StoreはMainActor上で更新を直列化する。実行中はユーザー操作を受け流し、異なる入力に古い結果を表示することを防ぐ。モデルの利用可否はStateを読み出す時点でサービスに問い合わせる。

## 変更と検証

新しい画面操作はIntentとして追加し、Storeの遷移を [単体テスト](../Tests/ComparisonTests.swift) から同じ `send` 経由で確かめる。ボタンやピッカーの実際の挙動は [UIテスト](../UITests/ComparisonUITests.swift)、モデルが選ぶ写真の一貫性は [実機確認](Policies.md#実機確認) で確かめる。
