# Interstellar for fish. Installed as ~/.config/fish/conf.d/interstellar.fish
# Off: `tars off` (reactions) / `tars anim off` (opening animation) / set -U INTERSTELLAR_BANNER 0 (no banner).
status is-interactive; or exit
function interstellar; test -x ~/.local/share/interstellar/interstellar; or return 0; ~/.local/share/interstellar/interstellar $argv; end
function tars; test -x ~/.local/share/interstellar/interstellar; or return 0; ~/.local/share/interstellar/interstellar $argv; end
function __interstellar_on; test -z "$INTERSTELLAR_OFF"; and not test -e (set -q XDG_CONFIG_HOME; and echo $XDG_CONFIG_HOME; or echo ~/.config)/interstellar/off; end

# colors: ls, grep, man/less, fzf, sudo, and fish's own syntax colors (this session only, your saved ones stay)
set -gx LS_COLORS (sh -c '. ~/.local/share/interstellar/interstellar-env.sh; printf %s "$LS_COLORS"')
set -gx GREP_COLORS 'mt=1;38;2;238;174;64:fn=38;2;235;129;23:ln=38;2;206;73;25:bn=38;2;206;73;25:se=38;2;164;58;20'
set -q SUDO_PROMPT; or set -gx SUDO_PROMPT (printf '\e[38;2;240;181;78m◆ TARS: authorization required. Password for %%p: \e[0m')
set -gx LESS_TERMCAP_mb (printf '\e[1;38;2;238;174;64m'); set -gx LESS_TERMCAP_md (printf '\e[1;38;2;238;174;64m'); set -gx LESS_TERMCAP_me (printf '\e[0m')
set -gx LESS_TERMCAP_so (printf '\e[38;2;8;9;12;48;2;235;129;23m'); set -gx LESS_TERMCAP_se (printf '\e[0m')
set -gx LESS_TERMCAP_us (printf '\e[4;38;2;231;202;152m'); set -gx LESS_TERMCAP_ue (printf '\e[0m')
string match -q '*eeae40*' -- "$FZF_DEFAULT_OPTS"; or set -gx FZF_DEFAULT_OPTS "$FZF_DEFAULT_OPTS --color=bg:-1,fg:#c5cad0,hl:#eeae40,fg+:#edd7b0,bg+:#883111,hl+:#f0b54e,info:#eb8117,prompt:#eeae40,pointer:#eeae40,marker:#f0b653,spinner:#ce4919,header:#dc4e1b,border:#a43a14"
set -g fish_color_command eeae40; set -g fish_color_keyword eb8117; set -g fish_color_quote f0b54e
set -g fish_color_redirection f0b653; set -g fish_color_end ce4919; set -g fish_color_error 798391 --underline
set -g fish_color_param c5cad0; set -g fish_color_option f0b653; set -g fish_color_comment 475773
set -g fish_color_operator e7ca98; set -g fish_color_escape e7ca98; set -g fish_color_autosuggestion 475773
set -g fish_color_valid_path --underline; set -g fish_color_cwd e7ca98; set -g fish_color_user eeae40
set -g fish_color_host eb8117; set -g fish_color_search_match --background=883111; set -g fish_color_selection --background=a43a14
set -g fish_pager_color_prefix eeae40; set -g fish_pager_color_completion c5cad0; set -g fish_pager_color_description 596d90
set -g fish_color_status f0b54e

# unknown command: Interstellar's line, then fish's / Ubuntu's own handler
functions -q __interstellar_orig_cnf; or functions -q fish_command_not_found; and functions -c fish_command_not_found __interstellar_orig_cnf
function fish_command_not_found
    __interstellar_on; and isatty stderr; and interstellar react notfound $argv[1]
    functions -q __interstellar_orig_cnf; and __interstellar_orig_cnf $argv; or printf '%s: command not found\n' $argv[1] >&2
end
function __interstellar_preexec --on-event fish_preexec
    __interstellar_on; and isatty stdout; or return
    string match -qr '^(git push|ssh |kubectl delete|rm -rf|rm -fr)' -- $argv[1]; and interstellar react pre $argv[1]
end
function __interstellar_postexec --on-event fish_postexec
    set -l rc $status
    __interstellar_on; and isatty stdout; or return
    if test $rc -ge 2; and not contains $rc 127 130 141 148
        interstellar react fail $rc (math -s0 $CMD_DURATION / 1000) $argv[1]
    else if test $rc -eq 0; and test "$CMD_DURATION" -ge 15000
        interstellar react done (math -s0 $CMD_DURATION / 1000) $argv[1]
    else if test $rc -ne 0; and test $rc -ne 130; and test "$CMD_DURATION" -ge 60000
        interstellar react fail $rc (math -s0 $CMD_DURATION / 1000) $argv[1]
    end
end

# the banner replaces fish's greeting
set -g fish_greeting
test "$INTERSTELLAR_BANNER" != 0; and isatty stdout; and interstellar banner
# closing motion
function __interstellar_bye --on-event fish_exit; __interstellar_on; and isatty stdout; and interstellar farewell; end
