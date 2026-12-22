# implement(テスト・実装・評価・再実装)

対象: 実装待ち(新規)と修正待ち(却下理由を直す)。
**ISSUE 本文が仕様書。** 方針そのものを変える判断はしない(「止まるとき」)。

この手順は指揮役。テストを書く人・実装する人・評価する人を別のエージェントとして起動し、
結果をつなぐ。役割を分けるのは、同じ人が書いたテストと実装は同じ思い込みを共有するため。

```
        ┌─ テスト作成(test-writer.md) ─┐
本文 ──┤                                ├─ テストを流す ─ 評価(観点ごとに並列) ─ 全部合格 → PR
        └─ 実装(implementer.md) ──────┘        ↑                    │不合格
                                                  └── 直す ←───────────┘(最大3周)
```

## 1. 着手できるか確かめる

`gh issue view <N> --json number,title,body,labels,blockedBy,comments`

- 実装待ちで blocked by が全部閉じている → 新規
- 修正待ち → 修正。却下の理由(ISSUE と PR の最新の人間のコメント)を読む
- それ以外、「未決事項」が残っている、「実装方針」が空 → 着手しない。理由を報告して終わる

## 2. worktree を用意する

```sh
git fetch origin
git worktree add .claude/worktrees/<N> -b feature/<N> origin/<既定ブランチ>   # 既にあればそのまま使う
grep -qxF '.claude/worktrees/' .git/info/exclude 2>/dev/null || echo '.claude/worktrees/' >> .git/info/exclude
```

`bug` ラベルならブランチは `fix/<N>`。以降はすべてその worktree の絶対パスで作業する。

## 3. テスト作成と実装を並列で起動する

`Agent` で2つを同時に起動する。どちらのプロンプトにも、worktree の絶対パス、ISSUE 番号、
手順書の絶対パス、修正なら却下理由を入れる。

| 役割 | 手順書 | model |
|---|---|---|
| テスト作成 | `test-writer.md` | sonnet |
| 実装 | `implementer.md` | sonnet |

**互いのファイルに触らない。** テスト作成はテストファイルだけ、実装はテスト以外だけを変える。
どちらが何を作ったかは各自の最終報告で受け取る。

修正待ちで、却下理由がテストに関係しないなら、実装だけを起動してよい。

## 4. テストを流す

両方が終わったら、本文の「テスト方針」のコマンドと、CLAUDE.md のテスト・lint を実行する。

- テストが落ちた → 落ちたテストと出力を実装の担当に渡して直させる(5 の「直す」と同じ周回に数える)
- テスト自体が本文の受け入れ条件と食い違っている → テスト作成の担当に直させる
- 原因が分からない失敗は、推測で直させない(systematic-debugging スキルがあれば、その手順を担当に渡す)

## 5. 評価する(観点ごとに並列)

観点ごとに評価のエージェントを同時に起動する。観点は次の2つを合わせたもの:

| いつ見るか | 観点(手順書) |
|---|---|
| 毎回 | 仕様 `evaluators/spec.md`、テスト `evaluators/tests.md`、設計・読みやすさ `evaluators/design.md`、安全性 `evaluators/security.md`、既存への影響 `evaluators/compat.md`、スコープ `evaluators/scope.md` |
| 本文の「評価観点」に書かれたとき | 性能 `evaluators/perf.md`、エラー処理 `evaluators/errors.md`、ドキュメント `evaluators/docs.md`、依存 `evaluators/deps.md` |

本文の「評価観点」にある却下理由などの追加の観点は、いちばん近い観点のエージェントに渡す。

各エージェントのプロンプト: worktree の絶対パス、ISSUE 番号、既定ブランチとの差分の取り方
(`git -C <worktree> diff origin/<既定ブランチ>...HEAD`)、観点の手順書の絶対パス、
`evaluators/README.md` の絶対パス(判定の形)。model は sonnet、安全性だけ opus。

評価する人は**コードを直さない**。判定と根拠だけを返す。

## 6. 直す(最大3周)

不合格の指摘をまとめて実装の担当(テストの指摘ならテスト作成の担当)に渡して直させ、
4 のテストと、不合格だった観点の評価だけをやり直す。

3周しても合格しなければ PR を出さない。経緯(残った指摘)を ISSUE にコメントし、
`flow:check` を付けて止まる。

## 7. PR を出す

全観点が合格したら、テストをもう一度通しで実行して出力を確かめてから(verification-before-completion スキルがあればそれに従う)、`pr.md`。

## 止まるとき

次の場合は独自の判断で進めない。理由を ISSUE にコメントし、`set-status.sh <N> needs-refine` にして終わる
(途中のコミットは push してよい):

- 方針どおりでは受け入れ条件を満たせない
- 本文に無い設計判断(公開 API の形、データ形式、依存の追加など)や判断が要る点が出た
- 変更対象ファイル以外への大きな変更が要る

見つけた別の問題は起票する(`references/sprint.md`「途中で見つけた課題」)。ついでに直さない。
