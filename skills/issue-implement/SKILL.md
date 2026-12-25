---
name: issue-implement
description: 承認済み(実装待ち)の GitHub ISSUE をテスト駆動で実装し、PR を出す。テスト作成と実装を並列で進め、観点ごとに並列で評価し、合格するまで直す。マージ待ちで却下された PR(修正待ち)の修正にも使う。「#12 を実装して」などで使う。/project-moderate と /project-moderate run からも呼ばれる。
argument-hint: "<ISSUE番号>"
---

# issue-implement(テスト・実装・評価・再実装)

## 最初に

`/project-moderate` からでも単独でも動く。どちらでも、ISSUE の状態を自分で確かめてから進める。

- 共通のファイルは project-moderate スキルにある: `I=${CLAUDE_SKILL_DIR}/../project-moderate`。
  `$I/SKILL.md` が無ければ止まり、「project-moderate スキルを同じ skills ディレクトリに入れてください」と伝える
- スクリプトは `S=$I/scripts`。対象リポジトリの中で `sh $S/<名前>.sh` で実行する
- `$I/references/conventions.md` を読み、`sh $S/check.sh` を実行する(NG なら止まる)
- このスキルの手順書は `R=${CLAUDE_SKILL_DIR}/references`。エージェントに渡すときは絶対パスにする
- 引数: ISSUE 番号(`$ARGUMENTS`)。無ければ実装待ち・修正待ちの ISSUE を優先度順に見せて選んでもらう

## 対象

実装待ち(新規)と修正待ち(却下理由を直す)。
**ISSUE 本文が仕様書。** 方針そのものを変える判断はしない(「止まるとき」)。

この手順は指揮役。テストを書く人・実装する人・評価する人を別のエージェントとして起動し、
結果をつなぐ。役割を分けるのは、同じ人が書いたテストと実装は同じ思い込みを共有するため。

```
        ┌─ テスト作成(赤を確かめる) ─┐
本文 ──┤                              ├─ 合流 ─ テストを流す(緑) ─ 評価(観点ごとに並列) ─ 全部合格 → PR
        └─ 実装 ─────────────────────┘                ↑                     │不合格
                                                         └──── 直す ←─────────┘(最大3周)
```

進め方はテスト駆動(`$R/tdd.md`)。先に落ちるテストがあり、落ちることを確かめてから、
それを通す実装を受け入れる。並列にしても、この順序は崩さない
(テストは実装の無い状態で赤を確かめ、合流してから緑を確かめる)。

## 1. 着手できるか確かめる

`gh issue view <N> --json number,title,body,labels,blockedBy,comments`

- 実装待ちで blocked by が全部閉じている → 新規
- 修正待ち → 修正。却下の理由(ISSUE と PR の最新の人間のコメント)を読む
- それ以外 → **着手しない。** 承認前(調査待ち・判断待ち・承認待ち)のものを、頼まれても実装しない。
  承認は人間が持つ遷移なので、状態を伝え、`/project-moderate <N>` で承認まで進めるよう案内して終わる
- 「未決事項」が残っている、「実装方針」が空 → 着手しない。理由を報告して終わる

## 2. worktree を用意する

実装とテストで別の worktree を使う。テスト側は実装が混ざらない状態で赤を確かめるため。

```sh
git fetch origin
git worktree add .claude/worktrees/<N> -b feature/<N> origin/<既定ブランチ>              # 実装。既にあればそのまま
git worktree add .claude/worktrees/<N>-tests -b feature/<N>-tests origin/<既定ブランチ>  # テスト。残っていれば消してから作る
grep -qxF '.claude/worktrees/' .git/info/exclude 2>/dev/null || echo '.claude/worktrees/' >> .git/info/exclude
```

`bug` ラベルならブランチは `fix/<N>` / `fix/<N>-tests`。以降はすべて絶対パスで作業する。

## 3. テスト作成と実装を並列で起動する

`Agent` で2つを同時に起動する。どちらのプロンプトにも、担当の worktree の絶対パス、ISSUE 番号、
手順書の絶対パス(`$R/...`)、修正なら却下理由を入れる。

