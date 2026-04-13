Feature: Slack投稿から工数を記録する

  Background:
    Given メンバー "Kenji" が登録されている
    And 案件 "PJT-A" が登録されており、"Kenji" が所属している
    And 社内業務 "INT-MEETING" が登録されている

  Scenario: 1案件に対して作業を記録する
    When Slackで "/log PJT-A 120m 提案資料作成" と投稿する
    Then 工数記録が作成される
    And 案件 "PJT-A" に 120 分が配賦される
    And Slackに "記録しました" を含む完了メッセージが返る

  Scenario: 社内業務に対して作業を記録する
    When Slackで "/log INT-MEETING 60m 週次会議" と投稿する
    Then 工数記録が作成される
    And 社内業務 "INT-MEETING" に 60 分が配賦される

  Scenario: 説明なしで記録する
    When Slackで "/log PJT-A 90m" と投稿する
    Then 工数記録が作成される
    And 案件 "PJT-A" に 90 分が配賦される

  Scenario: 存在しない案件コードを指定する
    When Slackで "/log PJT-UNKNOWN 120m 作業" と投稿する
    Then 工数記録は作成されない
    And Slackにエラーメッセージが返る
    And エラーメッセージに "PJT-UNKNOWN" が含まれる

  Scenario: 当日の合計が24時間を超える場合
    Given "Kenji" の当日の記録がすでに 1380 分ある
    When Slackで "/log PJT-A 90m 追加作業" と投稿する
    Then 工数記録は作成されない
    And Slackに 24 時間超過のエラーメッセージが返る

  Scenario: ちょうど24時間に達する場合（境界値）
    Given "Kenji" の当日の記録がすでに 1380 分ある
    When Slackで "/log PJT-A 60m 追加作業" と投稿する
    Then 工数記録が作成される
    And 案件 "PJT-A" に 60 分が配賦される

  Scenario: 不正な入力形式の場合
    When Slackで "/log" と投稿する
    Then 工数記録は作成されない
    And Slackに入力形式のエラーメッセージが返る

  Scenario: 所属していない案件に記録しようとする
    Given 案件 "PJT-B" が登録されているが "Kenji" は所属していない
    When Slackで "/log PJT-B 60m 作業" と投稿する
    Then 工数記録は作成されない
    And Slackにエラーメッセージが返る
