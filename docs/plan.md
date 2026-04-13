# Implementation Plan — Worklog Platform

> **ステータス**: 草稿（要レビュー）  
> **関連文書**: `docs/spec.md`, `docs/adr/`

---

## 1. 技術スタック

| 分類 | 採用技術 | 理由 |
|---|---|---|
| 言語 | Kotlin (JVM 21+) | 型安全な DDD、IntelliJ / Junie との相性 |
| ビルド | Gradle (Kotlin DSL) | Kotlin エコシステム標準 |
| ランタイム | AWS Lambda | サーバレス、低コスト、スケールアウト不要 |
| DB | Amazon DynamoDB | サーバレスと相性が良い、スキーマ柔軟性 |
| 集計スケジューラ | Amazon EventBridge Scheduler | 月次・日次集計の定期実行 |
| Slack 連携 | Slack Bolt for Java (Kotlin) | 公式 SDK、スラッシュコマンド対応 |
| テスト | JUnit 5 + Kotest | Kotlin 向け表現力の高いテスト DSL |
| IaC | AWS SAM または CDK | TODO: ADR で決定する |

---

## 2. アーキテクチャ方針

ヘキサゴナルアーキテクチャ（Ports & Adapters）を採用する。

```
[Slack] ──▶ [API Gateway] ──▶ [Lambda: SlackHandler]
                                      │
                              [Application Layer]
                              (UseCase / Port)
                                      │
                    ┌─────────────────┴────────────────┐
                    ▼                                  ▼
            [Lambda: Domain]              [DynamoDB Adapter]
                                                  │
                                          [DynamoDB Tables]
                                                  │
                                    [EventBridge Scheduler]
                                                  │
                                    [Lambda: SummaryRecalc]
```

---

## 3. レイヤー構成

### 3.1 ディレクトリ構成

```
src/
├── domain/
│   ├── model/          # WorkRecord, Allocation, Project, Member など
│   ├── event/          # ドメインイベント（将来拡張）
│   ├── command/        # コマンドオブジェクト
│   └── error/          # ドメインエラー sealed interface
├── application/
│   ├── usecase/        # LogWorkUseCase, ReportUseCase など
│   └── port/           # WorkRecordRepository, ProjectRepository など
├── infrastructure/
│   ├── dynamodb/       # DynamoDB アダプタ実装
│   └── slack/          # Slack ACL / パーサ
└── lambda/             # Lambda ハンドラ（エントリポイント）
```

### 3.2 依存方向

```
lambda → infrastructure → application → domain
                     ↑                       ↑
              (port の実装)          (port の定義)
```

---

## 4. DynamoDB テーブル設計方針

シングルテーブル設計を採用する。詳細は `docs/data-model.md` を参照。

- PK / SK の命名規則: `{EntityType}#{Id}`
- GSI で案件別・メンバー別アクセスパターンをサポートする
- 集計は `SummaryView` アイテムに都度上書きで管理する（MVP）

---

## 5. エラーハンドリング方針

- ドメインエラーは `sealed interface DomainError` で定義する
- アプリケーション層は `Result<T, DomainError>` を返す
- Lambda ハンドラは `DomainError` を Slack メッセージに変換する
- 予期しない例外は Lambda レベルでキャッチし、汎用エラーメッセージを Slack に返す

---

## 6. デプロイ戦略（MVP）

- CI/CD: GitHub Actions
- デプロイ: SAM deploy または CDK deploy（ADR で決定）
- 環境: dev / prod の 2 環境
- Secrets: AWS Secrets Manager で Slack トークンを管理

---

## 7. TODO（未決定事項）

- [ ] IaC: AWS SAM vs CDK の選定（→ `docs/adr/ADR-003` で決定）
- [ ] Slack Bot の認証方式（Socket Mode vs HTTP）
- [ ] DynamoDB の GSI 設計詳細（→ `docs/data-model.md` で詳述）
- [ ] Lambda の Cold Start 対策（Snapstart / GraalVM）
