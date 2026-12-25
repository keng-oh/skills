# Wiki

書き込み先は毎回スクリプトで決める:

```sh
sh $S/wiki-path.sh
# → <wiki|docs> <TAB> <ローカルのパス> <TAB> <ページ URL の接頭辞>
```

- `wiki`: GitHub Wiki の作業コピー。編集したらその中で `git add -A && git commit && git push`
- `docs`: リポジトリの `docs/wiki/<ページ名>.md`。コミットはするが push はしない

## ページ

| ページ | 内容 |
|---|---|
| `Home` | 索引。全ページへのリンクと一行説明 |
| `_Sidebar` | (wiki のみ)主要ページへのリンク |
| `Roadmap` | issue-plan スキルの `references/roadmap.md` |
| `Sprints` | issue-plan スキルの `references/sprint.md` |
| トピック | `Architecture`、`Gotchas`、`Ext-<外部サービス>` など話題ごと |

- ISSUE ごとのページは作らない。知見は話題で整理する
- 書くのは**その ISSUE を超えて役立つことだけ**
- 各記述に出典 ISSUE のフル URL を付ける(Wiki では `#123` がリンクにならない)
- ページを足したら `Home`(と `_Sidebar`)にも載せる

## 整理(区切りの振り返りで行う)

- 索引: `Home` に無いページ、`Home` にあるのに無いページ
- 古い記述: 参照しているファイル・関数がもう無い(`git ls-files`、`grep` で確かめる)、
  出典の ISSUE が not planned で閉じられた、Roadmap と矛盾する
- 重複・矛盾: 同じ話題が複数ページに散っている
- 出典の欠落

索引・リンク・出典の修正と小さな統合は Claude がやってよい。
ページの削除・大きな統合・内容の削除は、何をどうするかを見せて人間に確認してから。
