---
name: project-moderate
description: GitHub ISSUE を軸にした開発の入口。ロードマップ、スプリントの計画と区切り、起票、調査と方針、実装(テストを先に書いてレビューし、実装・多観点の評価を並列で回す)、PR までを1つのコマンドで扱う。今の状態から次の一手を Claude が判断し、工程ごとのスキル(issue-refine / issue-implement / issue-plan)を呼ぶので、人間はどのスキルを呼ぶか考えなくてよい。`/project-moderate` で「あなたの番」を確認、`/project-moderate run` で自動で進める(`/loop /project-moderate run` で定期実行)。
disable-model-invocation: true
argument-hint: "[run | <ISSUE番号> | setup | roadmap | sprint | tidy | 起票したい内容]"
---

# project-moderate

GitHub ISSUE を軸に開発を進める。人間の入口はこのコマンドだけ。
Claude は状態を読んで次の一手を決め、工程のスキルを呼ぶか、手順書(`references/`)を読んで実行する。

| 工程のスキル | 担当 |
|---|---|
| `issue-refine` | 調査待ち → 判断待ち・承認待ち。判断待ちへの回答の反映 |
| `issue-implement` | 実装待ち・修正待ち → マージ待ち(テストの先行とレビュー、並列の評価、PR) |
| `issue-plan` | ロードマップ、スプリントの区切りの対話、コードの定期点検 |

工程のスキルは `Skill` ツールで、ISSUE 番号などを引数にして呼ぶ。どれも単独でも動き、
自分で ISSUE の状態を確かめる。このスキルと同じ skills ディレクトリに入っている前提で、
共通のスクリプトと規約(`scripts/`、`references/conventions.md`)はこのスキルにだけ置く。

- スキルのディレクトリ: `${CLAUDE_SKILL_DIR}`(以下 `$SKILL`)
- スクリプト: `S=${CLAUDE_SKILL_DIR}/scripts`。すべて対象リポジトリの中で `sh $S/<名前>.sh` で実行する
- 最初に `references/conventions.md` を読み、`sh $S/check.sh` を実行する。
  NG があれば直さずに止まり、`/project-moderate setup` を案内する(引数が `setup` のときを除く)

## 引数で振り分ける

| 引数 | やること | 読む手順書 |
|---|---|---|
| なし | **あなたの番**を一覧し、上から一緒に片付ける | 下の「あなたの番」、`references/states.md` |
| `run` | Claude が進められるものを自動で進める(ユーザー不在の前提) | `references/run.md` |
| `<ISSUE番号>` | その ISSUE の状態を読み、今やるべきことをする(調査待ち → `issue-refine`、実装待ち・修正待ち → `issue-implement`、あなたの番 → その場で一緒に決める) | `references/states.md` |
| `setup` | 前提の確認と初期化、旧 issue-flow からの移行 | `references/setup.md` |
| `roadmap` / `sprint` / `tidy` | 全体像、区切りの対話、コードの点検 | `issue-plan` を同じ引数で呼ぶ |
| それ以外の文 | 内容から判断する。要望・バグ・思いつきなら起票(`references/conventions.md`「起票」)、計画や方針の話なら `issue-plan` | — |

迷ったら「なし」と同じに扱い、今の状況を見せてから聞く。

## あなたの番

`sh $S/queue.sh` を実行し、人間が関わるものを次の順に見せる。
各項目は、その場で決められるだけの材料を添える(リンクだけで終わらせない)。

1. **区切りの提案**(`sprint-end`): 今のスプリントで Claude が進められるものが無い。
   残っている ISSUE と、区切りの対話を始めるかを聞く。始めるなら `issue-plan sprint`
2. **判断待ち**(`decide`): 未決事項を選択肢つき(`references/conventions.md`「判断が要る点」の形)で並べる
3. **承認待ち**(`approve`): 方針の要約(何をどう変えるか、変更対象、テスト方針)と、方針のレビューの結果(残った指摘があればそれも)
4. **マージ待ち**(`merge`): PR のリンク、評価の結果(観点ごとの判定と指摘)、気になる点
5. **見てほしいもの**(`check`): 何が起きたかを一言
6. **前回から増えたもの**: スプリントに Claude が足した ISSUE(`references/conventions.md`「途中で見つけた課題」)

人間の返事は `AskUserQuestion` で受けてよい。返事を受けたら `references/states.md`
「返事を受けたとき」に従って状態を進める。

`reply`(GitHub に人間の返事がある)も同じ扱いで、ここで処理してよい。
`refine` / `implement` / `fix` があれば、最後に「`/project-moderate run` で進めますか」と聞く。

何も無ければ「あなたの番はありません」と、Claude が進められるものの件数だけを1行で伝える。

## 守ること

- 人間が持つ遷移(承認、マージ、却下)を Claude が代わりに決めない。人間の言葉があって初めて進める
- 状態の変更は必ず `sh $S/set-status.sh <N> <状態>` で行う
- 公開リポジトリでの書き込みの制限(`references/conventions.md`「公開リポジトリ」)を守る
- 最後に変更報告(`references/conventions.md`「変更報告」)を出す
