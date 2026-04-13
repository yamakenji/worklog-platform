# Data Model — Worklog Platform

> **ステータス**: 草稿（要レビュー）  
> **関連文書**: `docs/spec.md`, `docs/plan.md`

---

## 1. ドメインモデル

### 1.1 主要エンティティ

```
Member
  └─ WorkRecord (1..*)
        └─ Allocation (1..*)
               └─ AllocationTarget: Project | InternalActivity
```

### 1.2 Value Objects

| 型 | 説明 | 制約 |
|---|---|---|
| `MemberId` | メンバー識別子 | 非空文字列 |
| `WorkRecordId` | 工数記録識別子 | UUID |
| `ProjectId` | 案件識別子 | 非空文字列 |
| `InternalActivityId` | 社内業務識別子 | 非空文字列 |
| `DurationMinutes` | 時間（分） | 1 以上 1440 以下 |

### 1.3 Kotlin ドメインモデル

```kotlin
@JvmInline value class MemberId(val value: String)
@JvmInline value class ProjectId(val value: String)
@JvmInline value class InternalActivityId(val value: String)
@JvmInline value class WorkRecordId(val value: String)

@JvmInline value class DurationMinutes(val value: Int) {
    init { require(value in 1..1440) { "DurationMinutes must be 1..1440" } }
}

sealed interface AllocationTarget {
    @JvmInline value class Project(val id: ProjectId) : AllocationTarget
    @JvmInline value class InternalActivity(val id: InternalActivityId) : AllocationTarget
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
    val allocations: List<Allocation>,  // 1 件以上であることをユースケース層で保証
    val status: Status,
    val createdAt: Instant,
    val updatedAt: Instant
) {
    enum class Status { DRAFT, CONFIRMED, CORRECTED }

    init {
        require(allocations.isNotEmpty()) { "WorkRecord must have at least one Allocation" }
        require(allocations.sumOf { it.minutes.value } == totalMinutes.value) {
            "Sum of allocation minutes must equal totalMinutes"
        }
    }
}

data class Member(
    val id: MemberId,
    val name: String,
    val projectIds: Set<ProjectId>
)

data class Project(
    val id: ProjectId,
    val code: String,
    val name: String,
    val isActive: Boolean
)

data class InternalActivity(
    val id: InternalActivityId,
    val code: String,
    val name: String
)
```

---

## 2. DynamoDB テーブル設計

### 2.1 テーブル名: `worklog-platform`

シングルテーブル設計。すべてのエンティティを 1 テーブルで管理する。

### 2.2 アクセスパターン

| パターン | クエリ方法 |
|---|---|
| WorkRecord を ID で取得 | PK: `WR#<workRecordId>` |
| メンバーの日付別 WorkRecord 一覧 | GSI-1: PK `MEMBER#<memberId>`, SK `DATE#<date>` |
| メンバーの月別 WorkRecord 一覧 | GSI-1: PK `MEMBER#<memberId>`, SK begins_with `DATE#<YYYY-MM>` |
| Project を ID で取得 | PK: `PROJECT#<projectId>` |
| Member を ID で取得 | PK: `MEMBER#<memberId>` |
| InternalActivity を ID で取得 | PK: `INTACTIVITY#<id>` |

### 2.3 アイテム設計（抜粋）

#### WorkRecord アイテム

| 属性 | 値例 | 説明 |
|---|---|---|
| PK | `WR#<uuid>` | ハッシュキー |
| SK | `WR#<uuid>` | ソートキー（自己参照） |
| GSI1PK | `MEMBER#kenji` | GSI-1 ハッシュキー |
| GSI1SK | `DATE#2026-04-13` | GSI-1 ソートキー |
| memberId | `kenji` | |
| workDate | `2026-04-13` | ISO 8601 |
| totalMinutes | `120` | |
| allocations | `[{"target":"PROJECT#pjt-a","minutes":90}, ...]` | **DynamoDB Map 型**（List of Map） |
| status | `CONFIRMED` | |
| createdAt | `2026-04-13T09:00:00Z` | |

#### SummaryView

**MVP では SummaryView テーブルを持たない。** `/report` リクエスト時に WorkRecord を GSI-1 で取得し、アプリケーション層で都度合算する（On-demand 再計算方式）。

- 1 メンバーの月次記録は最大でも数十〜100 件程度であり、都度再計算で十分な応答速度が得られる
- パフォーマンス問題が実際に発生した場合は Write-through 方式（`/log` 時に SummaryView を同時更新）へ移行する

### 2.4 GSI 定義

| GSI 名 | PK | SK | 用途 |
|---|---|---|---|
| GSI-1 (MemberDateIndex) | `GSI1PK` | `GSI1SK` | メンバー別・日付範囲検索 |

---

## 3. 未決定事項

- [ ] Project / InternalActivity の一覧取得パターン（全件スキャン可否）
