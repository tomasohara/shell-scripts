# idiosyncratic settings for user tomohara
#
# note:
# - New place for settings previously put in tomohara-aliases.bash.
# - This mainly is for enironment variables, Bash variables and other settings
#   not directly related to aliases or functions.
# - Selectively ignore following shellcheck warnings
#    -- SC2155: Declare and assign separately to avoid masking return values
#    -- SCnnnn: ...
# TODO:
# - ** Move misc. settings from .bashrc and tomohara-aliases.bash here.
# - Flesh out.
#
# TODO3:
# - Document system env vars:
#   HOSTNAME: Bash builtin for system's network hostname 
#   OSTYPE: Bash builtin for operating system
#   etc.
#   See https://www.gnu.org/software/bash/manual/bash.html#Bash-Variables
#
## UPDATE 2026-12-16: makes env var references strict

# Ensure OSTYPE is environment variable for script usage
if [ "$(printenv OSTYPE)" = "" ]; then
    export OSTYPE="${OSTYPE:-}";
fi

# Fixup for Linux OSTYPE setting (likewise for solaris)
# TODO: use ${OSTYPE/[0-9]*/}
OSTYPE_BRIEF="${OSTYPE:-}"
case "${OSTYPE_BRIEF}" in
    linux*) export OSTYPE_BRIEF=linux; ;;
    cygwin*) export OSTYPE_BRIEF=cygwin; ;;
    solaris*) export OSTYPE_BRIEF=solaris;  alias printenv='printenv.sh' ;;
    darwin*) export OSTYPE_BRIEF=mac-os;  ;;
    *) echo "Warning: unknown OS type ($OSTYPE)"; ;;
esac

# Add directories to path: ./bin, ./bin/<OS>
# TODO: develop a function for doing this
if [ "$(printenv PATH | $GREP "${TOM_BIN:-}":)" = "" ]; then
   export PATH="$TOM_BIN:$PATH"
fi
if [ "$(printenv PATH | $GREP "$TOM_BIN/${OSTYPE_BRIEF}":)" = "" ]; then
   export PATH="$TOM_BIN/${OSTYPE_BRIEF}:$PATH"
fi
# TODO: make optional & put append-path later to account for later PERLLIB changes
append-path "${PERLLIB:-}"
## OLD (see below): prepend-path "$HOME/python/Mezcla/mezcla"
append-path "$HOME/python"
append-path "$TOM_BIN/adhoc"
append-path "$TOM_BIN/archive"
append-path "$TOM_BIN/examples"
append-path-warn "$HOME/.local/bin"
# Put current directory at end of path; can be overwritting with ./ prefix
export PATH="$PATH:."

# Note: ~/lib only used to augment existing library, not pre-empt
## OLD: export LD_LIBRARY_PATH=$LD_LIBRARY_PATH:$HOME/lib:$HOME/lib/linux
export LD_LIBRARY_PATH="$LD_LIBRARY_PATH:$HOME/lib:$HOME/lib/$OSTYPE_BRIEF"

# Setup pythonpath to include .. for sake of testing
## OLD: export PYTHONPATH="$PYTHONPATH:.."
# note: '.' & '..' put at end to avoid unexpected conflicts with scripts like common.py
export PYTHONPATH="src:$PYTHONPATH:.:.."

# Define HOST_NICKNAME from ~/.host-nickname if unset or the default
## TODO3: document home dir settings file: ~/.host-nickname
if [[ ("${HOST_NICKNAME:-}" = "") || ("${HOST_NICKNAME:-}" = "tpo-host") ]]; then
    ## OLD: export HOST_NICKNAME="$(cat ~/.host-nickname 2> /dev/null | grep -v '^#')";
    # shellcheck disable=SC2155
    export HOST_NICKNAME="$(grep -v '^#' ~/.host-nickname 2> /dev/null)";
fi

# Python stuff
## OLD: prepend-path "$HOME/python/Mezcla/mezcla"
## OLD: add-python-path "$HOME/python/Mezcla/mezcla"
## OLD: add-python-path "$HOME/Mezcla/mezcla"
# NOTE: Accounts for case-sensitivity differences in mezcla's repo and package dirs;
# traditionally, ~/Mezcla was the repo; and, ~/mezcla was the package dir.
if [ "$(under-cygwin)" = "1" ]; then
    # Windows is case-insensitive by default so Mezcla-repo used for root dir.
    add-python-path "$HOME/Mezcla-repo/mezcla"
else
    # Under case-sensitive Linux & MacOS, ~/Mezcla is the root, and ~/mezcla the package.
    add-python-path "$HOME/Mezcla/mezcla"
