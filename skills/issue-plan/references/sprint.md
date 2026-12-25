# スプリント

スプリントは状態ではなく **milestone**(GitHub の機能)で表す。期間では区切らない。
区切りは開発の進み具合を見て、人間と対話して決める。

- 今のスプリント = 期日が最も近い open な milestone(期日なしは最後)。
  milestone の説明欄にゴールを1〜3行で書く
- ISSUE をスプリントに入れる = milestone を付ける(`gh issue edit <N> --milestone "<名前>"`)

## 区切りの対話

`/project-moderate sprint`、または `/project-moderate` で区切りの提案(queue.sh の `sprint-end`)に人間が乗ったとき。
**1回の対話で、次の3つを順にやる。** 各段で人間の了承を取ってから次へ進む。

### 1. 振り返り

材料を集めて見せる:

- 終わったもの(close された ISSUE、マージされた PR)と、終わらなかったもの
- 却下の理由の集計(却下された PR とその理由。同じ理由が続いていれば評価観点や手順の見直しを提案する)
- 途中で足した ISSUE と、その振り分けが妥当だったか
- Wiki の古い記述(参照先のファイルや関数がもう無い、矛盾する)を直す(`$I/references/wiki.md`「整理」)
- コードの定期点検を回し、起票したものを一覧に加える(`references/tidy.md`)

人間と話して、うまくいったこと・変えることを決める。終わらなかった ISSUE は次へ持ち越すか
Backlog に戻すかを聞く。milestone を閉じる(`gh api -X PATCH repos/{owner}/{repo}/milestones/<番号> -f state=closed`)。

### 2. 全体像の確認

Roadmap と照らして、今のフェーズ・テーマの順序・やらないことを変える必要があるかを聞く。
あれば `references/roadmap.md` の見直しの手順で直す。無ければ「変更なし」で進む。

### 3. 次の計画

1. ゴールを決める(1〜3行)。Roadmap の次のテーマと、振り返りで出たことから案を出す
2. Backlog とエピックのサブ ISSUE から候補を出す。点検(tidy)で起票したものからは
   1〜2件まで。ゴールに要るのに ISSUE が無ければ起票する
3. 人間と話して入れるものを決める。量は前回の実績を目安にする
4. milestone を作り(`gh api repos/{owner}/{repo}/milestones -f title=<名前> -f description=<ゴール>`)、
   選んだ ISSUE に付けて `set-status.sh <N> needs-refine`
5. Wiki の `Sprints` に追記する

### Sprints ページ

```markdown
## <スプリント名>(YYYY-MM-DD 〜 YYYY-MM-DD)
- ゴール: ...
- 結果: 達成 / 一部 / 未達(一言)
- 終わったもの: #12 #13 …(フル URL)
- 却下: #14(理由)
- 途中で足したもの: #15(理由)
- 変えること: ...
```

新しいスプリントを上に書く。
