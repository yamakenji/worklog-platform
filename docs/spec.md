# System Spec — Worklog Platform

> **ステータス**: 草稿（要レビュー）  
> **関連文書**: `docs/requirements.md`, `docs/data-model.md`, `docs/aggregation-rules.md`

---

## 1. システム概要

Worklog Platform は、Slack スラッシュコマンドを主入力として作業記録を受け付け、案件・社内業務・メンバー別に工数を集計するシステムである。

作業記録は以下の 4 ステップで扱う。

1. **Capture** — Slack 投稿や手入力から作業素材を受け付ける
2. **Allocate** — 案件・社内業務へ時間を割り当てる
3. **Confirm** — 実績として確定する（MVP では即時確定）
4. **Aggregate** — 日次・月次・チーム別に集計する

---

## 2. Slack インタフェース仕様

### 2.1 サポートするコマンド（MVP）

| コマンド | 概要 |
|---|---|
| `/log <target> <duration> [description]` | 単一ターゲットへ記録 |
| `/log split <target1> <d1> <target2> <d2> ... [description]` | 複数ターゲットへ按分記録 |
| `/report today` | 当日の記録一覧と合計を返す |
|| `/report month` | 当月の案件別集計を返す |
|| `/report month --save` | 当月の集計結果をスナップショットとして保存する |

### 2.2 入力形式

- `<target>` : 案件コード（例: `PJT-A`）または社内業務コード（例: `INT-MEETING`）
- `<duration>` : 分単位（例: `90m`, `120m`）
- `[description]` : 省略可能な作業メモ（自由テキスト）

### 2.3 入力例

```
/log PJT-A 120m 提案資料作成
/log INT-MEETING 60m 週次会議
/log split PJT-A 90m INT-TRAINING 30m 勉強会準備
/report today
/report month
/report month --save
```

---

## 3. 不変条件（Invariants）

以下の条件はシステムのいかなる状態でも成立しなければならない。

| ID | 不変条件 |
|---|---|
| INV-01 | `WorkRecord` の配賦合計時間 = `WorkRecord` の総時間 |
| INV-02 | 同一メンバーの 1 日の `WorkRecord` 合計時間 ≤ 1440 分 |
| INV-03 | `WorkRecord` は 1 件以上の `Allocation` を持つ |
| INV-04 | `Allocation` の配賦先は登録済みの `Project` または `InternalActivity` である |
| INV-05 | `DurationMinutes` の値は 1 以上 1440 以下 |

---

## 4. 振る舞い仕様

### 4.1 `/log` 処理フロー

1. コマンドをパースし、ターゲットコードと時間を抽出する
2. ターゲットコードが存在するか検証する（存在しない場合: エラー）
3. 配賦合計と総時間が一致するか検証する（一致しない場合: エラー）
4. INV-02 を満たすか検証する（超過する場合: エラー）
5. `WorkRecord` を作成・永続化する
6. Slack に完了メッセージを返す

### 4.2 エラー応答

| エラー種別 | Slack へのメッセージ例 |
|---|---|
| 存在しない案件コード | `案件コード "PJT-X" は登録されていません。/log PJT-A ... のように正しいコードを指定してください。` |
| 24 時間超過 | `本日の記録合計が 24 時間を超えます。現在の合計: XX 時間 YY 分。` |
| 按分時間不一致 | `按分の合計時間が一致しません。(合計: XXm、指定: YYm)` |
| パース失敗 | `入力形式が正しくありません。例: /log PJT-A 120m 作業説明` |

### 4.3 `/report today` 処理フロー

1. リクエストメンバーの当日 `WorkRecord` 一覧を取得する
2. 案件・社内業務ごとの合計時間を算出する
3. Slack に一覧と合計を返す

### 4.4 `/report month` 処理フロー

1. リクエストメンバーの当月 `WorkRecord` 一覧を取得する
2. 案件・社内業務ごとの月次合計時間を算出する（`docs/aggregation-rules.md` 参照）
3. Slack に集計結果を返す

### 4.5 `/report month --save` 処理フロー

1. `/report month` と同じ手順で当月の集計を算出する
2. 集計結果を `MonthlySnapshot` として DynamoDB に保存する（上書き）
3. 既存スナップショットがある場合は `savedAt` を更新して上書きする
4. Slack に保存完了メッセージと集計サマリーを返す

**制約**
- スナップショット保存後も `WorkRecord` の遡及修正は可能
- スナップショットは集計の再計算には影響しない（参照専用）
- 1 メンバー × 1 対象月につき 1 件のスナップショットのみ保持する

**応答例**
```
✅ 2026年4月の工数をスナップショットとして保存しました。
保存日時: 2026-04-30 15:00

PJT-A : 30.0h
INT-MEETING : 5.0h
合計 : 35.0h
```

---

## 5. 入力制約

| 項目 | 制約 |
|---|---|
| `DurationMinutes` | 1 以上 1440 以下の整数 |
| `description` | 0〜500 文字 |
| `workDate` | 過去 30 日以内（MVP の操作起点日を基準）|
| 1 リクエストの最大按分数 | 5 件まで（MVP） |

---

## 6. スコープ外（将来仕様）

- 訂正・取消の詳細フロー（MVP では上書きで対応）
- スナップショットの一覧表示・過去月スナップショット参照
- チームリーダー向けの集計コマンド
- Slack Bot の OAuth 認可フロー詳細
- Web UI 仕様
