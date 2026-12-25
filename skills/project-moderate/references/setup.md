# setup(前提の確認と初期化)

初期化はこの手順にしか書かない。何度実行しても安全。

1. `sh $S/check.sh` を実行し、結果の表をそのまま見せる
2. NG と WARN を上から順に対処する。各対処の後に `check.sh` をもう一度実行する

   | 項目 | 対処 |
   |---|---|
   | gh / jq / git | 導入をユーザーに頼む |
   | gh ログイン | ユーザーに `gh auth login` を頼む。**`gh auth` 系は Claude が実行しない** |
   | Bot(WARN) | 下の「Bot アカウント」 |
   | ラベル | `sh $S/setup.sh labels`(足りないものだけ作る) |
   | 旧ラベル | 下の「旧 issue-flow からの移行」 |
   | Wiki | 下の「Wiki」 |

3. テスト・lint の実行方法を特定する(CLAUDE.md、Makefile、package.json、go.mod、CI の設定)。
   CLAUDE.md に無ければ追記案を**提案だけ**する(issue-implement がそれを使う)
4. `check.sh` が OK になったことを示し、変更報告。Roadmap が無ければ `/project-moderate roadmap` を勧める

`check.sh` は、工程のスキル(issue-refine / issue-implement / issue-plan)が同じ skills ディレクトリにあるかも確かめる。
足りなければ入れてもらう(MCPHub から入れる場合も4つそろえる)

## Bot アカウント

Claude の書き込みを人間と別のアカウントにすると、GitHub に人間が書いた返事を拾える。
無くても `/project-moderate` の対話だけで回せる。

1. Bot 用の GitHub アカウント(machine user)を作り、リポジトリに collaborator(Write)で招く
2. Bot で fine-grained PAT を作る。対象リポジトリだけ、権限は Contents・Issues・Pull requests・
   Metadata(Wiki を使うなら Contents で足りる)
3. PAT を秘密情報の置き場所(Doppler など)に入れ、Claude を起動するときに `GH_TOKEN` として渡す
   (例: `doppler run -- claude`)
4. `check.sh` の Bot が OK になるのを確かめる

アカウントの作成とトークンの発行は人間が行う。Claude は手順を案内するだけ。

## 旧 issue-flow からの移行

1. `sh $S/setup.sh labels`
2. `sh $S/setup.sh migrate` で予定を見せ、了承を得てから `sh $S/setup.sh migrate --yes`。
   付け替えは次のとおり:

   | 旧 | 新 |
   |---|---|
   | `status:triage` | Backlog |
   | `status:in-progress` | 実装待ち + `flow:check`(途中の作業があるかもしれないので見てもらう) |
   | `status:in-review` / `status:approved` | マージ待ち |
   | `action:decide` | 判断待ち |
   | `action:check` | `flow:check` |
   | `action:approve` / `action:merge` | 外す(状態でわかる) |

3. `sh $S/setup.sh prune` で消せる旧ラベルを見せ、了承を得てから `--yes`
4. GitHub Projects は使わなくなる。Project 自体は消さずに残してよい(消すかは人間が決める)

## Wiki

GitHub Wiki を優先し、使えなければ `docs/wiki/`。PUBLIC リポジトリでは Wiki も公開されることを先に伝える。

1. 無効 → `sh $S/setup.sh enable-wiki`。失敗したら 3 へ
2. 有効だが未初期化 → 最初のページは API で作れない。ユーザーに `<リポジトリURL>/wiki` で
   「Create the first page」を押してそのまま保存してもらう。見送るなら 3 へ
3. `sh $S/setup.sh docs-wiki` で `docs/wiki/` を作り、伝えてからコミットする(push はしない)
