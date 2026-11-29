# App Store で配信する

[配信ツール](../Scripts/app-store) は、製品スキーム `PhotoWalkChoice` をRelease構成でアーカイブし、指定したビルドの検証とApp Store Connectへのアップロードを行います。認証にはXcodeでサインインしたApple Accountと自動署名を使います。

## 初回の準備

MacにiOS 27以降のSDKを含むXcodeとPython 3.9以降を用意します。配信CLIはPython標準ライブラリからXcodeを呼び出します。複数のXcodeがある場合は `DEVELOPER_DIR` で使用するXcodeの `Contents/Developer` を指定できます。

### 署名チームを設定する

1. 配信に使うApple AccountでApple Developerの **Account → Membership details** を開きます。複数のチームに所属している場合は、今回のApp Store Connectのアプリを所有するチームに切り替え、チーム名と10文字の **Team ID** を控えます。[AppleのTeam ID確認手順](https://developer.apple.com/help/glossary/team-id/)
2. Xcodeの **Settings → Accounts（Apple Accounts）** を開き、Apple Accountを追加します。サインイン後、アカウントを選び、先ほどのApple Developer Programのチーム名が表示されることを確認します。無料のPersonal TeamはApp Store配信には使えません。[Appleのアカウントと署名の案内](https://developer.apple.com/documentation/xcode/sharing-your-teams-signing-certificates)
3. `PhotoWalkChoice.xcodeproj` を開き、左のProject navigatorで青いプロジェクトを選びます。中央の **TARGETS → PhotoWalkChoice → Signing & Capabilities** を開き、**Release**（または **All**）で **Automatically manage signing** をオンにします。
4. **Team** で手順1のチーム名を選び、**Bundle Identifier** が `com.shuichirohayafuji.PhotoWalkChoice` であることを確認します。Xcodeがこの選択をプロジェクトに保存します。次のコマンドで実機向けReleaseの設定を読み出せます。`DEVELOPMENT_TEAM` が控えたTeam ID、`CODE_SIGN_STYLE` が `Automatic` なら設定完了です。

```sh
xcodebuild -project PhotoWalkChoice.xcodeproj -scheme PhotoWalkChoice \
  -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath .sim-check/signing-settings -showBuildSettings | \
  grep -E '^[[:space:]]+(DEVELOPMENT_TEAM|CODE_SIGN_STYLE|PRODUCT_BUNDLE_IDENTIFIER) ='
```

**プロジェクトにTeamを保存しない場合**は、手順1・2を済ませ、`archive` の実行時にチームを指定します。次の `ABCDEFGHIJ` を自分のTeam IDに置き換えてください。この指定は今回のアーカイブにだけ適用されます。`validate` と `upload` は作成済みのアーカイブを使います。

```sh
TEAM_ID=ABCDEFGHIJ Scripts/app-store archive 1
```

Teamが候補に出ないときは、Xcodeに追加したApple Accountとチームへの招待・参加状況を確認してください。チームを選べてもプロファイル作成の権限エラーが出る場合は、チーム管理者に対象のBundle IDとCertificates, Identifiers & Profilesへのアクセスを確認します。[Appleの自動署名の権限](https://developer.apple.com/help/account/access/automatic-signing-controls)

### App Store Connectにアプリを登録する

チームにBundle ID `com.shuichirohayafuji.PhotoWalkChoice` を登録し、App Store Connectで同じBundle IDのiOSアプリのレコードを作成します。アップロードにはDeveloper、App Manager、Admin、Account Holderのいずれかのロールが必要です。[Appleのアップロード手順](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)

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
