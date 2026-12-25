# shellcheck shell=sh
# project-moderate スキルのスクリプト群が共有する定義と関数。単体では実行しない(. で読み込む)。
# 対象リポジトリはカレントディレクトリから gh が判定する。

# ---- 状態: ラベル|表示名|色|説明 --------------------------------------------
# ISSUE の状態はこのラベルだけで表す(GitHub Projects は使わない)。
# ラベル名を変えるときはここだけを直し、setup.sh migrate で付け替える。
issue_states() {
	cat <<'EOF2'
status:backlog|Backlog|ededed|まだスプリントに入っていない。次の計画で選ぶ
status:needs-refine|調査待ち|fbca04|Claude が調べて方針を書く
status:needs-decision|判断待ち|e99695|あなたが案を選ぶ
status:needs-approval|承認待ち|f9a03f|あなたが方針を承認する
status:ready|実装待ち|0e8a16|Claude が実装する
status:needs-merge|マージ待ち|bfd4f2|あなたが PR を見てマージする
status:needs-fix|修正待ち|d93f0b|却下された PR を Claude が直す
EOF2
}

# ---- そのほかのラベル: 名前|色|説明 ----------------------------------------
# 既に存在するラベルは上書きしない(GitHub 既定ラベルの色・説明を壊さないため)。
issue_other_labels() {
	cat <<'EOF2'
flow:running|ffffff|Claude が作業中(二重起動の防止)
flow:check|5a5a5a|あなたに見てほしい。付いている間は自動で動かさない
priority:critical|b60205|すぐ対応する
priority:high|d93f0b|次にやる
priority:medium|fbca04|そのうちやる
priority:low|c5def5|余裕があればやる
size:S|bfdadc|小: 1セッションで終わる
size:M|7ebac4|中: 数セッション
size:L|3d7e9a|大: 分割を検討する
bug|d73a4a|Something isn't working
enhancement|a2eeef|New feature or request
documentation|0075ca|Improvements or additions to documentation
chore|fef2c0|保守・雑務
refactor|d4c5f9|振る舞いを変えない構造の改善
tidy|c5def5|定期点検で見つけた整理
EOF2
}

# 旧 issue-flow のラベル|付け替え先|flow:check も付けるか。setup.sh migrate が使う。
# 付け替え先が空なら外すだけ。実装中だったもの(in-progress)は途中の作業が
# あるかもしれないので、実装待ちに戻したうえで flow:check で人間に見せる
issue_migrations() {
	cat <<'EOF2'
status:triage|status:backlog|
status:in-progress|status:ready|check
status:in-review|status:needs-merge|
status:approved|status:needs-merge|
action:decide|status:needs-decision|
action:check|flow:check|
action:approve||
action:merge||
EOF2
}

all_labels() {
	issue_states | awk -F'|' '{print $1"|"$3"|"$2": "$4}'
	issue_other_labels
}

state_names() {
	issue_states | cut -d'|' -f1 | sed 's/^status://' | tr '\n' ' '
}

die() {
	printf '%s\n' "$*" >&2
	exit 1
}

need_cmd() {
	command -v "$1" >/dev/null 2>&1 || die "$1 が見つからない"
}

# カレントディレクトリのリポジトリ情報: REPO (owner/name) OWNER NAME REPO_URL VISIBILITY
load_repo() {
	_json=$(gh repo view --json nameWithOwner,url,visibility 2>/dev/null) ||
		die "GitHub リポジトリとして認識できない(カレントディレクトリと gh auth status を確認)"
	REPO=$(printf '%s' "$_json" | jq -r .nameWithOwner)
	REPO_URL=$(printf '%s' "$_json" | jq -r .url)
	VISIBILITY=$(printf '%s' "$_json" | jq -r .visibility)
	OWNER=${REPO%%/*}
	NAME=${REPO#*/}
}

# Claude が書き込みに使うアカウント(Bot)。ISSUE_BOT_LOGIN があればそれ、
# 無ければ今の gh のアカウント。これ以外の人が書いたコメントを人間の発言とみなす
load_bot() {
	BOT_LOGIN=${ISSUE_BOT_LOGIN:-$(gh api user --jq .login 2>/dev/null || true)}
	[ -n "$BOT_LOGIN" ] || die "gh のアカウントを取得できない"
}

# Wiki のリモートが読めるか(未初期化・無効・権限なしはいずれも失敗になる)
wiki_reachable() {
	GIT_TERMINAL_PROMPT=0 git ls-remote "https://github.com/$REPO.wiki.git" >/dev/null 2>&1
}

repo_top() {
	git rev-parse --show-toplevel 2>/dev/null || die "git リポジトリの中で実行する"
}
