# Interstellar overrides for Powerlevel10k - sourced after ~/.p10k.zsh
# Force every segment color to the Interstellar greens first, so no stock red/yellow/blue is left.
for _p in ${(M)${(k)parameters}:#POWERLEVEL9K_*FOREGROUND}; do typeset -g $_p='#f0b54e'; done
for _p in ${(M)${(k)parameters}:#POWERLEVEL9K_*BACKGROUND}; do typeset -g $_p='#883111'; done
unset _p

typeset -g POWERLEVEL9K_OS_ICON_FOREGROUND='#e7ca98'
typeset -g POWERLEVEL9K_DIR_FOREGROUND='#f0b54e'
typeset -g POWERLEVEL9K_DIR_ANCHOR_FOREGROUND='#e7ca98'
typeset -g POWERLEVEL9K_DIR_SHORTENED_FOREGROUND='#ce4919'
typeset -g POWERLEVEL9K_VCS_CLEAN_FOREGROUND='#f0b653'
typeset -g POWERLEVEL9K_VCS_MODIFIED_FOREGROUND='#e7ca98'
typeset -g POWERLEVEL9K_VCS_UNTRACKED_FOREGROUND='#eb8117'
typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND='#f0b54e'
typeset -g POWERLEVEL9K_PROMPT_CHAR_ERROR_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND='#eeae40'
typeset -g POWERLEVEL9K_STATUS_ERROR_FOREGROUND='#eeae40'
typeset -g POWERLEVEL9K_KUBECONTEXT_DEFAULT_FOREGROUND='#596d90'
typeset -g POWERLEVEL9K_TIME_FOREGROUND='#5b7095'
(( ${+functions[p10k]} )) && p10k reload 2>/dev/null
