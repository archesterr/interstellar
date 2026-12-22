#!/usr/bin/env bash
# Interstellar theme files for apps that import themes themselves (Telegram, Obsidian). Nothing here changes your system.
set -euo pipefail
cd "$(dirname "$0")"
D="$HOME/.local/share/interstellar/app-themes"; mkdir -p "$D"; cp -f Interstellar.tdesktop-theme interstellar-obsidian.css "$D/"
cat <<MSG
  ✓ theme files are in $D
    Telegram : open the file in a chat (Saved Messages) > click "Apply this theme"  (or drag it onto Telegram)
    Obsidian : copy interstellar-obsidian.css to <your vault>/.obsidian/snippets/ then Settings > Appearance > CSS snippets > enable
    (Discord and Spotify themes need client mods that break their terms of service - left out on purpose.)
MSG
