#!/bin/sh
# 次にやることを一覧する。何も変更しない。/project-moderate と /project-moderate run が使う。
#
#   queue.sh
#
# 出力: 1行1件「種別<TAB>番号<TAB>優先度<TAB>タイトル」。種別の順、同じ種別内は優先度順。
#   Claude が進めるもの(/project-moderate run が起動する):
#     reply      判断待ち・承認待ち・マージ待ちで、Bot の最後の発言より後に人間の
#                コメント(ISSUE か PR)がある → 返事を読んで次の状態を決める
#     fix        修正待ち                         → implement(却下理由を直す)
#     implement  実装待ちで、blocked by が全部閉じている → implement
#     refine     調査待ち                         → refine
#   起動しないもの(報告用):
#     running    flow:running が付いている(作業中)
#     check      flow:check が付いている(あなたに見てほしい。付いている間は自動で動かさない)
#     waiting    実装待ちだが、open な blocked by が残っている
#     decide     判断待ち   ┐
#     approve    承認待ち   ├ あなたの番
#     merge      マージ待ち ┘
#     sprint-end 今のスプリント(期日が最も近い open な milestone)で、Claude が進められる
#                ものが残っていない → 区切りの対話を提案する。番号の欄は milestone 番号
# 人間 = Bot(lib.sh load_bot)以外のアカウント。
set -eu
. "$(dirname "$0")/lib.sh"

need_cmd gh
need_cmd jq
load_repo
load_bot

jqdefs='def prio: ([.labels[].name | select(startswith("priority:")) | ltrimstr("priority:")][0] // "none");
def rank: {"critical":0,"high":1,"medium":2,"low":3}[prio] // 4;
def has($l): any(.labels[]; .name == $l);
def mark: if has("flow:check") then "check" elif has("flow:running") then "running" else null end;'

tab=$(printf '\t')
out=$(mktemp)
trap 'rm -f "$out"' EXIT

emit() {
	printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" >>"$out"
}

# 状態1つ分の open な ISSUE を「番号<TAB>優先度<TAB>印<TAB>タイトル」で出す(印: check|running|-)
list() {
	gh issue list --state open --label "status:$1" --limit 200 --json number,title,labels |
		jq -r "$jqdefs"' sort_by(rank, .number)[] | [.number, prio, (mark // "-"), .title] | @tsv'
}

# ISSUE と、それを閉じる open な PR のコメントのうち、Bot の最後の発言より後に人間の発言があれば 0
human_replied() {
	_n=$1
	{
		gh api "repos/$REPO/issues/$_n/comments?per_page=100" \
			--jq '.[] | {t: .created_at, u: .user.login}'
		gh pr list --state open --search "$_n in:body" --json number,body |
			jq -r --arg n "$_n" '.[] | select(.body | test("(?i)(close[sd]?|fix(e[sd])?|resolve[sd]?) #" + $n + "\\b")) | .number' |
			while IFS= read -r p; do
				gh api "repos/$REPO/issues/$p/comments?per_page=100" --jq '.[] | {t: .created_at, u: .user.login}'
				gh api "repos/$REPO/pulls/$p/reviews?per_page=100" --jq '.[] | select(.body != "" or .state != "COMMENTED") | {t: .submitted_at, u: .user.login}'
				gh api "repos/$REPO/pulls/$p/comments?per_page=100" --jq '.[] | {t: .created_at, u: .user.login}'
			done
	} | jq -s -e --arg bot "$BOT_LOGIN" '
        sort_by(.t) as $c
        | ([$c | to_entries[] | select(.value.u == $bot) | .key] | last) as $i
        | ($i != null) and any($c[$i + 1:][]; .u != $bot)' >/dev/null
}

has_open_blocker() {
	_c=$(gh issue view "$1" --json blockedBy |
		jq '(.blockedBy | if type == "object" then (.nodes // []) else (. // []) end)
            | map(select((.state // "OPEN") == "OPEN")) | length')
	[ "${_c:-0}" -gt 0 ]
}

# 印付きなら running / check として出して 0 を返す
marked() {
	case $3 in
	check) emit check "$1" "$2" "$4" ;;
	running) emit running "$1" "$2" "$4" ;;
	*) return 1 ;;
	esac
}

for st in needs-decision:decide needs-approval:approve needs-merge:merge; do
	list "${st%%:*}" >"$out.l"
	while IFS="$tab" read -r n p m t; do
		marked "$n" "$p" "$m" "$t" && continue
		if [ "$BOT_LOGIN" != "$OWNER" ] && human_replied "$n"; then
			emit reply "$n" "$p" "$t"
		else
			emit "${st#*:}" "$n" "$p" "$t"
		fi
	done <"$out.l"
done

list needs-fix >"$out.l"
while IFS="$tab" read -r n p m t; do
	marked "$n" "$p" "$m" "$t" || emit fix "$n" "$p" "$t"
done <"$out.l"

list ready >"$out.l"
while IFS="$tab" read -r n p m t; do
	if marked "$n" "$p" "$m" "$t"; then
		:
	elif has_open_blocker "$n"; then
		emit waiting "$n" "$p" "$t"
	else
		emit implement "$n" "$p" "$t"
	fi
done <"$out.l"

list needs-refine >"$out.l"
while IFS="$tab" read -r n p m t; do
	marked "$n" "$p" "$m" "$t" || emit refine "$n" "$p" "$t"
done <"$out.l"
rm -f "$out.l"

# 今のスプリント: 期日が最も近い open な milestone(期日なしは最後)
ms=$(gh api "repos/$REPO/milestones?state=open&per_page=100" |
	jq -r 'sort_by(.due_on // "9999") | .[0] // empty | [.number, .title] | @tsv')
if [ -n "$ms" ]; then
	msn=$(printf '%s' "$ms" | cut -f1)
	mst=$(printf '%s' "$ms" | cut -f2)
	active=$(gh issue list --state open --milestone "$mst" --limit 200 --json labels \
		--jq '[.[] | select(any(.labels[]; .name == "status:needs-refine" or .name == "status:ready" or .name == "status:needs-fix" or .name == "flow:running"))] | length')
	[ "$active" -gt 0 ] || emit sprint-end "$msn" - "$mst"
fi

order='reply fix implement refine running check waiting decide approve merge sprint-end'
for k in $order; do
	awk -F'\t' -v k="$k" '$1 == k' "$out"
done
