<div align="center">

<img src="docs/assets/app-icon.png" width="96" alt="FuelRings アプリアイコン" />

# FuelRings

**Claude・Gemini・Codex の残りクォータを、Apple Activity Rings の美しさで macOS デスクトップに。**

<p>
  <img src="https://img.shields.io/badge/macOS-14%2B-1d1d1f?style=flat-square&logo=apple&logoColor=white" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-6%20·%20WidgetKit-2c2c2e?style=flat-square&logo=swift&logoColor=F05138" alt="Swift 6 と WidgetKit" />
  <a href="https://github.com/Yiming-YY/FuelRings/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Yiming-YY/FuelRings/ci.yml?branch=main&style=flat-square&label=CI&color=2b6e57" alt="CI ステータス" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-2c2c2e?style=flat-square" alt="MIT ライセンス" /></a>
</p>

<p>
  <a href="README.md">English</a> · <a href="README.zh-CN.md">简体中文</a> · <strong>日本語</strong>
</p>

<p>
  <sub>
    <a href="#プロモーション動画">動画</a> ·
    <a href="#ショーケース">ショーケース</a> ·
    <a href="#主な特徴">主な特徴</a> ·
    <a href="#クイックスタート">ビルドと導入</a> ·
    <a href="#iphone-コンパニオン">iPhone 連携</a> ·
    <a href="#技術リファレンス">プライバシーとリファレンス</a>
  </sub>
</p>

<br />

<p>
  <img src="docs/assets/hero-light-ja.png" width="820" alt="FuelRings 純正ライトテーマのデスクトップウィジェット — 中サイズ 3 社表示と小サイズ単体表示" />
</p>

<sub>ネイティブ WidgetKit ウィジェット · 純正ライトサーフェス（デモデータ） · <code>v1.8.2</code> をソースビルド＆無料 Apple ID でローカル署名</sub>

</div>

<br />

## プロモーション動画

<p>
  <sub>29 秒 · 1080p60 — 同心／個別リング切替、カラーホイール配色、Mac から iPhone へのシームレス連携を一挙紹介。<em>（現在は中国語版を先行公開中、英語版も近日公開予定）</em></sub>
</p>

https://github.com/user-attachments/assets/91809005-7a62-4fb3-8e5e-5ccee4cc9eec

<br />

## ショーケース

<p>
  <sub>どんな壁紙にも自然に溶け込む設計 — 純正ライト、ダーク、そして好みの色味まで。</sub>
</p>

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/assets/widget-concentric-ja.png" width="280" alt="カスタムカラーのトワイライトプラム背景・同心二重リングウィジェット" /><br />
      <strong>カスタムカラー背景</strong><br />
      <sub>カラーホイールで壁紙に馴染む色味を自由に作成（表示：トワイライトプラム）。</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/assets/widget-grid-ja.png" width="280" alt="ダークモードの個別リングウィジェット" /><br />
      <strong>個別リングレイアウト</strong><br />
      <sub>5 時間枠と 7 日枠を 2 段の独立ゲージに並べて直感的に見比べられます。</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/assets/widget-single-ja.png" width="280" alt="Codex リセット券を表示する単体中サイズウィジェット" /><br />
      <strong>単体プロバイダー表示</strong><br />
      <sub>1 サービスのみ有効時は横並びで大きく表示し、プランやリセット券にも対応。</sub>
    </td>
  </tr>
</table>

<div align="center">
  <br />
  <img src="docs/assets/menu-bar.png" width="500" alt="ライト／ダーク両対応のメニューバーアイコンと残量低下オレンジドット" /><br />
  <strong>メニューバー常駐アイコン</strong><br />
  <sub>メニューバーとウィジェットで統一されたモノクロ炎アイコン。<strong>警告ドット</strong>をオンにすると残量低下時に右上に点が付きます。</sub>
  <br /><br />
</div>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview-twilight-ja.png" width="360" alt="日本語表示の FuelRings 概要パネル（トワイライトテーマ）" /><br />
      <strong>メニューバー ＆ 独立ウィンドウ</strong><br />
      <sub>リアルタイムプレビュー、診断メッセージ、手動同期に加え、ウィジェットからも直接開けます。</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/palette-picker-ja.png" width="360" alt="リングスタイル・背景モード・カラーホイールを備えた外観タブ" /><br />
      <strong>外観とカラーホイール</strong><br />
      <sub>同心 / 個別リング、自動・ライト・ダーク・カスタム配色をその場で調整。</sub>
    </td>
  </tr>
</table>

<br />

## 主な特徴

