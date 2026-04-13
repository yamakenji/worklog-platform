Feature: 月次工数集計を確認する

  Background:
    Given メンバー "Kenji" が登録されている
    And 案件 "PJT-A" が登録されており、"Kenji" が所属している
    And 案件 "PJT-B" が登録されており、"Kenji" が所属している
    And 社内業務 "INT-MEETING" が登録されている
    And 現在は 2026年4月 である

  Scenario: 当月の案件別集計を確認する
    Given "Kenji" が 2026-04-01 に "PJT-A" へ 120 分を記録している
    And "Kenji" が 2026-04-02 に "PJT-A" へ 90 分を記録している
    And "Kenji" が 2026-04-02 に "PJT-B" へ 60 分を記録している
    When Slackで "/report month" と投稿する
    Then 案件 "PJT-A" の合計が 210 分と表示される
    And 案件 "PJT-B" の合計が 60 分と表示される
    And 当月の総合計が 270 分と表示される

  Scenario: 記録が0件の月に集計を確認する
    Given "Kenji" の当月の記録が 0 件である
    When Slackで "/report month" と投稿する
    Then 記録なしのメッセージが返る

  Scenario: 前月の記録は当月集計に含まれない
    Given "Kenji" が 2026-03-31 に "PJT-A" へ 120 分を記録している
    And "Kenji" が 2026-04-01 に "PJT-A" へ 90 分を記録している
    When Slackで "/report month" と投稿する
    Then 案件 "PJT-A" の合計が 90 分と表示される

  Scenario: 按分を含む月次集計
    Given "Kenji" が 2026-04-10 に "PJT-A" へ 90 分、"PJT-B" へ 30 分の按分記録をしている
    When Slackで "/report month" と投稿する
    Then 案件 "PJT-A" の合計が 90 分と表示される
    And 案件 "PJT-B" の合計が 30 分と表示される

  Scenario: 社内業務を含む月次集計
    Given "Kenji" が 2026-04-05 に "PJT-A" へ 120 分を記録している
    And "Kenji" が 2026-04-05 に "INT-MEETING" へ 60 分を記録している
    When Slackで "/report month" と投稿する
    Then 案件 "PJT-A" の合計が 120 分と表示される
    And 社内業務 "INT-MEETING" の合計が 60 分と表示される

  Scenario: 当日の記録を確認する（/report today）
    Given "Kenji" が本日 "PJT-A" へ 120 分を記録している
    And "Kenji" が本日 "INT-MEETING" へ 60 分を記録している
    When Slackで "/report today" と投稿する
    Then 案件 "PJT-A" の今日の時間が 120 分と表示される
    And 社内業務 "INT-MEETING" の今日の時間が 60 分と表示される
    And 本日の総合計が 180 分と表示される
