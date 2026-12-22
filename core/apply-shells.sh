#!/usr/bin/env bash
# Interstellar in bash, zsh and fish: the `interstellar` command, banner, reactions and colors. Each rc file is checked
# after the edit; anything that breaks is put back.
set -euo pipefail
trap 'echo "!! FAILED at apply-shells.sh line $LINENO: $BASH_COMMAND" >&2' ERR
cd "$(dirname "$0")"
. ../lib.sh
INTERSTELLAR="$HOME/.local/share/interstellar"; CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
mkdir -p "$INTERSTELLAR" "$HOME/.local/bin"

# the command itself: one program for every shell (also usable from ksh, dash, nushell ... via ~/.local/bin)
cp -f interstellar interstellar-env.sh interstellar.bash interstellar.zsh interstellar.ksh interstellar-doctor.sh "$INTERSTELLAR/"; chmod +x "$INTERSTELLAR/interstellar" "$INTERSTELLAR/interstellar-doctor.sh"
ln -sf "$INTERSTELLAR/interstellar" "$HOME/.local/bin/interstellar"; ln -sf "$INTERSTELLAR/interstellar" "$HOME/.local/bin/tars"
mkdir -p "$CFG/fastfetch"; cp -f fastfetch/interstellar-logo.txt "$CFG/fastfetch/"
echo "  ✓ tars command (also: interstellar): $HOME/.local/bin/tars"

# edit an rc file safely: $1 file, $2 checker (bash -n / zsh -n / fish -n), then the edit runs as "$@"
safe_edit() {
  local f=$1 chk=$2; shift 2
  local snap; snap=$(mktemp); cp -f "$f" "$snap"
  "$@"
  if ! $chk "$f" 2>/dev/null; then cp -f "$snap" "$f"; echo "  !! $f failed its syntax check after the edit - put back as it was"; fi
  rm -f "$snap"
}

if want zsh && has zsh; then
  Z="$HOME/.zshrc"; LINE='[[ -r ~/.local/share/interstellar/interstellar.zsh ]] && source ~/.local/share/interstellar/interstellar.zsh'
  touch "$Z"
  zedit() {
    # drop older Interstellar banner lines, then put ours FIRST: above Powerlevel10k's instant prompt, which would swallow it
    sed -i -e '\|interstellar-banner.zsh|d' -e '\|interstellar-magic.zsh|d' -e '\|^[^#].*\.local/share/interstellar/interstellar\.zsh|d' "$Z"
    if [ -s "$Z" ]; then sed -i "1i $LINE" "$Z"; else echo "$LINE" > "$Z"; fi
  }
  safe_edit "$Z" "zsh -n" zedit
  echo "  ✓ zsh   (~/.zshrc, first line)"
fi

if want bash && has bash; then
  RC="$HOME/.bashrc"; LINE='[ -r ~/.local/share/interstellar/interstellar.bash ] && . ~/.local/share/interstellar/interstellar.bash'
  touch "$RC"
  bedit() { grep -qxF "$LINE" "$RC" || printf '\n%s\n' "$LINE" >> "$RC"; }
  safe_edit "$RC" "bash -n" bedit
  echo "  ✓ bash  (~/.bashrc, last line; your own prompt is kept unless it's Ubuntu's default)"
fi

if want fish && has fish; then
  mkdir -p "$CFG/fish/conf.d"; cp -f fish/interstellar.fish "$CFG/fish/conf.d/interstellar.fish"
  fish -n "$CFG/fish/conf.d/interstellar.fish" || { rm -f "$CFG/fish/conf.d/interstellar.fish"; echo "  !! fish file failed its check - not installed"; }
  echo "  ✓ fish  (~/.config/fish/conf.d/interstellar.fish)"
fi

if want ksh; then
  LINE='[ -r ~/.local/share/interstellar/interstellar.ksh ] && . ~/.local/share/interstellar/interstellar.ksh'
  for x in ksh mksh; do
    has $x || continue; RC="$HOME/.${x}rc"; touch "$RC"
    grep -qxF "$LINE" "$RC" || printf '%s\n' "$LINE" >> "$RC"; echo "  ✓ $x   (~/.${x}rc)"
  done
fi

if want nushell && has nu; then
  D="$HOME/.local/share/nushell/vendor/autoload"; mkdir -p "$D"; cp -f interstellar.nu "$D/interstellar.nu"; echo "  ✓ nushell  ($D/interstellar.nu)"
fi

echo "  Open a new terminal. Try: tars gargantua · tars endurance · tars tesseract · tars miller · tars say Hello"