<table>
  <tr>
    <td width="50%" valign="top">
      <strong>ネイティブ WidgetKit デスクトップ統合</strong><br />
      <sub>小サイズで 1 サービス、中サイズで最大 3 サービスを比較。右上の同期アイコンで即時更新でき、ウィジェット本体や Spotlight から独立コントロールウィンドウを開けます。</sub>
    </td>
    <td width="50%" valign="top">
      <strong>動的ウィンドウ・制限ステータス対応</strong><br />
      <sub>Antigravity（Claude / Gemini）、Claude Code、OpenAI Codex を統合監視。単一期間のプランは 1 本の太いリングへ自動最適化し、週間上限や制限も明示します。</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>洗練された外観と日英中 3 言語</strong><br />
      <sub>同心 / 個別のリング構成、自動 / ライト / ダーク / カスタム背景、カウントダウン / 曜日 / 日付のリセット表示に加え、日本語・英語・簡体字中国語を切り替え可能。</sub>
    </td>
    <td width="50%" valign="top">
      <strong>通知と Keychain 保護 Bark プッシュ</strong><br />
      <sub>残量低下・全回復の macOS ローカル通知、メニューバー警告ドット、macOS キーチェーン保管・HTTPS 専用（リダイレクト禁止）の Bark プッシュに対応。</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong>サーバー不要の iPhone ウィジェット連携</strong><br />
      <sub>認証情報を含まないスナップショットだけを iCloud Drive 経由で iPhone の Scriptable ウィジェットへ同期。オフライン時の前回値保持や端末別の配色上書きも可能です。</sub>
    </td>
    <td width="50%" valign="top">
      <strong>ローカル完結・テレメトリ一切なし</strong><br />
      <sub>取得リクエストは Mac から各プロバイダーへ直接送信。認証ファイルは読み取り専用、実データとデモデータは別ファイル分離で、中継サーバーや解析は一切ありません。</sub>
    </td>
  </tr>
</table>

<br />

## クイックスタート

動作要件：**macOS 14 以降**、**Xcode 16 以降**、**Python 3**。

```bash
git clone https://github.com/Yiming-YY/FuelRings.git
cd FuelRings
./scripts/build_app.sh && ./scripts/install_app.sh
```

> [!TIP]
> **無料 Apple ID でのローカル署名：** ビルド前に **Xcode → Settings → Accounts** で無料 Apple ID にサインインし、**Manage Certificates…** から **Apple Development** 証明書を作成してください。`build_app.sh` が証明書を自動検出し、`install_app.sh` が署名検証・ウィジェット登録・アプリ起動まで一貫して行います。
>
> デスクトップを右クリック → **ウィジェットを編集** → **FuelRings** を検索し、中サイズの **AI クォータ** または小サイズの **AI クォータ · 二重リング** を追加します。メニューバーが混み合っている場合は、ウィジェット本体をクリックするか Spotlight（`⌘+Space`）で **FuelRings** を開いてください。

`main` ブランチから既存環境を更新する場合（前回と同じ証明書・カスタム `DEST_APP` を維持してください）：

```bash
git pull --ff-only && ./scripts/build_app.sh && ./scripts/install_app.sh
```

インストーラーは上書き前にアプリ本体・拡張機能・署名証明書・App Group を検証し、失敗時は旧バージョンの自動復元を試みます。

<br />

## iPhone コンパニオン

**iCloud Drive + Scriptable** を使い、外部サーバーなしで iPhone ホーム画面に **小サイズ（1 社）**・**中サイズ（最大 3 社）** のリングを表示できます。同期途絶時のローカルキャッシュ保持（「時点」/「同期待ち」表示）や、iPhone 側の壁紙に合わせた独立テーマ指定にも対応しています。

→ **[iPhone Scriptable セットアップ ＆ アップグレードガイドを見る](extras/ios-scriptable/README.ja.md)**

> [!NOTE]
> Mac アプリを更新しても iPhone 上のスクリプトは自動更新されません。アップグレード時は Scriptable で既存スクリプトの名前とウィジェットパラメータを保ったまま、最新の [`extras/ios-scriptable/FuelRings.js`](extras/ios-scriptable/FuelRings.js) に置き換えてプレビューを実行してください。

<br />

## 技術リファレンス

<details>
<summary><strong>データソース・保存先とプライバシー監査</strong> — テレメトリなし・読み取り専用認証・Keychain 保管</summary>

<br />

