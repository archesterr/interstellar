# Interstellar for zsh. ~/.zshrc sources this at the very top (above Powerlevel10k's instant prompt).
# Off: `tars off` (reactions) / `tars anim off` (opening animation) / INTERSTELLAR_BANNER=0 (no banner).
[[ -o interactive ]] || return 0
source ~/.local/share/interstellar/interstellar-env.sh
zmodload zsh/datetime 2>/dev/null
typeset -g _INTERSTELLAR_OFF_FILE=${XDG_CONFIG_HOME:-$HOME/.config}/interstellar/off
_interstellar_on() { [[ -z $INTERSTELLAR_OFF && ! -e $_INTERSTELLAR_OFF_FILE ]] }

# unknown command: Interstellar's line, then Ubuntu's own handler (apt suggestions)
if (( $+functions[command_not_found_handler] )) && (( ! $+functions[_interstellar_orig_cnf] )); then
  functions -c command_not_found_handler _interstellar_orig_cnf
fi
command_not_found_handler() {
  _interstellar_on && [[ -t 2 ]] && interstellar react notfound "$1"
  (( $+functions[_interstellar_orig_cnf] )) && _interstellar_orig_cnf "$@"
  return 127
}
typeset -g _interstellar_t0= _interstellar_ran= _interstellar_cmd=
_interstellar_preexec() {
  _interstellar_on || return 0
  _interstellar_cmd=$1 _interstellar_t0=$EPOCHSECONDS _interstellar_ran=1
  [[ -t 1 ]] && case $1 in "git push"*|ssh\ *|"kubectl delete"*|"rm -rf"*|"rm -fr"*) interstellar react pre "$1" ;; esac
}
_interstellar_precmd() {
  local rc=$?                                 # first statement: keeps the exit status for prompts that show it
  if [[ -n $_interstellar_ran && -t 1 ]] && _interstellar_on; then
    local dt=$(( EPOCHSECONDS - ${_interstellar_t0:-$EPOCHSECONDS} ))
    if (( rc >= 2 && rc != 127 && rc != 130 && rc != 141 && rc != 148 )); then interstellar react fail $rc $dt "$_interstellar_cmd"
    elif (( rc == 0 && dt >= 15 )); then interstellar react done $dt "$_interstellar_cmd"
    elif (( rc != 0 && rc != 130 && dt >= 60 )); then interstellar react fail $rc $dt "$_interstellar_cmd"; fi
  fi
  _interstellar_ran=
  return $rc
}
autoload -Uz add-zsh-hook
add-zsh-hook -d preexec _interstellar_preexec 2>/dev/null; add-zsh-hook preexec _interstellar_preexec
precmd_functions=(_interstellar_precmd ${precmd_functions:#_interstellar_precmd})

_interstellar_bye() { _interstellar_on && [[ -t 1 ]] && interstellar farewell }      # closing motion
add-zsh-hook zshexit _interstellar_bye

# colors: completion lists, zsh-syntax-highlighting, autosuggestions
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
typeset -gA ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES+=(
  default 'fg=#c5cad0' unknown-token 'fg=#798391,underline' reserved-word 'fg=#eb8117' alias 'fg=#eeae40'
  builtin 'fg=#eeae40' function 'fg=#eeae40' command 'fg=#eeae40' precommand 'fg=#f0b54e,underline'
  commandseparator 'fg=#ce4919' path 'fg=#e7ca98,underline' globbing 'fg=#e7ca98' history-expansion 'fg=#f0b653'
  single-hyphen-option 'fg=#f0b653' double-hyphen-option 'fg=#f0b653' single-quoted-argument 'fg=#f0b54e'
  double-quoted-argument 'fg=#f0b54e' dollar-quoted-argument 'fg=#f0b54e' dollar-double-quoted-argument 'fg=#e7ca98'
  back-double-quoted-argument 'fg=#e7ca98' redirection 'fg=#f0b653' comment 'fg=#475773' assign 'fg=#c5cad0'
  suffix-alias 'fg=#eeae40' named-fd 'fg=#f0b653' numeric-fd 'fg=#f0b653'
)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#475773'

[[ ${INTERSTELLAR_BANNER:-1} != 0 && -t 1 ]] && interstellar banner
