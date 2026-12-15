<p align="center"><a href="README.md">English</a> | <a href="README.zh-CN.md">简体中文</a> | <a href="README.ja.md">日本語</a></p>

<p align="center"><img src="docs/assets/app-icon.png" width="108" alt="FuelRings アプリアイコン" /></p>
<h1 align="center">FuelRings</h1>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-24385a" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-6-F05138" alt="Swift 6" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-3b8766" alt="MIT ライセンス" /></a>
  <a href="https://github.com/Yiming-YY/FuelRings/actions/workflows/ci.yml"><img src="https://github.com/Yiming-YY/FuelRings/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI ステータス" /></a>
</p>

<p align="center">Claude・Gemini・Codex の残りクォータと次回リセット時刻を、メニューバーやデスクトップからひと目で確認。</p>
<p align="center"><strong>現在はソースビルドのみ対応 · Xcode 上で無料 Apple ID を使ってローカル署名できます。</strong></p>

<figure>
  <p align="center"><img src="docs/assets/overview-twilight-ja.png" width="405" alt="日本語表示の FuelRings 概要画面（トワイライトテーマ・3プロバイダーの同心二重リング）" /></p>
  <p align="center"><sub>トワイライトテーマ · 中サイズ概要 · デモデータ</sub></p>
</figure>

## 主な機能

- **デスクトップウィジェット**　小サイズでは表示するサービスを固定でき、中サイズでは最大 3 つを比較できます。中サイズでは個別リングと二重リングを切り替えられ、二重リングでは外側が長期、内側が短期の残量を示します。期間が 1 つだけのプランではリングも 1 本です。
- **メニューバー**　リセット時刻はカウントダウン・曜日・日付から選べます。Codex のプランやリセット券も取得できれば表示します。ウィジェット本体または Spotlight から独立ウインドウを開けます。
- **外観と言語**　自動・ライト・ダーク・カスタムカラーに対応。表示言語はシステム設定のほか、日本語・英語・簡体字中国語から選べます。
- **通知と iPhone 連携**　残量低下や全回復を Mac で通知します。[iCloud 経由の Scriptable ウィジェットと Bark 通知](extras/ios-scriptable/README.ja.md) は個別に有効化でき、初期設定では両方ともオフです。

### 1.8.2 の変更点 · ビルド 25

- **Mac**　小サイズと 3 サービス表示の中サイズでリングを拡大しました。5 時間枠の残量が 100% でも、週次上限やアカウント制限がある場合は、選択リストとウィジェットに制限の理由を表示します。
- **iPhone**　リングを拡大し、共通の炎アイコンを追加しました。ライトとダークの自動切り替え時も見やすくなりました。取得に失敗したサービスは前回の残量と時刻を表示し、各枠のリセット後は新しいデータを待ちます。

### メニューバーとデスクトップウィジェット

<p align="center">
  <img src="docs/assets/menu-bar.png" width="448" alt="ライトとダークのメニューバー表示例。右側は残量低下を示すオレンジの点付き" />
</p>

メニューバーと大小の Mac ウィジェットには、共通のモノクロの炎アイコンが表示されます。設定で「警告ドット」をオンにすると、残量が少ないときにアイコンの右上にオレンジの点が付きます。表示幅が足りないときは FuelRings の文字を省き、同期時刻とバッジを優先します。

<p align="center">
  <img src="docs/assets/widget-concentric-ja.png" width="377" alt="カスタム背景で Claude、Gemini、Codex の残量を比較する中サイズウィジェット" />
  <img src="docs/assets/widget-small-ja.png" width="203" alt="炎のアイコンと同期時刻を表示した Claude の小サイズウィジェット" />
</p>

<details>
<summary>その他のレイアウトとカラーホイール</summary>

<p align="center">
  <img src="docs/assets/widget-light-concentric-ja.png" width="366" alt="ライトモードの同心二重リングウィジェット" />
  <img src="docs/assets/widget-grid-ja.png" width="366" alt="ダークモードの個別リングウィジェット" />
</p>
<p align="center">
  <img src="docs/assets/widget-single-ja.png" width="366" alt="Codex リセット券を表示する単体 Medium ウィジェット" />
  <img src="docs/assets/palette-picker-ja.png" width="300" alt="リングスタイル、背景モード、カラーホイールを備えた外観タブ" />
