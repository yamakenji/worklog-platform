# ADR-001: ランタイムの選定

- **日付**: 2026-04-13
- **ステータス**: 採択
- **決定者**: TODO: 担当者名を記入

---

## コンテキスト

Worklog Platform の MVP バックエンドを実装するにあたり、ランタイム・デプロイ形式を決定する必要がある。

考慮した選択肢：

1. **AWS Lambda (Kotlin/JVM)** — サーバレス、従量課金、Slack Bolt Java SDK が利用可能
2. **AWS Lambda (GraalVM Native)** — Cold Start 改善、ただしビルド複雑度が上がる
3. **Fargate/ECS (Kotlin)** — 常時起動、Cold Start なし、コストは高め
4. **Cloudflare Workers (Kotlin/Wasm)** — エッジ実行、ただし Kotlin/JVM エコシステムとの相性が未成熟

---

## 決定

**AWS Lambda (Kotlin/JVM 21)** を採用する。

---

## 理由

- 利用頻度が日常的だが高トラフィックではなく、サーバレスのコスト面が有利
- Slack Bolt for Java が Kotlin から利用可能で、スラッシュコマンド実装が容易
- DynamoDB との組み合わせで AWS エコシステムを統一できる
- IntelliJ / Junie / JVM エコシステムとの相性が良い
- Cold Start は MVP 段階では許容範囲（Slack のレスポンスタイムアウト 3 秒に注意）

---

## トレードオフ

| 項目 | 内容 |
|---|---|
| Cold Start | JVM の Cold Start は 1〜3 秒程度。Slack の 3 秒タイムアウトに引っかかる可能性あり |
| 対策 | Lambda の Provisioned Concurrency または SnapStart (Java 21) で軽減 |
| GraalVM | 将来的に Cold Start 問題が深刻化した場合に検討 |

---

## 未決定事項

- [ ] Lambda の Cold Start 対策（SnapStart を MVP から有効にするか）
- [ ] Slack への即時応答は acknowledgement + 非同期処理に分離するか
