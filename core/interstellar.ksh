# Interstellar for ksh93 and mksh. ~/.kshrc / ~/.mkshrc source this.
case $- in *i*) ;; *) return 0 ;; esac
. ~/.local/share/interstellar/interstellar-env.sh
trap '[ -t 1 ] && interstellar farewell' EXIT
[ "${INTERSTELLAR_BANNER:-1}" != 0 ] && [ -t 1 ] && interstellar banner
