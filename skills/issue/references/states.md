# ISSUE の状態

状態は `status:*` ラベル1つで表す。名前は「誰の番か」がわかるように「〇〇待ち」にしている。
変更は必ず `sh $S/set-status.sh <N> <状態>`。

| 状態 | ラベル | 誰の番 | 次に進める人 |
|---|---|---|---|
| Backlog | `status:backlog` | まだ誰でもない | 次の計画で選ぶ(`references/sprint.md`) |
| 調査待ち | `status:needs-refine` | Claude | refine(`references/refine.md`) |
| 判断待ち | `status:needs-decision` | あなた | 案を選ぶ |
| 承認待ち | `status:needs-approval` | あなた | 方針を承認する |
| 実装待ち | `status:ready` | Claude | implement(`references/implement/README.md`) |
| マージ待ち | `status:needs-merge` | あなた | PR をマージする |
| 修正待ち | `status:needs-fix` | Claude | implement(却下理由を直す) |

マージで ISSUE が close されたら終わり。レビュー待ちの状態は無い(評価は implement の中で行う)。

## 遷移

```
起票 → Backlog --計画で選ぶ--> 調査待ち
調査待ち --refine--> 判断待ち(未決事項あり)/ 承認待ち(なし)/ close(やらない)
判断待ち --あなたが選ぶ--> 調査待ち(refine が反映して承認待ちへ)
承認待ち --あなたが承認--> 実装待ち
承認待ち --あなたが直しを求める--> 調査待ち
実装待ち --implement--> マージ待ち(PR と評価結果つき)
実装待ち / 修正待ち --implement が方針どおりでは無理と判断--> 調査待ち
マージ待ち --あなたがマージ--> close
マージ待ち --あなたが却下--> 修正待ち / 調査待ち / close・Backlog(下の「却下」)
修正待ち --implement--> マージ待ち
```

## 返事を受けたとき

`/issue` の対話で受けた返事も、GitHub に人間が書いた返事(queue.sh の `reply`)も同じに扱う。
GitHub の返事は、Bot の最後の発言より後の人間のコメントを ISSUE と PR の両方から読む。

| 今の状態 | 返事の中身 | すること |
|---|---|---|
| 判断待ち | 案を選んだ | `references/refine.md`「回答の反映」 |
| 判断待ち | 選んでいない・読み取れない | 何が足りないかを返信し、判断待ちのまま |
| 承認待ち | 承認(「OK」「進めて」など、はっきり承認とわかるもの) | `set-status.sh <N> ready` |
| 承認待ち | 直してほしい点がある | 指摘を本文に書き写し、`set-status.sh <N> needs-refine` |
| マージ待ち | 却下・直してほしい点 | 下の「却下」 |
| マージ待ち | 質問だけ | 答えを返信し、マージ待ちのまま |

承認か迷う返事は承認とみなさない。何を確かめたいかを返信して、承認待ちのままにする。

## 却下(マージ待ちで人間が受け入れなかったとき)

理由で行き先を分ける。却下理由は ISSUE にそのまま書き写し、`references/sprint.md` の
振り返りで集計する。

| 理由 | 行き先 | 補足 |
|---|---|---|
| 実装が直せば済む(バグ、読みにくさ、テスト不足) | 修正待ち | 理由を ISSUE の「評価観点」に1行足す(次の評価で必ず見る) |
| 方針がそもそも違う | 調査待ち | refine が方針から見直し、承認を通し直す |
| もう要らない・今じゃない | close(`--reason "not planned"`)か Backlog | 人間がどちらか言わなければ聞く |

PR は、修正待ちならそのまま使い、調査待ち・close・Backlog なら閉じる(ブランチは残す)。

## flow:running と flow:check

- `flow:running`: Claude が作業を始めるときに付け、終わったら外す。付いているものに別の作業を起動しない
- `flow:check`: Claude が自力で進められなくなったとき(同じ失敗の繰り返し、前回の作業が
  途中で止まった、状態が想定と違う)に付けて、何が起きたかをコメントする。
  付いている間は `/issue run` が手を出さない。外すのは人間(`/issue` で「見た」と言えば Claude が外す)
