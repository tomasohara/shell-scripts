#! /bin/bash
#
# emacs-qd-trans-sp.sh: adhoc script to invoke Emacs w/ ~/.emacs.trans-sp
# TODO: record lookup to file
#
## UPDATE 2026-12-26: support for optional arguments

# Note: uses tpo-invoke-emacs.sh for large font support (e.g., for under UHD).
# Any arguments passed along to emacs.
EMACS="${EMACS:-tpo-invoke-emacs.sh}"
$EMACS -- "$@" --load $HOME/.emacs.trans-sp &
