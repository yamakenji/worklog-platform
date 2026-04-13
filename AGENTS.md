# Worklog Platform — Agent Rules

## プロジェクト概要
ITコンサルタント向け業務トラッキングシステム。Slack または簡易 UI から作業を記録し、案件別・社内業務別・メンバー別の工数を日次／月次で集計する。

## 仕様駆動開発の原則
- このプロジェクトは **仕様駆動開発（SDD）** を採用する
- `docs/requirements.md` / `docs/spec.md` / `docs/acceptance/*.feature` を実装の根拠とする
- **仕様にない推測実装は行わない**。必要なら `// TODO(仕様): ` として明示する
- 仕様変更が必要な場合は、コードより先に `docs/` を更新する

## ドメイン原則
- 工数記録は案件 (`Project`) または社内業務 (`InternalActivity`) へ配賦される
- 1 件の `WorkRecord` は 1 つ以上の `Allocation` を持てる（按分対応）
- 1 日の合計記録時間は **24 時間（1440 分）を超えてはならない**
- 配賦合計時間は `WorkRecord` の総時間と一致しなければならない
- 集計は再計算可能な構造を保つこと

## 実装原則
- ドメイン層 (`domain/`) は外部依存を持たない
- Slack 依存は `infrastructure/slack/` の adapter 層に閉じ込める
- 型で表現できる制約（`DurationMinutes`, `NonEmptyList` など）は型で強制する
- エラーは `sealed interface` または `Result` 型で表現し、例外を使わない

## 技術スタック
- 言語: Kotlin (JVM 21+)
- ビルド: Gradle (Kotlin DSL)
- ランタイム: AWS Lambda
- DB: DynamoDB
- テスト: JUnit 5 + Kotest
- パッケージ: `jp.goodenough.worklogplatform`

## ドキュメント構成
```
constitution.md         # 非交渉原則（最優先）
docs/
  requirements.md       # 業務要件
  spec.md               # システム仕様
  plan.md               # 実装方針・アーキテクチャ
  data-model.md         # データモデル
  aggregation-rules.md  # 集計ルール
  tasks.md              # タスク一覧
  acceptance/           # 受け入れシナリオ（Gherkin）
  adr/                  # 設計判断記録
```

## コーディング規約
- `constitution.md` の禁止事項を必ず確認してから実装する
- ADR (`docs/adr/`) を参照し、過去の設計判断に反する変更を行わない
- テストは `docs/acceptance/*.feature` のシナリオに対応させる
