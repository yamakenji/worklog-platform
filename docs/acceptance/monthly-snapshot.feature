Feature: 月次工数をスナップショットとして保存する

  Background:
    Given メンバー "Kenji" が登録されている
    And 案件 "PJT-A" が登録されており、"Kenji" が所属している
    And 社内業務 "INT-MEETING" が登録されている
    And 現在は 2026年4月 である

  Scenario: 当月の集計をスナップショットとして保存する
    Given "Kenji" が 2026-04-01 に "PJT-A" へ 120 分を記録している
    And "Kenji" が 2026-04-02 に "INT-MEETING" へ 60 分を記録している
    When Slackで "/report month --save" と投稿する
    Then MonthlySnapshot が保存される
    And スナップショットの対象月は "2026-04" である
    And スナップショットの totalMinutes は 180 である
    And スナップショットの breakdown に "PJT-A" : 120 分が含まれる
    And スナップショットの breakdown に "INT-MEETING" : 60 分が含まれる
    And Slackに保存完了メッセージと集計サマリーが返る

  Scenario: スナップショットを上書き保存する
    Given "Kenji" の 2026-04 のスナップショットがすでに存在する
    And "Kenji" が 2026-04-03 に "PJT-A" へ 60 分を追加記録した
    When Slackで "/report month --save" と投稿する
    Then MonthlySnapshot が上書き保存される
    And スナップショットの savedAt が更新されている
    And スナップショットの totalMinutes は上書き前より大きい

  Scenario: 記録が0件の月にスナップショットを保存しようとする
    Given "Kenji" の当月の記録が 0 件である
    When Slackで "/report month --save" と投稿する
    Then MonthlySnapshot は保存されない
    And Slackに記録なしのエラーメッセージが返る

  Scenario: スナップショット保存後も WorkRecord の遡及修正が可能
    Given "Kenji" の 2026-04 のスナップショットがすでに存在する
    And スナップショットの totalMinutes は 180 である
    When "Kenji" が 2026-04-01 の "PJT-A" の記録を 120 分から 90 分に修正する
    Then WorkRecord の修正は成功する
    And "/report month" の再計算結果は 150 分になる
    And スナップショットの totalMinutes は変わらず 180 分のままである

  Scenario: スナップショット保存はメンバー月ごとに1件のみ保持する
    Given "Kenji" の 2026-04 のスナップショットがすでに存在し savedAt は "2026-04-25" である
    When Slackで "/report month --save" と投稿する
    Then MonthlySnapshot が上書き保存される
    And "2026-04" のスナップショットは 1 件のみ存在する
    And savedAt が更新されている
