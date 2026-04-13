Feature: 1件の作業を複数案件に按分して記録する

  Background:
    Given メンバー "Kenji" が登録されている
    And 案件 "PJT-A" が登録されており、"Kenji" が所属している
    And 案件 "PJT-B" が登録されており、"Kenji" が所属している
    And 社内業務 "INT-TRAINING" が登録されている

  Scenario: 2案件に按分して記録する
    When Slackで "/log split PJT-A 90m PJT-B 30m 顧客打合せ準備" と投稿する
    Then 工数記録が作成される
    And 案件 "PJT-A" に 90 分が配賦される
    And 案件 "PJT-B" に 30 分が配賦される
    And 工数記録の総時間は 120 分である

  Scenario: 案件と社内業務に按分して記録する
    When Slackで "/log split PJT-A 60m INT-TRAINING 60m 勉強会" と投稿する
    Then 工数記録が作成される
    And 案件 "PJT-A" に 60 分が配賦される
    And 社内業務 "INT-TRAINING" に 60 分が配賦される

  Scenario: 3ターゲットに按分して記録する
    When Slackで "/log split PJT-A 60m PJT-B 30m INT-TRAINING 30m ミーティング" と投稿する
    Then 工数記録が作成される
    And 案件 "PJT-A" に 60 分が配賦される
    And 案件 "PJT-B" に 30 分が配賦される
    And 社内業務 "INT-TRAINING" に 30 分が配賦される

  Scenario: 按分で存在しない案件を指定する
    When Slackで "/log split PJT-A 90m PJT-UNKNOWN 30m 作業" と投稿する
    Then 工数記録は作成されない
    And Slackにエラーメッセージが返る

  Scenario: 按分の合計と総時間が指定されていない（単純な split フォーマット）
    # split コマンドでは各 Allocation の合計が WorkRecord の totalMinutes になる
    When Slackで "/log split PJT-A 60m PJT-B 60m" と投稿する
    Then 工数記録が作成される
    And 工数記録の総時間は 120 分である

  Scenario: 24時間超過になる按分を記録しようとする
    Given "Kenji" の当日の記録がすでに 1380 分ある
    When Slackで "/log split PJT-A 60m PJT-B 60m 追加作業" と投稿する
    Then 工数記録は作成されない
    And Slackに 24 時間超過のエラーメッセージが返る

  Scenario: 最大按分数（5件）を超える場合
    When Slackで "/log split PJT-A 30m PJT-B 30m INT-TRAINING 30m PJT-A 30m PJT-B 30m PJT-A 30m" と投稿する
    Then 工数記録は作成されない
    And Slackに按分数超過のエラーメッセージが返る
