#!/bin/sh
# 初期化処理。/project-moderate setup からだけ呼ぶ。どれも何度実行しても安全。
#
#   setup.sh labels           不足しているラベルだけ作る(既存ラベルには触れない)
#   setup.sh migrate [--yes]  旧 issue-flow のラベルを新しい状態に付け替える。
#                             --yes が無ければ、何をするかを表示するだけ
#   setup.sh prune [--yes]    どの open な ISSUE にも付いていない旧ラベルを削除する。
#                             --yes が無ければ一覧するだけ
#   setup.sh enable-wiki      リポジトリの Wiki 機能を有効にする
#   setup.sh docs-wiki        GitHub Wiki の代わりに docs/wiki/ を作る(コミットはしない)
set -eu
. "$(dirname "$0")/lib.sh"

need_cmd gh
need_cmd jq
load_repo

labels() {
	have=$(gh label list --limit 500 --json name --jq '.[].name')
	all_labels | while IFS='|' read -r name color desc; do
		printf '%s\n' "$have" | grep -qxF "$name" && continue
		gh label create "$name" --color "$color" --description "$desc" >/dev/null
		printf '作成: %s\n' "$name"
	done
}

migrate() {
	yes=0
	[ "${1:-}" != --yes ] || yes=1
	[ "$yes" -eq 0 ] || labels
	issue_migrations | while IFS='|' read -r from to check; do
		gh issue list --state open --label "$from" --limit 200 --json number --jq '.[].number' |
			while IFS= read -r n; do
				msg="#$n: $from を外す"
				[ -z "$to" ] || msg="$msg → $to"
				[ -z "$check" ] || msg="$msg + flow:check"
				if [ "$yes" -eq 0 ]; then
					printf '予定: %s\n' "$msg"
					continue
				fi
				case $to in
				status:*) sh "$(dirname "$0")/set-status.sh" "$n" "$to" >/dev/null ;;
				?*) gh issue edit "$n" --add-label "$to" >/dev/null ;;
				esac
				[ -z "$check" ] || gh issue edit "$n" --add-label flow:check >/dev/null
				gh issue edit "$n" --remove-label "$from" >/dev/null
				printf '実行: %s\n' "$msg"
			done
	done
	[ "$yes" -eq 1 ] || printf '(--yes を付けて実行すると付け替える)\n'
}

prune() {
	yes=0
	[ "${1:-}" != --yes ] || yes=1
	have=$(gh label list --limit 500 --json name --jq '.[].name')
	issue_migrations | cut -d'|' -f1 | while IFS= read -r l; do
		printf '%s\n' "$have" | grep -qxF "$l" || continue
		n=$(gh issue list --state open --label "$l" --limit 1 --json number --jq length)
		if [ "$n" -gt 0 ]; then
			printf '残す: %s(open な ISSUE に付いている。先に migrate する)\n' "$l" >&2
		elif [ "$yes" -eq 1 ]; then
			gh label delete "$l" --yes >/dev/null
			printf '削除: %s\n' "$l"
		else
			printf '削除対象: %s\n' "$l"
		fi
	done
	[ "$yes" -eq 1 ] || printf '(--yes を付けて実行すると削除する。close 済みの ISSUE からも外れる)\n'
}

enable_wiki() {
	gh repo edit "$REPO" --enable-wiki >/dev/null
	printf 'Wiki を有効化した。最初のページは %s/wiki で「Create the first page」から作る必要がある\n' "$REPO_URL"
}

docs_wiki() {
	dir=$(repo_top)/docs/wiki
	mkdir -p "$dir"
	[ -e "$dir/Home.md" ] || printf '# %s Wiki\n\n- [Roadmap](Roadmap.md)\n- [Sprints](Sprints.md)\n' "$NAME" >"$dir/Home.md"
	printf '作成: %s(未コミット)\n' "$dir"
}

case ${1:-} in
labels) labels ;;
migrate) migrate "${2:-}" ;;
prune) prune "${2:-}" ;;
enable-wiki) enable_wiki ;;
docs-wiki) docs_wiki ;;
*) die "使い方: setup.sh labels|migrate [--yes]|prune [--yes]|enable-wiki|docs-wiki" ;;
esac
