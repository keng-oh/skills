---
name: issue-plan
description: GitHub ISSUE で進める開発の計画を人間と対話で決める。ロードマップ(全体像)の作成・見直し、スプリントの区切りの対話(振り返り・全体像の確認・次の計画)、コードの定期点検(重複・未使用・複雑すぎる箇所・古い依存を見つけて起票)を行う。「ロードマップを考えたい」「スプリントを区切りたい」「振り返りたい」「コードを点検して」などで使う。/project-moderate からも呼ばれる。
argument-hint: "roadmap | sprint | tidy"
---

# issue-plan(全体像とスプリント)

## 最初に

`/project-moderate` からでも単独でも動く。

- 共通のファイルは project-moderate スキルにある: `I=${CLAUDE_SKILL_DIR}/../project-moderate`。
  `$I/SKILL.md` が無ければ止まり、「project-moderate スキルを同じ skills ディレクトリに入れてください」と伝える
- スクリプトは `S=$I/scripts`。対象リポジトリの中で `sh $S/<名前>.sh` で実行する
- `$I/references/conventions.md` を読み、`sh $S/check.sh` を実行する(NG なら止まる)
- 手順書はこのスキルの `references/` にある(`${CLAUDE_SKILL_DIR}/references/`)

## 引数で振り分ける

引数が無ければ、話の内容から選ぶ。迷ったら聞く。

| 引数 | やること | 手順書 |
|---|---|---|
| `roadmap` | 全体像を対話で作る・見直す | `references/roadmap.md` |
| `sprint` | 区切りの対話(振り返り → 全体像の確認 → 次の計画) | `references/sprint.md` |
| `tidy` | コードの定期点検だけを今やる | `references/tidy.md` |

どれも人間との対話が前提。`/project-moderate run`(ユーザー不在)からは呼ばない。
ただし `tidy` は起票するだけなので、区切りの対話の中から自動で回す。

最後に変更報告(`$I/references/conventions.md`「変更報告」)を出す。
