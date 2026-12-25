#!/bin/sh
# ISSUE の状態を変える唯一の入口。status:* を1つだけ付け替える。
#
#   set-status.sh <ISSUE番号> <状態>
#   状態: backlog | needs-refine | needs-decision | needs-approval | ready | needs-merge | needs-fix
#
# flow:running / flow:check には触れない(付け外しは SKILL の手順で行う)。
set -eu
. "$(dirname "$0")/lib.sh"

[ $# -eq 2 ] || die "使い方: set-status.sh <ISSUE番号> <状態>"
num=$1
new="status:${2#status:}"
line=$(issue_states | grep "^$new|" || true)
[ -n "$line" ] || die "不明な状態: $2 ($(state_names))"
label_name=$(printf '%s' "$line" | cut -d'|' -f2)

need_cmd gh
need_cmd jq

old=$(gh issue view "$num" --json labels \
	--jq '[.labels[].name | select(startswith("status:"))] | join(",")') ||
	die "ISSUE #$num を取得できない"

remove=$(printf '%s' "$old" | tr ',' '\n' | grep -vxF "$new" | paste -sd, - || true)
set -- "$num"
case ",$old," in
*",$new,"*) ;;
*) set -- "$@" --add-label "$new" ;;
esac
[ -z "$remove" ] || set -- "$@" --remove-label "$remove"
[ $# -eq 1 ] || gh issue edit "$@" >/dev/null

printf '#%s: %s → %s(%s)\n' "$num" "${old:-なし}" "$new" "$label_name"