</p>

</details>

## iPhone ウィジェット

[設定とトラブルシューティング](extras/ios-scriptable/README.ja.md) · 小サイズで 1 サービス、中サイズで最大 3 サービスを表示します。**Mac アプリを更新しても iPhone のスクリプトは更新されません。** Scriptable で既存のスクリプトを開き、名前とウィジェットのパラメータを残したまま、新しい [FuelRings.js](extras/ios-scriptable/FuelRings.js) に書き換えてプレビューしてください。

## ソースからのビルド

1. macOS 14 以降で Xcode 16 以降と Python 3 を用意します。
2. **Xcode → Settings → Accounts** で無料 Apple ID にサインインし、**Manage Certificates…** から必要に応じて **Apple Development** 証明書を作成します。
3. リポジトリのルートディレクトリで以下を実行します。

```bash
git clone https://github.com/Yiming-YY/FuelRings.git
cd FuelRings
./scripts/build_app.sh && ./scripts/install_app.sh
```

ビルドスクリプトがローカルの Apple Development 証明書を自動検出し、インストーラーが署名検証・ウィジェット拡張の登録・FuelRings の起動まで行います。デスクトップを右クリックして **ウィジェットを編集** を開き、**FuelRings** を検索して中サイズの **AI クォータ** または小サイズの **AI クォータ · 二重リング** を追加してください。

### インストール済みの場合

リポジトリのルートで、現在のブランチが `main` で未コミットの変更がないことを確認します。前回と同じ Apple Development 証明書でビルドしてください。インストール先を変更した場合は、今回も同じ `DEST_APP` を指定します。

```bash
git pull --ff-only && ./scripts/build_app.sh && ./scripts/install_app.sh
```

インストーラーはアプリ本体、ウィジェット、署名証明書、App Group を確認します。同じ Apple ID でも証明書が変わると上書きを中止します。登録や起動に失敗した場合は旧版の復元を試みます。復元できない場合は、ターミナルに表示されたバックアップを保管してください。

## FuelRings のアンインストール

1. デスクトップと通知センターにある FuelRings のウィジェットをそれぞれ Control キーを押しながらクリックし、**ウィジェットを削除**を選びます。
2. FuelRings の**設定**で**ログイン時に起動**をオフにし、パネル下部の**終了**をクリックします。アプリを削除済みの場合は、**システム設定 → 一般 → ログイン項目と機能拡張**で FuelRings を削除します。
3. インストールしたユーザでリポジトリのルートから次のコマンドを実行し、対象を確認します。Swift 6 のツールチェーンが必要です。アプリの再ビルド、署名証明書、`sudo` は不要です。

```bash
./scripts/uninstall_app.sh --dry-run --purge
```

パス、バンドル ID、App Group を確認し、以下のコマンドから**いずれか一つ**を実行します。既定のパスは `/Applications/FuelRings.app` です。場所を変更した場合は、各コマンドの先頭に `DEST_APP="$HOME/Applications/FuelRings.app"` のように元のパスを指定します。

| 目的 | コマンド |
| --- | --- |
| アプリを削除し、再インストール用に設定とデータを残す | `./scripts/uninstall_app.sh --apply` |
| このユーザの設定と既知のローカルデータも消去する | `./scripts/uninstall_app.sh --apply --purge` |

スクリプトはアプリと拡張機能を検証し、パスを指定してウィジェットとアプリの登録解除を要求した後、アプリをゴミ箱に移します。**`--purge` は環境設定を完全に消去**し、キャッシュ、HTTP ストレージ、ウインドウの復元情報、ウィジェットのコンテナ、App Group の 5 ファイル（`snapshot.json`、`demo_snapshot.json`、`refresh.trigger`、`manual_sync_completed.txt`、`small_page.txt`）をゴミ箱に移します。同じ識別子のコピーにも影響します。内容を確認してから、ゴミ箱の対象項目だけを削除してください。`--apply` に `--permanent` を追加すると、一覧のファイルを直ちに完全削除します。自動で完全削除に切り替わることはありません。

