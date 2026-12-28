#!/usr/bin/env bash
set -euo pipefail

STATE_FILE="$HOME/.config/hypr/.opacity_full"
COMPAT="$HOME/.dotfiles/fedora/hypr_compat.sh"

# Put your normal values here (the ones you want to restore to)
NORMAL_ACTIVE="0.96"
NORMAL_INACTIVE="0.69"

if [[ -f $STATE_FILE ]]; then
	"$COMPAT" opacity "$NORMAL_ACTIVE" "$NORMAL_INACTIVE"
	rm -f "$STATE_FILE"
else
	"$COMPAT" opacity 1.0 1.0
	: >"$STATE_FILE"
fi
