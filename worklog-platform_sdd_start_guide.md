# Worklog Platform 仕様駆動開発スターターガイド

---

## エグゼクティブサマリー

本ガイドは、ITコンサルタント向け業務トラッキングシステム **Worklog Platform** を、**仕様駆動開発（Spec-Driven Development）**で構築するための実践的なスターターガイドである。  
本システムの目的は、**日々の業務記録の手間を最小化しながら、案件別・社内業務別・メンバー別の工数を日次／月次で集計できるようにすること**である。

本ガイドでは、実装前に仕様を明示的に定義し、その仕様を起点として AI コーディングエージェントを活用する。これにより、いわゆるバイブコーディングにありがちな手戻りや仕様逸脱を抑えつつ、Junie・Gemini Code Assist・Claude Code を開発工程ごとに使い分ける。

## プロジェクト識別子

- **Repository**: `worklog-platform`
- **Display name**: `Worklog Platform`
- **Package base (Kotlin)**: `jp.goodenough.worklogplatform`

---

## 1. 仕様駆動開発（SDD）の原則と本プロジェクトへの適用

### 1.1 SDDとは何か

仕様駆動開発とは、コードを書く前に**仕様を真実の源泉（Source of Truth）として定義し、その仕様を基準に設計・実装・検証を進める開発アプローチ**である。  
単に AI にプロンプトでコードを書かせるのではなく、**要件 → 仕様 → 設計 → タスク → 実装**の順に段階を踏み、人間が各段階で判断を行うことで、AI の暴走や意図しない実装を防ぐ。

本プロジェクトでは特に、以下の理由で SDD との相性が良い。

- 工数管理は業務ルールが多く、曖昧な実装が後で問題になりやすい
- Slack 入力、案件按分、社内業務、日次／月次集計など、仕様化すべき論点が多い
- ドメインルールを先に固めることで、AI を実装担当として安全に使いやすい

### 1.2 SDDの4フェーズ

| フェーズ | 主な問い | 主な成果物 | 推奨担当 |
|---|---|---|---|
| **Specify** | 何を、なぜ作るか | `requirements.md`, `acceptance/*.feature` | 人間 + Junie |
| **Plan** | どう作るか | `spec.md`, `plan.md`, `data-model.md`, `adr/*.md` | 人間 + Gemini Code Assist |
| **Tasks** | どう分割して進めるか | `tasks.md` | 人間 + Claude Code |
| **Implement** | どう実装し検証するか | ソースコード、テスト | Junie + Claude Code |

### 1.3 プロジェクト憲章とドキュメント体制

プロジェクトルートには、以下のドキュメント構成を置く。

```text
.
├── constitution.md            # 非交渉原則（技術制約・品質基準・禁止事項）
├── docs/
│   ├── requirements.md        # 利用者価値・業務要件・受け入れ観点
│   ├── spec.md                # システム仕様・振る舞い・制約
│   ├── plan.md                # 実装方針・技術スタック・アーキテクチャ
│   ├── data-model.md          # 永続化モデル・主要エンティティ・テーブル設計
│   ├── aggregation-rules.md   # 日次/月次/チーム集計ルール
│   ├── tasks.md               # 実装タスク一覧
│   ├── acceptance/
│   │   ├── log-work.feature
│   │   ├── split-allocation.feature
│   │   └── monthly-summary.feature
│   └── adr/
│       ├── ADR-001-runtime.md
│       └── ADR-002-persistence-model.md
├── .junie/
│   └── guidelines.md
├── CLAUDE.md
└── src/

```

#### 各文書の責務

- `requirements.md` : 誰のどんな課題を解決するか。何ができれば価値があるか
- `spec.md` : システムとしてどう振る舞うか。不変条件・入力制約・例外を含む
- `plan.md` : どの技術と構成で実現するか
- `data-model.md` : ドメインモデルと永続化モデルの対応
- `aggregation-rules.md` : 集計上の締め、丸め、訂正反映ルール
- `acceptance/*.feature` : 受け入れシナリオ

---

## 2. まず決めるべきプロダクト方針

### 2.1 プロダクトの本質

このシステムは単なる入力フォームではない。  
本質は、**日常行動から作業記録を収集し、それを案件別・社内業務別・メンバー別に集計可能な工数データへ変換すること**にある。