fi
## OLD: append-path "$HOME/mezcla-tom/examples:$HOME/python/examples:$TOM_BIN/bruno"
append-path "$HOME/Mezcla/mezcla/examples"
append-path "$HOME/Mezcla/tools"
#
# HACK: make sure ~/mezcla-tom used if available
if [ -e "$HOME/mezcla-tom" ]; then add-python-path "$HOME/mezcla-tom"; fi
#
# Make sure gradio apps accessible in local net
# See https://superuser.com/questions/949428/whats-the-difference-between-127-0-0-1-and-0-0-0-0.
## OLD: export GRADIO_SERVER_NAME=0.0.0.0
export GRADIO_SERVER_NAME="$HOSTNAME.local"
#
# Mezcla stuff
cond-export BRIEF_USAGE 1               # running w/o args shows usage line
cond-export TRACE_INVOCATION 1          # trace script invocation argv
cond-export DISABLE_RECURSIVE_DELETE 1  # don't allow rm -r during cleanup
## OLD: cond-export SKIP_EXPECTED_ERRORS 1      # skip pytests known to fail (e.g., to filter error messages from check-errors)
#
# Testing stuff:
# pytest options: --vv: doubly verbose; --capture=no: don't capture stderr; -rA: report all
## OLD: cond-export PYTEST_OPTIONS "-vv --capture=no -rA"
cond-export PYTEST_OPTS "-vv --capture=no -rA"

# Enable timestamp preservation during git-update alias operations (n.b., stash pop quirk)
cond-export PRESERVE_GIT_STASH 1
# TODO4: get default via git-aliases.bash (e.g., via new git-log-dir-alias)
cond-export GIT_LOG_DIR log-files

# Misc bash options
# make file globs cases insensitve
# note: also include 'set completion-ignore-case on' in ~/.inputrc (see http://www.cygwin.com/cygwin-ug-net/setup-files.html)
shopt -s nocaseglob
#
# Have less handle unicode (avoids reverse video display of hex, such as for non-breaking space U+FEFF)
export LESSCHARSET=utf-8
# Also have it display binary characters  as underline instead of reverse video (i.e., standout)
export LESSBINFMT="*u<%02X>"
## NOTE: disabled to avoid silly MacOS issues which uses old Bash
## OLD: export SHELL="/bin/bash"

# Temp directory overrides (n.b., a little redundant w/ tomohara-aliases.bash).
# Note:
# - TEMP: useful temporary files (e.g., testing trace files)
# - TMP: arbitrary temporary files (e.g., Unix default)
# - TMPDIR: alias for TMP (n.b., stricty speaking, the preferred setting)
# - See https://docs.python.org/3/library/tempfile.html.
# - Also see tomohara-aliases.bash and ~/.bash_profile.
## OLD:
## ## HACK: don't allow /tmp for TMP or TMPDIR (for persistence)
## if [ "${TMP:-}" = "/tmp" ]; then export TMP="$TEMP/tmp"; fi
## if [ "${TMPDIR:-}" = "/tmp" ]; then export TMPDIR="$TEMP/tmp"; fi
## NOTE: just outputs debug trace (in support of transition from forced remapping)
if [ "${TMP:-}" = "/tmp" ]; then startup-trace FYI: consider export TMP="$TEMP/tmp"; fi
if [ "${TMPDIR:-}" = "/tmp" ]; then startup-trace FYI: consider export TMPDIR="$TEMP/tmp"; fi
## OLD: mkdir -p "${TEMP:-}" "${TMP:-}" "${TMPDIR:-}"

# Don't enable default .bashrc settings
cond-export SKIP_DEFAULT_BASHRC 1
# Don't enable tab completion (n.b., due to slow init)
cond-export SKIP_TAB_COMPLETION 1
# Invoke image viewer after renaming snapshots
cond-export RENAME_SNAPSHOT_PREVIEW 1
# Get rid of (mostly) nitpicking shellcheck warnings
# See shell-check function comments for synopsis.
cond-export SHELL_CHECK_EXCLUDE "SC1090,SC1091,SC2004,SC2009,SC2012,SC2119,SC2120,SC2129,SC2155,SC2164,SC2181,SC2196,SC2219,SC2230"

# Get idiosyncratic aliases
conditional-source "$TOM_BIN/tomohara-proper-aliases.bash"

# xterm window support
cond-export XTERM_SHOW_PID 1

# User-specific mount directory
cond-export MNT /media/"${USER:-}"

# Use native KDE open dialogs (e.g., for recent files feature)
# TODO2: put in user-specific settings (e.g., ~/.local/sell-scripts-settings.bash)
cond-export GTK_USE_PORTAL 1

# Emacs stuff
# use emacs with crontab
## TODO: export EDITOR="emacs -nw"
export EDITOR="emacs"

# Other default programs (e.g., for use with start.sh)
export BROWSER="google-chrome"

# Perl stuff
cond-export PERL_RANDOM_SEED 122949823   # 7 millionth prime

# Linux stuff
## OLD:
if [ "$(under-linux)" = "1" ]; then
    cond-export WNSEARCHDIR /usr/share/wordnet
elif [ "$(under-cygwin)" = "1" ]; then
    cond-export WNSEARCHDIR /lib/wnres/dict
fi
if [ "${DOMAIN_NAME:-}" = "" ]; then
    # shellcheck disable=SC2155
    # TODO: cond-export
    export DOMAIN_NAME=$(domainname.sh);
fi
