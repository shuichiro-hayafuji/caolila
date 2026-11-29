# App Store で配信する

[配信ツール](../Scripts/app-store) は、製品スキーム `PhotoWalkChoice` をRelease構成でアーカイブし、指定したビルドの検証とApp Store Connectへのアップロードを行います。認証にはXcodeでサインインしたApple Accountと自動署名を使います。

## 初回の準備

1. MacにiOS 27以降のSDKを含むXcodeを用意し、XcodeのSettings → AccountsでApple Developer Programのチームにサインインします。複数のXcodeがある場合は `DEVELOPER_DIR` で使用するXcodeの `Contents/Developer` を指定できます。
2. 製品ターゲットのSigning & CapabilitiesでTeamを選びます。プロジェクトにTeamを保存しない場合は、`archive` を実行するときに `TEAM_ID` 環境変数でチームIDを指定します。Xcodeは署名用の証明書とプロビジョニングプロファイルを取得できる必要があります。
3. チームにBundle ID `com.shuichirohayafuji.PhotoWalkChoice` を登録し、App Store Connectで同じBundle IDのiOSアプリのレコードを作成します。アップロードにはDeveloper、App Manager、Admin、Account Holderのいずれかのロールが必要です。[Appleのアップロード手順](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)

## 配信するたびに

リポジトリ直下で次のコマンドを順に実行します。`1` はビルド番号の例です。次回以降は使用済みの番号より大きい値を指定します。ストアに表示するバージョンは製品ターゲットの `MARKETING_VERSION` です。

```sh
Scripts/app-store check
Scripts/app-store archive 1
Scripts/app-store validate 1
Scripts/app-store upload 1
```

| コマンド | 実行内容 |
| --- | --- |
| `check` | 選択中のXcodeと実機用SDKを表示し、SDKが足りない場合はエラーで終了する |
| `archive` | 自動署名を使い、実機用ビルドを `.release/<番号>/PhotoWalkChoice.xcarchive` に保存する |
| `validate` | 保存済みのアーカイブをXcodeの配信検証にかける。Appleへの接続と認証が必要になる |
| `upload` | 保存済みのアーカイブをApp Store Connectへ送る。App Reviewへの提出と公開日時はApp Store Connectで設定する |

各段階で終了コードを確認します。署名エラーではTeamとXcodeのアカウント権限を確認してください。検証の通信エラーは同じ番号で再試行できます。送信中に接続が切れた場合はApp Store Connectで受信・処理状況を確認してから再試行します。既存のアーカイブは上書きしません。中身を修正して再配信するときは、新しい番号で作成してください。アーカイブにはクラッシュ解析に使うdSYMが含まれるため、配信したビルドのアーカイブは保管してください。

## 審査と公開

1. App Store Connectでビルドの処理が完了したら、該当バージョンにビルド番号を指定します。
2. 製品版のスクリーンショット、説明、サポートURL、プライバシーポリシーURL、年齢制限指定、プライバシー回答と審査連絡先を入力します。審査メモには対応iPhone、Apple Intelligenceの有効化、写真2枚と撮影意図で比較する操作を記載します。[プライバシー情報の登録](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/)
3. 手動・自動などの公開方法を選び、「審査用に追加」から提出内容を確認して「審査に提出」を選びます。手動公開を選んだ場合は承認後にリリースします。[Appleの提出手順](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/) · [公開方法の設定](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/select-an-app-store-version-release-option)

初回の公開前には、実機で同じ2枚を入れ替えて選択と理由を確認してください。[実機確認手順](Policies.md#実機確認)