そのため、Slack 投稿は最初から正式な工数実績とみなすのではなく、次の段階を踏んで扱う。

1. **Capture** : Slack 投稿や手入力から作業素材を受け付ける
2. **Interpret / Allocate** : 案件・社内業務へ割り当てる
3. **Confirm** : 実績として確定する
4. **Aggregate** : 日次・月次・チーム別に集計する

### 2.2 初期MVPと将来拡張の分離

#### 初期MVPで実現するもの

- Slack または簡易 UI から作業を記録できる
- 記録を 1 件または複数の配賦先へ割り当てられる
- 配賦先は案件または社内業務を選べる
- 個人の日次・月次集計を確認できる
- プロジェクト別・メンバー別の基本集計を確認できる

#### 将来拡張で導入するもの

- Event Sourcing / CQRS
- Read Model の分離と非同期更新
- Slack 投稿内容の自動解釈やレコメンド
- カレンダー連携や会議ログからの半自動入力
- より高度な分析レポート

---

## 3. ドメインモデル設計（関数型DDDアプローチ）

### 3.1 コアドメイン分析

工数管理ドメインの中心は、**WorkEntry（工数エントリ）**ではなく、より正確には**記録された作業を複数の配賦先に割り当てる WorkRecord / Allocation モデル**である。

本システムでは、1 件の作業記録が以下を満たす必要がある。

- 1 人のメンバーに属する
- 1 つの作業日に属する
- 1 つ以上の配賦先を持てる
- 配賦先は案件または社内業務である
- 合計配賦時間は記録時間と一致する
- 1 日の合計記録は 24 時間を超えない

### 3.2 バウンデッドコンテキスト設計

| コンテキスト | 責務 | 主な概念 |
|---|---|---|
| **Capture** | Slack/手入力の受付 | `CapturedWork`, `InputSource` |
| **TimeTracking** | 作業記録・訂正・確定 | `WorkRecord`, `Allocation`, `Correction` |
| **ProjectManagement** | プロジェクト・社内業務・メンバー管理 | `Project`, `InternalActivity`, `Member` |
| **Reporting** | 日次・月次・チーム集計 | `DailySummary`, `MonthlySummary`, `TeamSummary` |
| **SlackIntegration** | Slack との境界適応 | Anti-Corruption Layer |

### 3.3 ドメインモデルの基本形

#### 主要概念

- `CapturedWork` : Slack 投稿などから受け付けた作業素材
- `WorkRecord` : 集計可能な正式記録
- `Allocation` : 作業時間の配賦情報
- `AllocationTarget` : `Project` または `InternalActivity`
- `Correction` : 後からの修正・取消

#### 主要ルール

- `WorkRecord` は 1 件以上の `Allocation` を持つ
- `Allocation` の合計時間は `WorkRecord` の総時間と一致する
- `AllocationTarget` は `Project` または `InternalActivity`
- 同一メンバーの 1 日合計は 24 時間を超えてはならない
- 訂正は上書きではなく、訂正イベントとして履歴を残せることが望ましい

### 3.4 Kotlinによるモデル例

```kotlin
@JvmInline value class MemberId(val value: String)
@JvmInline value class ProjectId(val value: String)
@JvmInline value class InternalActivityId(val value: String)
@JvmInline value class WorkRecordId(val value: String)
@JvmInline value class DurationMinutes(val value: Int) {
    init { require(value in 1..1440) }
}

sealed interface AllocationTarget {
    data class Project(val id: ProjectId) : AllocationTarget
    data class InternalActivity(val id: InternalActivityId) : AllocationTarget
}

data class Allocation(
    val target: AllocationTarget,
    val minutes: DurationMinutes
)

data class WorkRecord(
    val id: WorkRecordId,
    val memberId: MemberId,
    val workDate: LocalDate,
    val description: String?,
    val totalMinutes: DurationMinutes,
    val allocations: NonEmptyList<Allocation>,
    val status: Status
) {
    enum class Status { DRAFT, CONFIRMED, CORRECTED }
}
```

### 3.5 将来拡張としてのイベント駆動モデル

将来的に監査性や再計算性を高めたい場合は、以下のイベントモデルへ拡張できる。

