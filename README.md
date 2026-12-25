# skills

Claude Code のスキル置き場。MCPHub から配布する。

| スキル | 内容 |
|---|---|
| [project-moderate](skills/project-moderate/SKILL.md) | GitHub ISSUE を軸にした開発の入口(`/project-moderate`)。状態を見て下の工程のスキルを呼ぶ。共通のスクリプトと規約もここ |
| [issue-refine](skills/issue-refine/SKILL.md) | ISSUE を調べて方針・テスト方針・評価観点を書き、別のエージェントにレビューさせる |
| [issue-implement](skills/issue-implement/SKILL.md) | 承認済みの ISSUE をテスト駆動で実装し、多観点で評価して PR を出す |
| [issue-plan](skills/issue-plan/SKILL.md) | ロードマップ、スプリントの区切りの対話、コードの定期点検 |
| [verification-before-completion](skills/verification-before-completion/SKILL.md) | 完了を言う前に、確かめるコマンドを実行する |
| [systematic-debugging](skills/systematic-debugging/SKILL.md) | 原因を突き止めてから直す |

`project-moderate` と `issue-*` の3つはセットで、同じ skills ディレクトリに入れる(工程のスキルは `../project-moderate/` の共通ファイルを使う)。
ほかのスキルは `skills/<名前>/` で完結している。手で入れるなら `~/.claude/skills/<名前>/` にコピーする。

issue-implement のテスト駆動と、汎用の2つは [obra/superpowers](https://github.com/obra/superpowers) のスキルの考え方を参考に、短く書き直したもの。
