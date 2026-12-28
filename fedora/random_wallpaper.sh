#!/usr/bin/env bash

WALLPAPER_DIR="$HOME/.dotfiles/fedora/wallpaper"

# swww was renamed to awww (same CLI); support both
if command -v awww >/dev/null; then WP=awww; else WP=swww; fi

# The timer can fire at boot before the Wayland session / daemon is up; skip quietly, the next tick retries
if ! QUERY=$($WP query 2>/dev/null); then
	echo "$WP daemon not running yet, skipping"
	exit 0
fi

# Extract current wallpaper, assumes it is the same for all monitors
CURRENT_WALLPAPER=$(awk -F 'image: ' '{print $2}' <<<"$QUERY" | head -n 1)

# Loop until a different wallpaper is chosen
while true; do
	RANDOM_WALLPAPER=$(find "$WALLPAPER_DIR" -type f | shuf -n 1)
	[[ $RANDOM_WALLPAPER != "$CURRENT_WALLPAPER" ]] && break
done

echo "Setting wallpaper to $RANDOM_WALLPAPER"
DIRECTIONS=(left right top bottom wipe wave center outer)
CHOICE="${DIRECTIONS[RANDOM%${#DIRECTIONS[@]}]}"
$WP img "$RANDOM_WALLPAPER" --transition-type "$CHOICE" --transition-fps 100 --transition-step 50
