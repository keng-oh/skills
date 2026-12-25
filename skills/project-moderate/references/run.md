# /project-moderate run(自動で進める)

ユーザーは不在の前提。`/loop /project-moderate run` で定期実行される。
**この手順は振り分け役。** 自分で調査・実装しない。ISSUE ごとにエージェントを起動する。

## 1. 一覧する

`sh $S/queue.sh`。種別は `scripts/queue.sh` の冒頭のとおり。
Claude が進めるもの(`reply` / `fix` / `implement` / `refine`)が無ければ
「対象なし」と1行で報告して終わる(空の回を短く済ませる)。

## 2. 起動するものを決める

- 並列数の上限は 3(引数 `--max <数>` で変える)。このセッションで起動してまだ終わっていない
  エージェントの数を差し引く
- 順: `reply` → `fix` → `implement` → `refine`(人間を待たせているもの、完了に近いもの順)。
  同じ種別内は queue.sh の並び(優先度順)
- `running` のうち、このセッションで起動していないものは前回の残り。
  `flow:running` を外して `flow:check` を付け、「前回の作業が途中で止まった」とコメントする

## 3. 起動する

ISSUE ごとに先に `gh issue edit <N> --add-label flow:running` してから、`Agent` で起動する。

| 種別 | やらせること | model |
|---|---|---|
| `reply` | `references/states.md`「返事を受けたとき」に従う | opus |
| `refine` | `issue-refine` スキル | opus |
| `implement` / `fix` | `issue-implement` スキル | sonnet |

エージェントはこの会話の文脈を持たない。プロンプトに次をすべて含める
(`<skills>` は `$SKILL` の親ディレクトリの絶対パス):

```text
<リポジトリの絶対パス> のリポジトリで ISSUE #<N> を処理する。
Skill ツールで <issue-refine|issue-implement> を引数 <N> で呼び、その手順に従う。
Skill ツールで呼べなければ <skills>/<スキル名>/SKILL.md を読み、文中の ${CLAUDE_SKILL_DIR} を
<skills>/<スキル名> に読み替えて従う。
(reply のときは: <skills>/project-moderate/references/conventions.md と
<skills>/project-moderate/references/states.md の「返事を受けたとき」を読んで従う。スクリプトは <skills>/project-moderate/scripts)

自動実行中なので次を守る:
- ユーザーは不在。AskUserQuestion は使わない。人間の判断が要るときは手順書どおり
  ISSUE に書いて、判断待ち・承認待ちなどの状態にして止まる
- 承認・マージ・却下を代わりに決めない
- EnterWorktree は使わない。worktree を作ったら、以降の Bash はその絶対パスに cd してから
  実行し、ファイルは絶対パスで編集する(ほかの ISSUE と並列で動いている)
- flow:running には触れない(起動側が外す)
- 最終報告に変更報告の表を含める。止まったならその理由も書く
```

## 4. 終わったエージェントの後始末

完了の通知を受けたら(失敗・中断でも):

1. `gh issue edit <N> --remove-label flow:running`
2. 状態が進んだか確かめる(`gh issue view <N> --json labels,state`)。
   進んでいなければ `flow:check` を付け、何が起きたかを ISSUE にコメントする

## 5. 報告

前回から変化が無ければ「変化なし」の1行。あれば:

- 起動したもの・終わったもの(変更報告の表をつなげる)
- あなたの番の件数(判断待ち・承認待ち・マージ待ち・見てほしいもの)。
  詳しくは `/project-moderate` で見られると添える
- スプリントで途中に足したもの(`references/conventions.md`「途中で見つけた課題」)
- `sprint-end` が出ていれば「区切りの対話を始められます(`/project-moderate sprint`)」

通知は送らない。人間は `/project-moderate` を開いたときに見る。
