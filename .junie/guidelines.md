# Junie Guidelines — Worklog Platform

## このプロジェクトの概要
ITコンサルタント向け工数管理システム。Kotlin / AWS Lambda / DynamoDB で実装する。

## 仕様駆動開発の原則
- 実装の根拠は `docs/requirements.md`, `docs/spec.md`, `docs/acceptance/*.feature`
- 仕様に記載のない機能を推測で実装しない
- 仕様変更が必要な場合はコードより先に `docs/` を更新する

## ドメイン原則（constitution.md より）
- ドメイン層 (`src/domain/`) は外部依存を持たない
- 1 件の WorkRecord は 1 つ以上の Allocation を持つ
- 配賦合計時間 = WorkRecord 総時間（コンパイル時または init で保証）
- 1 日の合計は 1440 分以下
- エラーは sealed interface / Result 型で表現

## テスト方針
- ドメインテストを最優先で書く
- テストフレームワーク: JUnit 5 + Kotest
- `docs/acceptance/*.feature` のシナリオに対応したテストを作成する

## パッケージ構成
```
jp.goodenough.worklogplatform
  .domain.model     # Value Object, Entity
  .domain.error     # DomainError sealed interface
  .application.usecase
  .application.port
  .infrastructure.dynamodb
  .infrastructure.slack
  .lambda
```

## 禁止事項
- ドメイン層への Slack / DynamoDB の依存を持ち込まない
- 仕様に記載のない振る舞いを追加しない
- テストなしでドメインロジックを実装しない
