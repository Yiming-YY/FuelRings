[English](README.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md)

# iPhone で FuelRings の残量を確認する

[Mac 版 FuelRings](../../README.ja.md) が残量を取得し、iPhone の [Scriptable](https://scriptable.app) が iCloud Drive のスナップショットを読み込みます。iPhone で各 AI サービスにログインする必要はありません。ウィジェットの同期と Bark 通知は個別に有効化でき、初期設定では両方ともオフです。

## すでにお使いの場合

Mac アプリを更新しても iPhone のスクリプトは更新されません。現在のスクリプトをバックアップしてから、Scriptable で既存の `FuelRings` を開き、本文を新しい [FuelRings.js](./FuelRings.js) に置き換えてください。名前、先頭のアイコン設定のコメント、ウィジェットのパラメータはそのまま残します。保存後、中サイズのプレビューを開いてください。iPhone のテーマは別のファイルに保存されます。

## 初めて設定する

1. 両方の端末で同じ Apple Account を使い、iCloud Drive をオンにします。iPhone に Scriptable をインストールし、一度開いてフォルダを作成します。
2. Mac の **FuelRings → 設定 → データソースと設定** で **iCloud 同期（iOS ウィジェット）** をオンにします。デモモードをオフにして手動で更新します。
3. Scriptable で `FuelRings` というスクリプトを作り、[FuelRings.js](./FuelRings.js) の内容を貼り付けて保存します。Mac からファイルを `iCloud Drive/Scriptable/` にコピーする方法もあります。
4. iPhone の「ファイル」で iCloud Drive を確認します。`Scriptable/fuelrings_snapshot.json` があれば直接読み込めます。`FuelRings/snapshot.json` がある場合は **Scriptable → Settings → File Bookmarks** でそのファイルか親フォルダを選び、ブックマーク名を `FuelRings` にします。
5. Scriptable で `FuelRings` を実行し、中サイズのプレビューを選びます。Mac と残量が一致することを確認します。
6. ホーム画面に小サイズまたは中サイズの Scriptable ウィジェットを追加します。長押しして「ウィジェットを編集」を選び、スクリプトに `FuelRings` を指定します。

## サービスと背景を選ぶ

小サイズは **Parameter** が空欄なら有効なサービスの先頭を表示します。`claude`、`gemini`、`codex` で指定もできます。サービスごとに小サイズを作って重ねると、スワイプで切り替えられます。中サイズは最大 3 サービスを表示し、サービス指定は無視します。

Scriptable で実行すると、iPhone 専用の背景を選べます。`gemini, slate` や `codex, #2B4560` のようにウィジェットごとに色を指定すると、その色が優先されます。両サイズとも `mac` で Mac の設定に合わせ、`auto` でライトとダークを自動で切り替えます。固定色には `light`、`dark`、`slate`、`plum`、`violet`、`teal`、`amber`、`gray`、または 16 進カラーコードが使えます。

## 表示の見方

| 表示 | 意味 |
| --- | --- |
| オレンジ色の「時点」、昨日、日付 | キャッシュや以前の残量を表示しています。取得から 30 分経つと上部の時刻がオレンジ色になります。より古いサービスには個別に時刻が表示されます。 |
| 同期待ち | この枠の残量を確認できません。前回の値は記録されたリセット時刻まで、時刻が不明なら最大 24 時間保持します。期限後の再表示では Mac からの新しい値を待ちます。 |
| 週次上限 | 5 時間枠の残量が 100% でも利用できません。リセット時刻を過ぎただけで満額とは判断しません。 |

## 残量が表示されない、または更新されない場合

**FuelRings Snapshot Missing** は、有効なスナップショットも端末のキャッシュも読み込めない状態です。次の順番で確認してください。

1. **Mac**　ネットワークに接続し、スリープを解除して FuelRings を起動します。デモモードをオフにして手動で更新します。iPhone の「ファイル」で更新日時を確認します。ファイルがなければ手順 4 の保存先とブックマークを確認し、古い場合はファイルを開いてダウンロードを要求します。
2. **Scriptable**　プレビューを選ぶとファイルを読み直し、Mac が記録した時刻が最も新しい有効なスナップショットを選びます。ファイルがない場合や古い場合は一度再試行します。
3. **プレビューだけが新しい場合**　データは iPhone に届いています。通常は 5 分後、リセットや古いデータへの表示切り替えが近い場合はそれより早く更新を要求します。[実際の更新時刻は iOS が決める](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date/)ため、プレビューを開いてもホーム画面がすぐに更新されるとは限りません。

## プライバシーとデータの削除

[Mac の出力](../../Sources/FuelRingsCore/ICloudMirrorStore.swift) には、有効なサービス、利用枠、残量、時刻、状態、言語、外観が含まれます。認証情報、アカウント ID、Bark の URL は含みません。同期をオフにすると書き込みが止まります。Scriptable は端末内の `fuelrings_last_readings.json` に前回の残量を保存し、一部の取得失敗や iCloud の一時的な障害に備えます。

同じサービスのアカウントを端末側で区別できません。切り替える際は同期をオフにし、iCloud Drive のスナップショットと iPhone の Scriptable ローカル書類内の `fuelrings_last_readings.json` を削除してください。テーマも初期化したい場合だけ `fuelrings_ios_theme.json` を削除します。

## Bark 通知（任意）

Mac の **設定 → 通知 → スマホ通知 (Bark)** で HTTPS の URL を入力し、テスト送信後に残量低下や回復の通知を選びます。[通知機能](../../Sources/FuelRingsCore/BarkPushNotifier.swift) はタイトル、本文、グループを指定先に送信します。URL は Mac のキーチェーンに保存されます。スクリーンショットや GitHub Issues に載せないでください。削除する場合はアンインストール前に設定で URL を消去します。
