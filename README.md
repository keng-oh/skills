# skills

Claude Code のスキル置き場。MCPHub から配布する。

| スキル | 内容 |
|---|---|
| [project-moderate](skills/project-moderate/SKILL.md) | GitHub ISSUE を軸にした開発の入口(`/project-moderate`)。状態を見て下の工程のスキルを呼ぶ。共通のスクリプトと規約もここ |
| [issue-refine](skills/issue-refine/SKILL.md) | ISSUE を調べて方針・テスト方針・評価観点を書き、別のエージェントにレビューさせる |
| [issue-implement](skills/issue-implement/SKILL.md) | 承認済みの ISSUE を、レビュー済みのテストを先に用意して実装し、多観点で評価して PR を出す |
| [issue-plan](skills/issue-plan/SKILL.md) | ロードマップ、スプリントの区切りの対話、コードの定期点検 |
| [project-scan](skills/project-scan/SKILL.md) | リファクタリングしたほうがよい箇所を洗い出して報告する(`/project-scan`)。コードの変更も起票もしない。ISSUE のフローとは関係なく単体で動く |
| [troubleshoot](skills/troubleshoot/SKILL.md) | 原因を突き止めてから直す。issue-refine と issue-implement からも使う |
| [project-explain](skills/project-explain/SKILL.md) | プロジェクトの目的・構成・処理の流れ・動かし方を、コードを読んで説明する。一部の機能への質問にも答える。コードは変更しない |

`project-moderate` と `issue-*` の3つはセットで、同じ skills ディレクトリに入れる(工程のスキルは `../project-moderate/` の共通ファイルを使う)。
ほかのスキルは `skills/<名前>/` で完結している。手で入れるなら `~/.claude/skills/<名前>/` にコピーする。

troubleshoot は [obra/superpowers](https://github.com/obra/superpowers) のスキルの考え方を参考に、短く書き直したもの。