- `WorkCaptured`
- `WorkAllocated`
- `WorkConfirmed`
- `WorkCorrected`
- `DailySummaryGenerated`
- `MonthlySummaryGenerated`

ただし、**初期MVPでは必須ではない**。まずはシンプルな CRUD + 再計算可能な集計で始め、必要に応じて Event Sourcing / CQRS に移行する。

---

## 4. 受け入れ仕様と集計ルール

### 4.1 受け入れ仕様を先に置く理由

工数管理システムでは、画面や API よりも先に、**何を正とみなすか**を決める必要がある。  
特に以下は、実装前に仕様として固定したい。

- Slack での入力形式
- 按分入力の表現
- 24 時間超過時の扱い
- 未所属プロジェクト指定時の扱い
- 社内業務の入力方法
- 訂正・取消の扱い
- 日次／月次の締めと再集計ルール

### 4.2 受け入れシナリオ例

```gherkin
Feature: Slack投稿から工数を記録する

  Scenario: 1案件に2時間を記録する
    Given 利用者 "Kenji" が案件 "PJT-A" に参加している
    When Slackで "/log PJT-A 120m 提案資料作成" と投稿する
    Then 工数記録が作成される
    And 案件 "PJT-A" に120分が配賦される

  Scenario: 1件の作業を複数案件に按分する
    Given 利用者 "Kenji" が案件 "PJT-A" と "PJT-B" に参加している
    When Slackで "/log split PJT-A 90m PJT-B 30m 顧客打合せ準備" と投稿する
    Then 工数記録が作成される
    And 案件 "PJT-A" に90分が配賦される
    And 案件 "PJT-B" に30分が配賦される

  Scenario: 1日の合計が24時間を超える場合
    Given 利用者 "Kenji" の当日記録がすでに1380分ある
    When Slackで "/log PJT-A 90m 追加作業" と投稿する
    Then 記録は確定されない
    And エラーメッセージが返される
```

### 4.3 集計ルールとして決めるべき事項

`aggregation-rules.md` には最低限、以下を明記する。

- 日次集計の締め時刻
- 月次集計を再計算方式にするか、締め確定方式にするか
- 時間単位（分単位 / 0.5h 単位など）
- 丸め規則
- 訂正が過去月へ入った場合の扱い
- チーム集計で使う所属基準（記録時点所属 / 当月所属）

#### 初期MVPの推奨ルール

- 記録単位は **分**
- 表示は **時間（小数1位）** でもよい
- 日次集計は都度再計算
- 月次集計は再計算方式
- 訂正は即時反映
- チーム集計は記録時点所属を正とする

---

## 5. システムアーキテクチャ設計

### 5.1 初期MVPの推奨構成

初期MVPでは、**シンプルなサーバレス構成**を採用する。

```text
[Slack] ── Slash Command / Shortcut ──▶ [API Gateway]
                                              │
                                              ▼
                                      [Lambda: SlackHandler]
                                              │
                                              ▼
                                      [Lambda: Application]
                                              │
                            ┌─────────────────┴─────────────────┐
                            ▼                                   ▼
                    [DynamoDB: WorkRecords]             [DynamoDB: SummaryView]
                            │
                            ▼
                 [EventBridge Scheduler / On-demand Recalc]
                            │
                            ▼
                   [Lambda: Daily/Monthly Summary]
```

この構成でまず以下を実現する。

- `/log` による記録
- `/report today`, `/report month` による参照
- 日次・月次の再計算
- 基本的な案件別／メンバー別集計

### 5.2 将来拡張の推奨構成

将来的に以下の要件が強くなった場合、イベント駆動型へ段階的に移行する。

- 監査ログを厳密に残したい
- 訂正履歴を完全保持したい
- 集計を高頻度に非同期更新したい
- 複数の読み取りビューを増やしたい

```text
[Slack] ──▶ [API Gateway] ──▶ [Lambda: SlackHandler]
                                   │
                                   ▼
                            [Event Store]
                                   │
                          [DynamoDB Streams / Queue]
                                   │
                                   ▼
                         [Read Model Updater Lambda]
                                   │
                                   ▼
                             [Summary Read Model]
```

### 5.3 コスト最適化の考え方