共有フォルダ内のほかのファイル、`~/.config/fuel-rings/`、各サービスの認証情報、キーチェーン、ソース、ビルドしたコピーは残ります。`FUELRINGS_APP_GROUP_ID` を別途設定した場合は、そのグループの共有データを個別に確認してください。

スマートフォン連携のデータも消す場合は、アンインストール前に設定で Bark の URL を消去し、iCloud Drive のスナップショットを手動で削除してください。アンインストーラーはキーチェーンや iCloud Drive のデータを削除しません。 端末のキャッシュは [iPhone ガイド](extras/ios-scriptable/README.ja.md) を参照して別途削除してください。

**アプリを削除済みの場合**は、プレビューまたは `~/Library/Group Containers/` で元の `チームID.接頭辞.shared` を確認します。下の例を実際の識別子に置き換えてプレビューします。チーム ID がない場合は `DEVELOPMENT_TEAM=""` と指定します。ほかのコピーがデータを使っていないことを確認してから同じコマンドに `--apply` を追加します。

```bash
DEVELOPMENT_TEAM="<YOUR_TEAM_ID>" BUNDLE_ID_PREFIX=com.fuelrings ./scripts/uninstall_app.sh --purge --data-only
```

**結果の確認。** 終了コード `0` はプレビュー、処理完了、または指定先にアプリがないことを示します。出力を確認してください。`1` は途中停止です。表示されたパス、署名、アクセス権を確認します。`2` は登録解除などの確認が必要です。完了した処理は元に戻りません。再度プレビューし、ログイン項目とウィジェットギャラリーを確認します。FuelRings がまだ表示される場合は `dist/`、`.build/xcode/`、Xcode の DerivedData にあるコピーを確認し、不要なアプリだけをゴミ箱に移してから macOS にログインし直します。

## プライバシーとローカル監査

FuelRings にテレメトリや中継プロキシサーバーはありません。クォータ取得リクエストは以下の各サービスへ直接送信され、アプリ本体と WidgetKit 拡張はローカルの App Group 経由で残量データと表示設定を共有します。各種認証ファイルは読み取り専用で参照され、アプリが内容を書き換えることはありません。

| コンポーネント | ローカル参照先 | 通信先ネットワーク | ソース |
| --- | --- | --- | --- |
| Antigravity（Claude / Gemini） | `~/.config/fuel-rings/antigravity.json` があれば優先読込し、次に `AGY_PATH` または `agy -p "/usage" --output-format json` を実行します。直接 OAuth フォールバックでは `ANTIGRAVITY_OAUTH_TOKEN` または `~/.gemini/oauth_creds.json` を参照します。 | `cloudcode-pa.googleapis.com` および `daily-cloudcode-pa.googleapis.com` へ直接通信（CLI 経由時は各 CLI が管理）。 | [AntigravityQuotaProvider.swift](Sources/FuelRingsCore/Providers/AntigravityQuotaProvider.swift) |
| Claude Code | `CLAUDE_CODE_OAUTH_TOKEN` または `~/.claude/.credentials.json` を参照。**設定**でデータソースに **Claude Code** を明示選択した場合のみ、キーチェーン項目 `Claude Code-credentials` を参照する場合があります。 | `api.anthropic.com/api/oauth/usage`（実験的 OAuth エンドポイント）。 | [ClaudeCodeQuotaProvider.swift](Sources/FuelRingsCore/Providers/ClaudeCodeQuotaProvider.swift) |
| OpenAI Codex | `~/.codex/auth.json` または `CODEX_AUTH_PATH` のファイルを読み取り、サインイン済みアカウント ID があれば併せて送信します。 | `chatgpt.com/backend-api/wham/usage`（内部エンドポイント）。 | [CodexQuotaProvider.swift](Sources/FuelRingsCore/Providers/CodexQuotaProvider.swift) |
| アクティビティ連動更新 | Codex の履歴／SQLite ファイル、Claude の認証情報／プロジェクト、Antigravity CLI の会話ログ、Antigravity デスクトップアプリの `DIPS-wal` の更新時刻のみを監視します。 | なし。 | [ActivityWatcher.swift](Sources/FuelRingsApp/ActivityWatcher.swift) |
| アプリとウィジェット | 設定は UserDefaults に保存します。実データとデモデータは App Group 内の別ファイルに保存し、更新要求もローカルファイルで伝えます。 | なし。 | [SettingsStore](Sources/FuelRingsCore/SettingsStore.swift) · [SharedSnapshotStore](Sources/FuelRingsCore/SharedSnapshotStore.swift) |
| iCloud Drive（任意） | 対象サービス、期間、残量、時刻、状態の説明、言語、外観を出力します。認証情報、アカウント ID、Bark URL は含みません。 | 有効時のみ Apple iCloud Drive で同期。 | [ICloudMirrorStore](Sources/FuelRingsCore/ICloudMirrorStore.swift) · [Scriptable](extras/ios-scriptable/FuelRings.js) |
| iPhone（Scriptable） | 前回の残量を `fuelrings_last_readings.json`、テーマを `fuelrings_ios_theme.json` に保存。 | 端末内のみ。 | [Scriptable](extras/ios-scriptable/FuelRings.js) |
| Bark（任意） | 送信先は Mac のキーチェーンに保存します。移行成功後に設定内の旧 URL を消去します。 | 有効時とテスト時に、通知のタイトル・本文・グループを指定の HTTPS URL に送信します。 | [BarkKeychain](Sources/FuelRingsApp/BarkKeychain.swift) · [BarkPushNotifier](Sources/FuelRingsCore/BarkPushNotifier.swift) |

