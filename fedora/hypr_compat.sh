#!/usr/bin/env bash
# Runtime hyprctl calls that work on both Hyprland <= 0.56 (hyprlang `keyword`/`dispatch dpms`)
# and >= 0.57 (Lua `eval`/`dispatch 'hl.dsp...'`).
#   hypr_compat.sh dpms on|off
#   hypr_compat.sh opacity <active> <inactive>
set -euo pipefail

is_lua() {
	local tag
	tag=$(hyprctl version -j | jq -r '.tag' | tr -d v)
	[[ $(printf '%s\n0.57.0\n' "$tag" | sort -V | head -n1) == "0.57.0" ]]
}

case "${1:-}" in
dpms)
	if is_lua; then
		action=enable
		[[ ${2:-} == off ]] && action=disable
		hyprctl dispatch "hl.dsp.dpms({ action = \"$action\" })" >/dev/null
	else
		hyprctl dispatch dpms "${2:?on|off}" >/dev/null
	fi
	;;
opacity)
	if is_lua; then
		hyprctl eval "hl.config({ decoration = { active_opacity = ${2:?}, inactive_opacity = ${3:?} } })" >/dev/null
	else
		hyprctl keyword decoration:active_opacity "$2" >/dev/null
		hyprctl keyword decoration:inactive_opacity "$3" >/dev/null
	fi
	;;
*)
	echo "usage: $0 dpms on|off | opacity <active> <inactive>" >&2
	exit 2
	;;
esac