| 役割 | worktree | 手順書 | model |
|---|---|---|---|
| テスト作成 | `<N>-tests` | `$R/test-writer.md`(と `$R/tdd.md`) | sonnet |
| 実装 | `<N>` | `$R/implementer.md` | sonnet |

**互いのファイルに触らない。** テスト作成はテストファイルだけ、実装はテスト以外だけを変える。

修正待ちで、却下理由がテストに関係しないなら、実装だけを起動してよい。
バグの修正(`bug` ラベル)では、テスト作成の担当がまず再現テストを書く。

## 4. 合流する

両方が終わったら:

1. テスト作成の報告で、**どのテストが、どの理由で落ちたか**(赤)を確かめる。
   落ちなかったテスト、コンパイルエラーなど期待と違う理由で落ちたテストがあれば、テスト作成の担当に直させる
2. テストのコミットを実装の worktree に取り込む(`git -C <N の worktree> cherry-pick <テストのコミット>`)。
   取り込んだら `<N>-tests` の worktree とブランチは消す。以降のテストの直しは `<N>` の worktree で行う

## 5. テストを流す(緑)

本文の「テスト方針」のコマンドと、CLAUDE.md のテスト・lint を実行する。

- テストが落ちた → 落ちたテストと出力を実装の担当に渡して直させる(7 の「直す」と同じ周回に数える)
- テスト自体が本文の受け入れ条件と食い違っている → テスト作成の担当に直させる
- 原因が分からない失敗は、推測で直させない(systematic-debugging スキルがあれば、その手順を担当に渡す)
- テストを通すために、テストの期待値を実装に合わせて変えさせない

## 6. 評価する(観点ごとに並列)

観点ごとに評価のエージェントを同時に起動する。観点は次の2つを合わせたもの:

| いつ見るか | 観点(手順書) |
|---|---|
| 毎回 | 仕様 `$R/evaluators/spec.md`、テスト `$R/evaluators/tests.md`、設計・読みやすさ `$R/evaluators/design.md`、安全性 `$R/evaluators/security.md`、既存への影響 `$R/evaluators/compat.md`、スコープ `$R/evaluators/scope.md` |
| 本文の「評価観点」に書かれたとき | 性能 `$R/evaluators/perf.md`、エラー処理 `$R/evaluators/errors.md`、ドキュメント `$R/evaluators/docs.md`、依存 `$R/evaluators/deps.md` |

本文の「評価観点」にある却下理由などの追加の観点は、いちばん近い観点のエージェントに渡す。

各エージェントのプロンプト: worktree の絶対パス、ISSUE 番号、既定ブランチとの差分の取り方
(`git -C <worktree> diff origin/<既定ブランチ>...HEAD`)、観点の手順書の絶対パス、
`$R/evaluators/README.md` の絶対パス(判定の形)。model は sonnet、安全性だけ opus。

評価する人は**コードを直さない**。判定と根拠だけを返す。

## 7. 直す(最大3周)

不合格の指摘をまとめて実装の担当(テストの指摘ならテスト作成の担当)に渡して直させ、
5 のテストと、不合格だった観点の評価だけをやり直す。

3周しても合格しなければ PR を出さない。経緯(残った指摘)を ISSUE にコメントし、
`flow:check` を付けて止まる。

## 8. PR を出す

全観点が合格したら、テストをもう一度通しで実行して出力を確かめてから(verification-before-completion スキルがあればそれに従う)、`$R/pr.md`。

## 止まるとき

次の場合は独自の判断で進めない。理由を ISSUE にコメントし、`set-status.sh <N> needs-refine` にして終わる
(途中のコミットは push してよい):

- 方針どおりでは受け入れ条件を満たせない
- 本文に無い設計判断(公開 API の形、データ形式、依存の追加など)や判断が要る点が出た
- 変更対象ファイル以外への大きな変更が要る

見つけた別の問題は起票する(`$I/references/conventions.md`「途中で見つけた課題」)。ついでに直さない。