FuelRings にはテレメトリや中継プロキシサーバーがありません。クォータ取得は Mac から各サービスへ直接行われ、アプリ本体と WidgetKit 拡張はローカルの App Group 経由で表示用スナップショットのみを共有します。認証ファイルの内容を書き換えることはありません。

| コンポーネント | ローカル参照先 | 通信先ネットワーク | ソース |
| --- | --- | --- | --- |
| **Antigravity**（Claude / Gemini） | `~/.config/fuel-rings/antigravity.json` を優先読込し、次に `AGY_PATH` または `agy -p "/usage" --output-format json` を実行。OAuth フォールバックは `ANTIGRAVITY_OAUTH_TOKEN` または `~/.gemini/oauth_creds.json`。 | `cloudcode-pa.googleapis.com` および `daily-cloudcode-pa.googleapis.com` へ直接通信（CLI 経由時は各 CLI が管理）。 | [AntigravityQuotaProvider.swift](Sources/FuelRingsCore/Providers/AntigravityQuotaProvider.swift) |
| **Claude Code** | `CLAUDE_CODE_OAUTH_TOKEN` または `~/.claude/.credentials.json` を参照。**設定**で **Claude Code** を明示選択した場合のみキーチェーン `Claude Code-credentials` を参照可能。 | `api.anthropic.com/api/oauth/usage`（実験的 OAuth エンドポイント）。 | [ClaudeCodeQuotaProvider.swift](Sources/FuelRingsCore/Providers/ClaudeCodeQuotaProvider.swift) |
| **OpenAI Codex** | `~/.codex/auth.json` または `CODEX_AUTH_PATH` を読み取り、サインイン済みアカウント ID があれば送信。 | `chatgpt.com/backend-api/wham/usage`（内部エンドポイント）。 | [CodexQuotaProvider.swift](Sources/FuelRingsCore/Providers/CodexQuotaProvider.swift) |
| **アクティビティ連動更新** | Codex 履歴/SQLite、Claude 認証/プロジェクト、Antigravity CLI ログ、デスクトップ版 `DIPS-wal` の更新時刻メタデータのみ監視。 | なし。 | [ActivityWatcher.swift](Sources/FuelRingsApp/ActivityWatcher.swift) |
| **アプリ ＆ ウィジェット** | 設定は UserDefaults、実データとデモデータは App Group 内の別ファイル、更新依頼もローカルファイルを使用。 | なし。 | [SettingsStore](Sources/FuelRingsCore/SettingsStore.swift) · [SharedSnapshotStore](Sources/FuelRingsCore/SharedSnapshotStore.swift) |
| **iCloud Drive** *(任意)* | 有効サービス・期間・残量・時刻・状態・言語・外観のみ出力（認証情報、アカウント ID、Bark URL は除外）。 | 有効時のみ Apple iCloud Drive で同期。 | [ICloudMirrorStore](Sources/FuelRingsCore/ICloudMirrorStore.swift) · [FuelRings.js](extras/ios-scriptable/FuelRings.js) |
| **iPhone** *(Scriptable)* | 前回値を `fuelrings_last_readings.json`、端末テーマを `fuelrings_ios_theme.json` に保存。 | 端末内のみ。 | [FuelRings.js](extras/ios-scriptable/FuelRings.js) |
| **Bark プッシュ** *(任意)* | URL は macOS キーチェーンに保管し、移行完了後に設定内の旧平文コピーを消去。 | 有効時・テスト時に通知内容を HTTPS URL へ送信（リダイレクト不可）。 | [BarkKeychain](Sources/FuelRingsApp/BarkKeychain.swift) · [BarkPushNotifier](Sources/FuelRingsCore/BarkPushNotifier.swift) |

</details>

<details>
<summary><strong>アンインストール手順</strong> — Dry-Run 確認 ＆ ゴミ箱への安全な削除</summary>

<br />

1. デスクトップと通知センターの各 FuelRings ウィジェットを Control+クリック → **ウィジェットを削除**。
2. FuelRings の**設定**で**ログイン時に起動**をオフにし、下部の**終了**をクリック（アプリ削除済みの場合は**システム設定 → 一般 → ログイン項目と機能拡張**から削除）。
3. インストールしたユーザでリポジトリルートからプレビューを実行します（Swift 6 ツールチェーンが必要。再ビルド・証明書・`sudo` 不要）：

```bash
./scripts/uninstall_app.sh --dry-run --purge
```

出力のパス・バンドル ID・App Group を確認したうえで**いずれか一つ**を実行します（カスタム先へ入れた場合は `DEST_APP="..."` を先頭に付与）：

