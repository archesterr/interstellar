# Interstellar for bash. ~/.bashrc sources this.
# Off: `tars off` (reactions) / `tars anim off` (opening animation) / INTERSTELLAR_BANNER=0 (no banner) / INTERSTELLAR_PROMPT=0 (keep your prompt).
case $- in *i*) ;; *) return 0 ;; esac
. ~/.local/share/interstellar/interstellar-env.sh
_INTERSTELLAR_OFF_FILE=${XDG_CONFIG_HOME:-$HOME/.config}/interstellar/off
_interstellar_on() { [[ -z ${INTERSTELLAR_OFF:-} && ! -e $_INTERSTELLAR_OFF_FILE ]]; }

# unknown command: Interstellar's line, then Ubuntu's own handler (apt suggestions)
if declare -F command_not_found_handle >/dev/null && ! declare -F _interstellar_orig_cnf >/dev/null; then
  eval "_interstellar_orig_cnf()$(declare -f command_not_found_handle | tail -n +2)"
fi
command_not_found_handle() {
  _interstellar_on && [[ -t 2 ]] && interstellar react notfound "$1"
  if declare -F _interstellar_orig_cnf >/dev/null; then _interstellar_orig_cnf "$@"; else printf '%s: command not found\n' "$1" >&2; fi
  return 127
}

# before / after each command (works alongside bash-preexec, starship and friends)
_interstellar_t0= _interstellar_ran= _interstellar_ready= _interstellar_cmd=
_interstellar_preexec() {
  _interstellar_on || return 0
  _interstellar_cmd=$1 _interstellar_t0=$SECONDS _interstellar_ran=1
  [[ -t 1 ]] && case $1 in "git push"*|ssh\ *|"kubectl delete"*|"rm -rf"*|"rm -fr"*) interstellar react pre "$1" ;; esac
}
_interstellar_precmd() {
  local rc=$?                                 # first statement: the next PROMPT_COMMAND parts still see the exit status
  if [[ -n $_interstellar_ran && -t 1 ]] && _interstellar_on; then
    local dt=$(( SECONDS - ${_interstellar_t0:-$SECONDS} ))
    if (( rc >= 2 && rc != 127 && rc != 130 && rc != 141 && rc != 148 )); then interstellar react fail $rc $dt "$_interstellar_cmd"
    elif (( rc == 0 && dt >= 15 )); then interstellar react done $dt "$_interstellar_cmd"
    elif (( rc != 0 && rc != 130 && dt >= 60 )); then interstellar react fail $rc $dt "$_interstellar_cmd"; fi
  fi
  _interstellar_ran=
  return $rc
}
if [[ -n ${bash_preexec_imported:-}${__bp_imported:-} ]]; then          # bash-preexec is loaded: use its hooks
  preexec_functions+=(_interstellar_preexec); _interstellar_ready=; precmd_functions=(_interstellar_precmd "${precmd_functions[@]}")
else
  _interstellar_debug() {                                                        # first command after a prompt = the user's command
    [[ -n $_interstellar_ready && -z ${COMP_LINE:-} ]] || return 0
    _interstellar_ready=
    [[ $BASH_COMMAND == _interstellar_* ]] && return 0                             # empty Enter: only the prompt hooks ran
    _interstellar_preexec "$BASH_COMMAND"
  }
  _interstellar_arm() { _interstellar_ready=1; }
  [[ -z $(trap -p DEBUG) ]] && trap '_interstellar_debug' DEBUG                  # never replace someone else's DEBUG trap
  if [[ $(declare -p PROMPT_COMMAND 2>/dev/null) == "declare -a"* ]]; then PROMPT_COMMAND=(_interstellar_precmd "${PROMPT_COMMAND[@]}" _interstellar_arm)
  else PROMPT_COMMAND="_interstellar_precmd${PROMPT_COMMAND:+;$PROMPT_COMMAND};_interstellar_arm"; fi
fi

# amber prompt, only if you still have Ubuntu's default one (user@host:dir$)
if [[ ${INTERSTELLAR_PROMPT:-1} != 0 && $PS1 == *'\u@\h'* ]]; then
  _interstellar_git() { local b; b=$(git symbolic-ref --short HEAD 2>/dev/null) && printf ' \001\033[38;2;235;129;23m\002 %s' "$b"; }
  PS1='\[\033[38;2;206;73;25m\]╭─\[\033[1;38;2;238;174;64m\]◆ \u\[\033[0;38;2;66;81;107m\] in \[\033[38;2;231;202;152m\]\w$(_interstellar_git)\n\[\033[38;2;206;73;25m\]╰─\[\033[38;2;238;174;64m\]❯\[\033[0m\] '
fi
[[ -z $(trap -p EXIT) ]] && trap '_interstellar_on && [[ -t 1 ]] && interstellar farewell' EXIT      # closing motion; never replaces a trap of yours
bind 'set colored-stats on' 2>/dev/null; bind 'set colored-completion-prefix on' 2>/dev/null

[[ ${INTERSTELLAR_BANNER:-1} != 0 && -t 1 ]] && interstellar banner