## よくある質問（FAQ）

**Mac で「古いデータ」や `--` が表示されるのはなぜですか？** 一時的な通信障害では、最後に取得した値を最大 30 分間表示します。認証情報の変更、認証エラー、期限切れの場合は該当するキャッシュを破棄します。`--` は残量が不明な状態です。

**iPhone の「時点」と「同期待ち」は何を示しますか？** 「時点」は以前に取得した時刻です。「同期待ち」の枠は Mac から新しい値が届くまで残量を表示しません。

**ウィジェットを更新できません。** Mac で FuelRings を起動したままにしてください。右上のボタンでアプリに更新を依頼し、実際の表示時刻は macOS が決めます。デモモードでは専用データを使い、通知や iCloud への書き込みは行いません。

**デスクトップのウィジェットギャラリーに FuelRings が表示されません。** リポジトリルートから署名付きビルドとインストールスクリプトを再実行したうえで、**ウィジェットを編集** を開き直してください。本体アプリと埋め込み拡張機能の両方がローカルの Apple Development 証明書で署名されます。

**ノッチや他のアイコンでメニューバーがいっぱいで、アイコンが押せません。** デスクトップウィジェットのリング部分や余白をクリックするか、Spotlight（`⌘+Space`）で **FuelRings** を起動すると独立コントロールウィンドウが開きます。メニューバー領域を節約したい場合は、**設定 → 一般** から **メニューバーにアイコンを表示** をオフにできます。

**プロバイダーの残量が表示されません。** **概要**タブ下部の診断表示を確認してください。Antigravity は `agy /usage` が動作するか確認するか **設定** から実行ファイルを指定してください。Claude Code や Codex は各 CLI で再ログイン後に更新してください。

**Claude のデータソース「自動」で Antigravity が優先されるのはなぜですか？** 「自動」では最新の Antigravity 側 Claude 残量が取得できた場合そちらを採用し、取得できない場合のみ Claude Code のローカル認証ファイルまたは環境変数へフォールバックします。キーチェーン参照を使う場合は **設定** で **Claude Code** を選択してください。

**ログインせずに両方のリングデザインを試せますか？** **設定**で **デモモード** をオンにするか、下記のオフラインプレビューコマンドをお使いください。

## テストとオフラインプレビュー

iPhone スクリプトのテストにのみ Node.js 20 以降を使用します。テストは模擬ファイルを使うため、アカウントは不要です。

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --disable-sandbox
python3 -B -m unittest discover -s Tests
node --test Tests/ios_sync.test.js
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang ja --bg light --ring-style concentric --snapshot /tmp/fuelrings-light.png
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang ja --bg custom --theme sunset --ring-style concentric --popover-preview /tmp/fuelrings-ja.png
```

本プロジェクトは [MIT ライセンス](LICENSE) のもとで公開されています。