| 目的 | コマンド |
| --- | --- |
| アプリのみ削除（再インストール用に設定とデータを保持） | `./scripts/uninstall_app.sh --apply` |
| このユーザの設定と既知のローカルデータも消去 | `./scripts/uninstall_app.sh --apply --purge` |

- ウィジェットとアプリをパス指定で登録解除し、本体をゴミ箱へ移動します。`--purge` は環境設定を消去し、キャッシュ、HTTP ストレージ、ウィンドウ状態、ウィジェットコンテナ、App Group の 5 ファイル（`snapshot.json`、`demo_snapshot.json`、`refresh.trigger`、`manual_sync_completed.txt`、`small_page.txt`）をゴミ箱へ移します（`--permanent` 指定時は即時完全削除）。
- 他の共有ファイル、`~/.config/fuel-rings/`、各社認証情報、キーチェーン、ソースコード、ビルドフォルダは保持されます。`FUELRINGS_APP_GROUP_ID` を変更した場合は個別にご確認ください。
- スマホ連携も停止する場合は事前に設定で Bark URL を消し、iCloud Drive の出力ファイルと [iPhone 側キャッシュ](extras/ios-scriptable/README.ja.md) を手動で削除してください。
- **すでにアプリを削除済みの場合：** `~/Library/Group Containers/` で元の `<TEAM_ID>.<prefix>.shared` を確認（チーム ID なしは `DEVELOPMENT_TEAM=""`）し、プレビュー確認後に `--apply` を付けて実行します：

```bash
DEVELOPMENT_TEAM="<YOUR_TEAM_ID>" BUNDLE_ID_PREFIX=com.fuelrings ./scripts/uninstall_app.sh --purge --data-only
```

- **終了コード：** `0` = プレビュー / 完了 / アプリなし、`1` = 安全停止（パス・署名・権限を確認）、`2` = 要確認（ログイン項目やウィジェットギャラリー、`dist/`・`.build/xcode/`・Xcode DerivedData 内の余分なコピーを確認し再ログイン）。

</details>

<details>
<summary><strong>よくある質問（FAQ）とテスト・オフラインプレビュー</strong></summary>

<br />

**Mac で「古いデータ」や `--` が表示されるのはなぜですか？**
一時的な通信障害では最後の有効値を最大 30 分保持します。認証情報の変更・エラー・期限切れでキャッシュは破棄され、`--` は不明状態を示します。

**iPhone の「時点」と「同期待ち」は何を意味しますか？**
「時点」は保持している前回取得時刻です。「同期待ち」はリセット時刻を通過し、Mac からの新しい読み取りを待っている状態です。

**ウィジェットの更新ボタンを押してもすぐ変わりません。**
Mac で FuelRings を起動したままにしてください。右上の更新ボタンはアプリへ取得依頼を送り、再描画タイミングは macOS が制御します（デモモードでは通知・iCloud 書込を行いません）。

**ウィジェット一覧に FuelRings が出てきません。**
リポジトリルートで `./scripts/build_app.sh && ./scripts/install_app.sh` を再実行し、本体と拡張機能が同じ Apple Development 証明書で署名された状態で再度**ウィジェットを編集**を開いてください。

**メニューバーがノッチや他アイコンで押せない時はどうすれば開けますか？**
デスクトップウィジェットの更新ボタン以外の領域をクリックするか、Spotlight（`⌘+Space`）で **FuelRings** を起動すると独立ウィンドウが開きます。**設定**からメニューバーアイコンを非表示にすることも可能です。

**Claude のデータソース「自動」が Antigravity を優先するのはなぜですか？**
「自動」は新しい Antigravity 側の Claude 残量が取れれば優先し、取れない場合のみ Claude Code のローカル認証ファイルや環境変数を試します。キーチェーン参照を使う場合は**設定**で **Claude Code** を選択してください。

**自動テスト ＆ オフラインプレビュー** *（`ios_sync.test.js` のみ Node.js 20+ が必要）*：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --disable-sandbox
python3 -B -m unittest discover -s Tests
node --test Tests/ios_sync.test.js
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang ja --bg light --ring-style concentric --snapshot /tmp/fuelrings-light.png
swift run --disable-sandbox FuelRingsSnapshotCLI --demo --lang ja --bg custom --theme sunset --ring-style concentric --popover-preview /tmp/fuelrings-ja.png
```

</details>

<br />

<div align="center">
  <sub><a href="LICENSE">MIT ライセンス</a>のもとで公開されています · バグ報告やデザイン提案は <a href="https://github.com/Yiming-YY/FuelRings/issues">GitHub Issues</a> まで</sub>
</div>
