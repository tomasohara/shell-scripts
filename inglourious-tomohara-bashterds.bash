#! /usr/bin/env bash
# -*- coding: utf-8 -*-
#
# inglourious-tomohara-bashterds.bash: 
#
# Particularly idiosyncratic aliases and settings previously in tomohara-aliases.bash
# and related files.
#
# Notes:
# - Aliases here are subject to Tom's whims, so less tested, etc.
# - Title via GPT-6.3-Astra (see https://en.wikipedia.org/wiki/Inglourious_Basterds).
# - Assumes other *tomohara*.bash files already sourced.
#
# TODO:
# - P3: Retire stuff not likely to be used even occasionally.
#

#...............................................................................
# Initialization

# For debugging: Uncomment the following line(s)
(( DEBUG_LEVEL >= 6 )) && echo in "${BASH_SOURCE[0]}" 1>&2

# Warn if supporting aliases not defined
if [[ "$(type show-macros-proper 2>&1 || true)" =~ not.found ]]; then
    echo "Warning: source tomohara-aliases.bash, etc. before $(basename "${BASH_SOURCE[0]}")"
fi
startup-trace-debug post-init in "${BASH_SOURCE[0]}"

#...............................................................................
# Multilingual
# TODO: put other common ones from do_setup.sh here

# Notes:
# - Aliases for emacs-qd-trans-sp.sh, which opens an Emacs terminal for running ye olde Quick-N-dirty Spanish word translator.
# - ed-trans-sp is used for consistency with recent aliases for editing info (ed-past-info for past-info.odt and ed-tomas for tomas.odt.
# - TODO: rename ed-tomas, as doc generalized to be a Spanish cheatsheet.
# - TODO: * Add hook(s) into Google and/or Bing translators!
## OLD: alias emacs-qd-trans-sp='pushd ${MULTILINGUAL_DIR:-"$TOM_DIR/multilingual"}; ./emacs-qd-trans-sp.sh; popd'
function emacs-qd-trans-sp {
    pushd-q "${MULTILINGUAL_DIR:-"$TOM_DIR/multilingual"}" || unexpected-error
    emacs-qd-trans-sp.sh "$@";
    popd-q || unexpected-error
}
alias em-trans-sp=emacs-qd-trans-sp
alias ed-trans-sp=em-trans-sp

#...............................................................................
# Organizer

function ed-past-info { em-dir ~/organizer/past-info.txt "$@"; }
alias em-past-info=ed-past-info
function ed-tomas { start.sh "$@" ~/organizer/tomas.odt; }
alias em-tomas=ed-tomas

#...............................................................................
# Cleanup: do end processing

startup-trace-debug out "${BASH_SOURCE[0]}"
