#!/bin/sh
# project-moderate スキルの前提が揃っているかを確認して一覧表示する。何も変更しない。
#
#   check.sh
#
# 出力: 1行1項目「OK|NG|WARN<TAB>項目<TAB>詳細」
# 終了コード: NG が1つも無ければ 0、あれば 1
set -eu
. "$(dirname "$0")/lib.sh"

ng=0
row() {
	printf '%s\t%s\t%s\n' "$1" "$2" "$3"
	[ "$1" != NG ] || ng=1
}

for c in gh jq git; do
	if command -v "$c" >/dev/null 2>&1; then
		row OK "$c" "$(command -v "$c")"
	else
		row NG "$c" "未インストール"
	fi
done
[ "$ng" -eq 0 ] || exit 1

if gh auth status >/dev/null 2>&1; then
	row OK "gh ログイン" "ログイン済み"
else
	row NG "gh ログイン" "gh auth login か GH_TOKEN が必要"
	exit 1
fi

load_repo
row OK "リポジトリ" "$REPO ($VISIBILITY)"
[ "$VISIBILITY" != PUBLIC ] ||
	row WARN "公開範囲" "PUBLIC: ISSUE・PR・Wiki に識別子(ホスト名・IP・ユーザー名等)を書かない"

# ---- Bot アカウント ----
# 人間のコメントは「Bot 以外が書いたもの」で見分ける。Bot が人間と同じアカウントだと、
# GitHub に書いた返事を拾えない(/project-moderate での対話は使える)
load_bot
if [ "$BOT_LOGIN" = "$OWNER" ]; then
	row WARN "Bot" "書き込みが $BOT_LOGIN(リポジトリの持ち主)と同じ。GitHub に書いた返事は拾えない。Bot の GH_TOKEN を渡すと使える"
else
	row OK "Bot" "$BOT_LOGIN として書き込む"
fi

# ---- ラベル ----
have=$(gh label list --limit 500 --json name --jq '.[].name')
missing=$(all_labels | cut -d'|' -f1 | while IFS= read -r l; do
	printf '%s\n' "$have" | grep -qxF "$l" || printf '%s ' "$l"
done)
if [ -z "$missing" ]; then
	row OK "ラベル" "揃っている"
else
	row NG "ラベル" "不足: $missing(setup.sh labels で作る)"
fi

# 旧 issue-flow のラベルが open な ISSUE に残っていると、状態が読めない
old=$(issue_migrations | cut -d'|' -f1 | while IFS= read -r l; do
	printf '%s\n' "$have" | grep -qxF "$l" || continue
	n=$(gh issue list --state open --label "$l" --limit 100 --json number --jq '[.[].number | "#\(.)"] | join(" ")')
	[ -z "$n" ] || printf '%s(%s) ' "$l" "$n"
done)
[ -z "$old" ] || row NG "旧ラベル" "旧 issue-flow のラベルが残っている: $old(setup.sh migrate で付け替える)"

# ---- 工程のスキル ----
# issue-refine などはこのスキルと同じ skills ディレクトリに置く(共通のファイルを ../project-moderate で参照するため)
skills=$(cd "$(dirname "$0")/../.." && pwd)
lack=$(for k in issue-refine issue-implement issue-plan; do
	[ -f "$skills/$k/SKILL.md" ] || printf '%s ' "$k"
done)
if [ -z "$lack" ]; then
	row OK "工程のスキル" "issue-refine / issue-implement / issue-plan"
else
	row NG "工程のスキル" "$skills に無い: $lack"
fi

# ---- Wiki ----
top=$(repo_top)
if wiki_reachable; then
	row OK "Wiki" "GitHub Wiki を使う ($REPO_URL/wiki)"
elif [ -d "$top/docs/wiki" ]; then
	row OK "Wiki" "docs/wiki/ を使う(GitHub Wiki は使っていない)"
else
	enabled=$(gh repo view --json hasWikiEnabled --jq .hasWikiEnabled)
	if [ "$enabled" = true ]; then
		row NG "Wiki" "有効だが未初期化。GitHub 上で最初のページを作る必要がある ($REPO_URL/wiki)"
	else
		row NG "Wiki" "無効。有効化するか docs/wiki/ を使う"
	fi
fi

exit "$ng"