本システムは、利用頻度が日常的ではあるが高トラフィックではないため、サーバレスと相性が良い。

- API 受付は API Gateway + Lambda
- 永続化は DynamoDB
- 定期集計は EventBridge Scheduler + Lambda
- 小規模チームでは、初期段階の月額コストは比較的小さく抑えやすい

Cloudflare は静的 UI 配信や軽量 API 層、将来のエッジ最適化では有力だが、**Kotlin/JVM を主軸にする初期版では AWS Lambda を中核にする方が現実的**である。

---

## 6. Slackインターフェース設計

### 6.1 基本方針

記録の手間を最小化するため、以下を併用する。

- Slash コマンド
- Slack ショートカット
- 必要に応じてモーダル UI

### 6.2 入力例

```text
# 単一案件
/log PJT-A 120m 提案資料作成

# 社内業務
/log INT-MEETING 60m 週次会議

# 按分入力
/log split PJT-A 90m INT-TRAINING 30m 勉強会準備

# 当日確認
/report today

# 月次確認
/report month
```

### 6.3 入力設計上の注意

- description は省略可能にするかを決める
- プロジェクトコードと社内業務コードの命名規則を揃える
- 不正入力時は修正可能なエラーメッセージを返す
- 按分構文が複雑になる場合はモーダル入力を優先する

---

## 7. コーディングエージェント役割分担

### 7.1 推奨分担

| エージェント | 強み | 推奨担当 |
|---|---|---|
| **Junie** | IDE統合、局所実装、リファクタリング | requirements 初稿、ドメイン実装、テスト補修 |
| **Gemini Code Assist** | 技術調査、レビュー補助、IDE内補完 | plan 作成支援、依存調査、レビュー |
| **Claude Code** | 実装計画、横断修正、CLI 実行、タスク分解 | tasks 作成、リポジトリ横断実装、テスト実行 |

### 7.2 現実的な使い方

#### 1人開発の場合
- Claude Code を主担当にし、Junie を IDE 実装補助に使う
- Gemini Code Assist をレビュー補助に使う

#### IntelliJ 中心で進める場合
- Junie を主担当にし、Gemini で補完・レビュー
- Claude Code は大きめの差分やタスク分解時に使う

#### 仕様整理を重視する場合
- 人間が `requirements.md` と `acceptance/*.feature` を主導
- Claude / Gemini / Junie は設計補助と実装担当に回す

### 7.3 推奨ワークフロー

#### フェーズ0: constitution.md を作る

最低限、以下を明記する。

- 使用言語とライブラリ方針
- ドメイン層で許容する依存関係
- エラーハンドリング方針
- テスト方針
- 禁止事項

#### フェーズ1: requirements と acceptance を作る

- ユーザーストーリー
- 受け入れ条件
- 正常系・境界値・エラー系

#### フェーズ2: spec / plan / data-model を作る

- ドメインモデル
- API / Slack 入力仕様
- 永続化モデル
- MVP構成と将来拡張構成

#### フェーズ3: tasks を切る

- 1ユースケース単位で分解
- 並列可能なタスクを明示
- 仕様変更が必要なものは先に仕様へ戻す

#### フェーズ4: 実装と検証

- feature を先に置く
- ドメインテストを書く
- 実装する
- spec との差分があれば仕様へ戻す

---

## 8. 詳細実装方針

### 8.1 プロジェクト構成（ヘキサゴナルアーキテクチャ）

Kotlin の package base は `jp.goodenough.worklogplatform` とする。

```text
src/
├── domain/
│   ├── model/
│   │   ├── WorkRecord.kt
│   │   ├── Allocation.kt
│   │   ├── Project.kt
│   │   ├── InternalActivity.kt
│   │   └── Member.kt
│   ├── event/
│   ├── command/
│   └── error/
├── application/
│   ├── usecase/
│   │   ├── LogWorkUseCase.kt
│   │   ├── ConfirmWorkUseCase.kt
│   │   └── GenerateSummaryUseCase.kt
│   └── port/
├── infrastructure/
│   ├── dynamodb/
│   └── slack/
└── lambda/
```

### 8.2 実装原則

