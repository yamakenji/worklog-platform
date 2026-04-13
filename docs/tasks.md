# Tasks — Worklog Platform

> **ステータス**: Phase 0 進行中  
> **関連文書**: `docs/requirements.md`, `docs/spec.md`

---

## Phase 0: 仕様固定

| ID | タスク | 担当 | 状態 |
|---|---|---|---|
| T0-01 | `constitution.md` を作成・レビュー | 人間 | ✅ 完了 |
| T0-02 | `docs/requirements.md` を作成・レビュー | 人間 + Oz | ✅ 完了（要レビュー） |
| T0-03 | `docs/spec.md` を作成・レビュー | 人間 + Oz | ✅ 完了（要レビュー） |
| T0-04 | `docs/aggregation-rules.md` を作成・レビュー | 人間 + Oz | ✅ 完了（要レビュー） |
| T0-05 | `docs/acceptance/log-work.feature` を作成 | 人間 + Oz | ✅ 完了（要レビュー） |
| T0-06 | `docs/acceptance/split-allocation.feature` を作成 | 人間 + Oz | ✅ 完了（要レビュー） |
| T0-07 | `docs/acceptance/monthly-summary.feature` を作成 | 人間 + Oz | ✅ 完了（要レビュー） |
| T0-08 | `docs/adr/ADR-001-runtime.md` を作成・合意 | 人間 | ✅ 完了（要レビュー） |
| T0-09 | `docs/adr/ADR-002-persistence-model.md` を作成・合意 | 人間 | ✅ 完了（要レビュー） |
| T0-10 | 未決定事項の解消（plan.md / data-model.md の TODO） | 人間 | ⬜ 未着手 |

---

## Phase 1: MVP ドメイン実装

| ID | タスク | 担当 | 状態 |
|---|---|---|---|
| T1-01 | Gradle プロジェクト初期化（Kotlin + multi-module） | Junie / Claude | ⬜ 未着手 |
| T1-02 | `DurationMinutes`, Value Object 群を実装 | Junie | ⬜ 未着手 |
| T1-03 | `AllocationTarget`, `Allocation` を実装 | Junie | ⬜ 未着手 |
| T1-04 | `WorkRecord` を実装（INV-01, INV-03 の保証含む） | Junie | ⬜ 未着手 |
| T1-05 | `WorkRecord` のドメインテストを作成 | Junie | ⬜ 未着手 |
| T1-06 | 24 時間超過チェックのドメインロジックを実装 | Junie | ⬜ 未着手 |
| T1-07 | `Project`, `Member`, `InternalActivity` を実装 | Junie | ⬜ 未着手 |
| T1-08 | `DomainError` sealed interface を定義 | Junie | ⬜ 未着手 |
| T1-09 | 全ドメインテストがパスすることを確認 | 人間 | ⬜ 未着手 |

---

## Phase 2: MVP アプリケーション実装

| ID | タスク | 担当 | 状態 |
|---|---|---|---|
| T2-01 | Port インタフェース定義（Repository 類） | Claude | ⬜ 未着手 |
| T2-02 | `LogWorkUseCase` を実装 | Claude / Junie | ⬜ 未着手 |
| T2-03 | `ReportTodayUseCase` を実装 | Claude / Junie | ⬜ 未着手 |
| T2-04 | `ReportMonthUseCase` を実装 | Claude / Junie | ⬜ 未着手 |
| T2-05 | Slack コマンドパーサを実装（`/log`, `/report`） | Claude / Junie | ⬜ 未着手 |
| T2-06 | DynamoDB アダプタ（WorkRecord CRUD）を実装 | Claude | ⬜ 未着手 |
| T2-07 | DynamoDB アダプタ（Project / Member 参照）を実装 | Claude | ⬜ 未着手 |
| T2-08 | Lambda ハンドラ（SlackHandler）を実装 | Claude | ⬜ 未着手 |
| T2-09 | アプリケーションテスト（acceptance シナリオ対応）を作成 | Claude / Junie | ⬜ 未着手 |
| T2-10 | ローカル DynamoDB での E2E 動作確認 | 人間 | ⬜ 未着手 |

---

## Phase 3: UX 改善

| ID | タスク | 担当 | 状態 |
|---|---|---|---|
| T3-01 | エラーメッセージの改善・テスト | Junie | ⬜ 未着手 |
| T3-02 | 按分入力のモーダル UI 対応 | TBD | ⬜ 未着手 |
| T3-03 | 記録し忘れへのリマインダー導線 | TBD | ⬜ 未着手 |

---

## Phase 4: 将来拡張

| ID | タスク | 担当 | 状態 |
|---|---|---|---|
| T4-01 | Event Sourcing 導入可否の再評価 | 人間 | ⬜ 未着手 |
| T4-02 | Read Model 分離の設計 | TBD | ⬜ 未着手 |
| T4-03 | チーム別レポート強化 | TBD | ⬜ 未着手 |
| T4-04 | 自動入力補助（Slack 投稿解釈）の検討 | TBD | ⬜ 未着手 |
