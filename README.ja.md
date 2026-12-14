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

- **Apple Fitness 風のエネルギーリング**：**Claude**・**Gemini**・**Codex** に対応。Small（1プロバイダー）および Medium（1〜3プロバイダー自動調整）を用意し、個別リング／同心二重リング（外側：週間枠、内側：5時間枠）を切り替えられます。週間枠のみのプランでは自動的に単環表示へ最適化され、週間上限に達した際（0%）やアカウント制限時は 5時間枠をグレーアウトして誤認を防ぎます。
- **自動 / ライト / ダーク / カスタムの 4 つの背景モード**：macOS の外観に自動で合わせるモードに加え、Apple カレンダー風の純白カード、チャコールブラック、さらにカラーホイールやプリセットによる自由な配色が可能です。
- **メニューバー＆独立コントロールウィンドウ**：メニューバーのポップオーバーに加えて、デスクトップウィジェット本体のクリックや Spotlight 検索からドラッグ可能な独立コントロールパネルを直接開けます（右上の同期ボタンのみクリックすれば静かに再取得）。ノッチ付き MacBook 等でメニューバーが混雑している場合は、設定からメニューバーアイコンを非表示にすることも可能です。そのほか、正確なローカルリセット時刻、Codex プラン／リセット券バッジ、低残量・満額回復通知、**設定**下部の GitHub Issues フィードバック入口を備えています。
- **ゼロ設定の自動検出＆日英中 3言語 UI**：初回起動時にローカル設定済みのプロバイダーを自動検出し、システム言語追従または日本語・英語・簡体字中国語の切り替えに対応します。

<p align="center">
  <img src="docs/assets/widget-light-concentric.png" width="380" alt="ライトモードの同心二重リングウィジェット" />
  <img src="docs/assets/widget-grid.png" width="380" alt="ダークモードの個別リングウィジェット" />
</p>
<p align="center">
  <img src="docs/assets/widget-single.png" width="380" alt="Codex リセット券を表示する単体 Medium ウィジェット" />
  <img src="docs/assets/palette-picker.png" width="300" alt="リングスタイル、背景モード、カラーホイールを備えた外観タブ" />
</p>

## ソースからのビルド

1. macOS 14 以降に Xcode 16 以降をインストールします。
2. **Xcode → Settings → Accounts** で無料 Apple ID にサインインし、**Manage Certificates…** から必要に応じて **Apple Development** 証明書を作成します。
3. リポジトリのルートディレクトリで以下を実行します。

```bash
git clone https://github.com/Yiming-YY/FuelRings.git
cd FuelRings
./scripts/build_app.sh
./scripts/install_app.sh
```

ビルドスクリプトがローカルの Apple Development 証明書を自動検出し、インストーラーが署名検証・ウィジェット拡張の登録・FuelRings の起動まで行います。デスクトップを右クリックして **ウィジェットを編集** を開き、**FuelRings** を検索して中サイズの **AI Quota** または小サイズの **AI Quota · Single Ring** を追加してください。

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

スクリプトはアプリと拡張機能を検証し、パスを指定してウィジェットとアプリの登録解除を要求した後、アプリをゴミ箱に移します。**`--purge` は環境設定を完全に消去**し、キャッシュ、HTTP ストレージ、ウインドウの復元情報、ウィジェットのコンテナ、App Group の 4 ファイル（`snapshot.json`、`refresh.trigger`、`manual_sync_completed.txt`、`small_page.txt`）をゴミ箱に移します。同じ識別子のコピーにも影響します。内容を確認してから、ゴミ箱の対象項目だけを削除してください。`--apply` に `--permanent` を追加すると、一覧のファイルを直ちに完全削除します。自動で完全削除に切り替わることはありません。

共有フォルダ内のほかのファイル、`~/.config/fuel-rings/`、各サービスの認証情報、キーチェーン、ソース、ビルドしたコピーは残ります。`FUELRINGS_APP_GROUP_ID` を別途設定した場合は、そのグループの共有データを個別に確認してください。

**アプリを削除済みの場合**は、プレビューまたは `~/Library/Group Containers/` で元の `チームID.接頭辞.shared` を確認します。下の例を実際の識別子に置き換えてプレビューします。チーム ID がない場合は `DEVELOPMENT_TEAM=""` と指定します。ほかのコピーがデータを使っていないことを確認してから同じコマンドに `--apply` を追加します。

```bash
DEVELOPMENT_TEAM=ABCDE12345 BUNDLE_ID_PREFIX=com.fuelrings ./scripts/uninstall_app.sh --purge --data-only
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
| アプリ本体＆ウィジェット | macOS の UserDefaults に設定を保存し、ローカル App Group 経由で `snapshot.json` と `refresh.trigger` を共有します。 | なし。 | [SettingsStore.swift](Sources/FuelRingsCore/SettingsStore.swift), [SharedSnapshotStore.swift](Sources/FuelRingsCore/SharedSnapshotStore.swift) |

## よくある質問（FAQ）

**デスクトップのウィジェットギャラリーに FuelRings が表示されません。** リポジトリルートから署名付きビルドとインストールスクリプトを再実行したうえで、**ウィジェットを編集** を開き直してください。本体アプリと埋め込み拡張機能の両方がローカルの Apple Development 証明書で署名されます。

**ノッチや他のアイコンでメニューバーがいっぱいで、アイコンが押せません。** デスクトップウィジェットのリング部分や余白をクリックするか、Spotlight（`⌘+Space`）で **FuelRings** を起動すると独立コントロールウィンドウが開きます。メニューバー領域を節約したい場合は、**設定 → 一般** から **メニューバーにアイコンを表示** をオフにできます。

**プロバイダーの残量が表示されません。** **概要**タブ下部の診断表示を確認してください。Antigravity は `agy /usage` が動作するか確認するか **設定** から実行ファイルを指定してください。Claude Code や Codex は各 CLI で再ログイン後に更新してください。

**Claude のデータソース「自動」で Antigravity が優先されるのはなぜですか？** 「自動」では最新の Antigravity 側 Claude 残量が取得できた場合そちらを採用し、取得できない場合のみ Claude Code のローカル認証ファイルまたは環境変数へフォールバックします。キーチェーン参照を使う場合は **設定** で **Claude Code** を選択してください。

**ログインせずに両方のリングデザインを試せますか？** **設定**で **デモモード** をオンにするか、下記のオフラインプレビューコマンドをお使いください。

## テストとオフラインプレビュー

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --disable-sandbox
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang ja --bg light --ring-style concentric --snapshot /tmp/fuelrings-light.png
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang ja --bg custom --theme sunset --ring-style concentric --popover-preview /tmp/fuelrings-ja.png
```

本プロジェクトは [MIT ライセンス](LICENSE) のもとで公開されています。