- ドメイン層は外部依存を持たない
- 配賦や集計ルールはドメインまたはアプリケーション層に置く
- Slack 依存は Anti-Corruption Layer に閉じ込める
- インフラ都合をドメインに漏らさない
- 集計は再計算可能な構造を保つ

### 8.3 テスト方針

- ドメインテストを最優先
- 受け入れシナリオに対応するアプリケーションテストを用意
- Slack パーサは入力境界値を重点的にテスト
- 集計ルールは仕様テストで固定する

---

## 9. 段階的実装ロードマップ

### Phase 0: 仕様固定
- [ ] `constitution.md` を作成
- [ ] `requirements.md` を作成
- [ ] `acceptance/*.feature` を作成
- [ ] `aggregation-rules.md` を作成

### Phase 1: MVP ドメイン実装
- [ ] `WorkRecord`, `Allocation`, `AllocationTarget` を実装
- [ ] 24時間超過チェックを実装
- [ ] 按分入力のドメインルールを実装
- [ ] ドメインテストを作成

### Phase 2: MVP アプリケーション実装
- [ ] `/log` を受け付ける
- [ ] `/report today`, `/report month` を実装
- [ ] DynamoDB への保存と基本集計を実装
- [ ] 訂正フローの最小版を実装

### Phase 3: UX 改善
- [ ] モーダル入力対応
- [ ] エラーメッセージ改善
- [ ] 記録し忘れへのフォロー導線

### Phase 4: 将来拡張
- [ ] Event Sourcing 導入可否を再評価
- [ ] Read Model 分離を検討
- [ ] チーム別レポート強化
- [ ] 自動入力補助を検討

---

## 10. 主要な設計判断とトレードオフ

### 10.1 Kotlinを主軸にする理由

- IntelliJ / Junie との相性がよい
- サーバレス実装で現実的な生産性がある
- DDD と型安全なモデル記述に向く
- 関数型スタイルも取り入れやすい

### 10.2 Event Sourcingを最初から入れない理由

- MVP段階では実装・運用の複雑度が上がる
- まずは記録・集計・訂正の業務価値を検証したい
- 後からイベント駆動へ拡張できるようにしておけば十分

### 10.3 Slackを主入力にする際の注意

- 入力が速い反面、曖昧な記録が増えやすい
- 按分や訂正はコマンドだけでは複雑になりやすい
- MVPではコマンド優先、複雑入力はモーダルで補うのが現実的

---

## 11. まとめ

本プロジェクトでは、**仕様を先に固め、その仕様を基準に AI を実装担当として使う**ことが成功の鍵になる。  
特に重要なのは、以下の順番を守ることである。

1. 業務要件と受け入れ仕様を定義する
2. 複数案件按分と社内業務を含むドメインモデルを固める
3. MVP最小構成で記録・集計を実現する
4. 必要性が見えた段階でイベント駆動や Read Model 分離へ拡張する

この順で進めれば、初期段階で過度に複雑化せず、将来拡張にも耐えられる業務トラッキングシステムを仕様駆動で育てていける。

---

## 付録A. そのまま使える CLAUDE.md 追記例

```markdown
## プロジェクト方針
- このプロジェクトは仕様駆動開発を採用する
- requirements.md / spec.md / acceptance/*.feature を実装の根拠とする
- 仕様にない推測実装は避け、必要なら TODO として明示する

## ドメイン原則
- 工数記録は案件または社内業務へ配賦される
- 1件の作業記録は複数配賦を持てる
- 1日の合計記録は24時間を超えてはならない
- 集計は再計算可能であること

## 実装原則
- ドメイン層は外部依存を持たない
- Slack依存は adapter 層に閉じ込める
- 型で表現できる制約は型で表現する
- 仕様変更が必要な場合はコードではなく先に docs を更新する
```

## 付録B. そのまま使えるレビュー依頼文

```text
このリポジトリは仕様駆動開発を採用しています。
以下を根拠にレビューしてください。
- docs/requirements.md
- docs/spec.md
- docs/acceptance/*.feature
- docs/aggregation-rules.md

観点:
1. 仕様との一致
2. 複数案件按分モデルへの適合
3. 24時間超過などの不変条件
4. Slack依存がドメインに漏れていないか
5. 集計が再計算可能な構造になっているか
```
