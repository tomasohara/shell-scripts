#! /usr/bin/env bash
#
# Aliases for Git source control (see https://git-scm.com). For the most part, these
# composite operations such as git-update-commit-push. In some cases, the aliases are
# a thin wrapper around the git command of the same name, such as creating log files
# named accordingly.
#
# Warning: This script is currently tied too much to my aliases (tomohara-aliases.bash),
# which are currently getting overhauled.
#
# Usage example(s):
#   source git-aliases.bash
#
#   git-template                     # show detailed usage template
#
#   git-update-plus                  # git-pull with stashed changes
#
#   git-commit-and-push file...      # commits file and pushes to remote
#...............................................................................
# Notes:
#
# - Aliases names git-xyz-plus add funcitonality to the underlying command,
#   such as to supply default arguments (e.g., --name-status for log).
# - Those named git-xyz-alias are just thin wrappers around the command,
#   such as to save output to file (e.g., _git-status-ddMMyy-hhmm-hex.log).
# - [Deprecated] Credentials can be taken from project specific file (_my-git-credentials-etc.bash.list)
#
#     GIT_USER=username
#     GIT_TOKEN=personal_access_token
#
#     *** Warning: This is not secure, and should be avoided in multi-user environments. ***
#
# - [New] To use platform-native data stores to control sensitive information:
#   https://github.com/GitCredentialManager/git-credential-manager
#
# - [Old] Alternatively, git caching is used via
#     ~/.git-credentials
#   See https://git-scm.com/book/en/v2/Git-Tools-Credential-Storage.
#
# - Configuration needed for using stored credentials (~/.gitconfig):
#
#   [credential]
#   helper = store
#
# - To squalsh shellcheck warning and to help against inadvertant changes,
#   declarations are separate from assignment involving commands. For example,
#      local log=$(get-temp-log-name "update")
#      =>
#      local log
#      log=$(get-temp-log-name "update")
#   See https://unix.stackexchange.com/questions/506352/bash-what-does-masking-return-values-mean. Of course, shellcheck should be refined to check for $?, but
#   that might take a while.
#
# - Git updates optionally preserves the timestamps if PRESERVE_GIT_STASH env-var is 1 (TODO: rename to something like PRESERVE_GIT_STASH_TIMESTAMPS):
#   export PRESERVE_GIT_STASH=1
#
# - Most aliases start with git- for sake of tab completion. A suffix is added when there might be confusion.
#
# - Environment options:
#   PRESERVE_GIT_STASH           preserve timestamps of stashed files
#   UNSAFE_GIT_CREDENTIALS       use old-style credentials file
#   -- internal
#      GIT_MESSAGE               message for update (TODO: rework to use optional arg)
#   -- obsolete
#      GIT_USER                  user ID for authentication
#      GIT_TOKEN                 user token from Github
#   GIT_AUTO_NEXT                automatically proceed with next checkin
#   GIT_FORCE                    force an operation (e.g., git add ignored file)
#   GIT_IGNORE                   ignore errors in operations, such as invalid filename. )This is used when too many files to specify individually.)
#   GIT_LOG_DIR                  where to put command logs (e.g, log-files)
#   GIT_NO_CONFIRM               omit confirmation (used is automated tests)
#   GIT_SKIP_ADD                 skip implicit 'git add' in git-add-commit-push
#   GIT_SKIP_PUSH                skip 'git push' after commit
#   GIT_TEST_MESSAGE             commit message if GIT_NO_CONFIRM used
#   GIT_TIME_DIFF                add time difference to output (n.b., poor man's profiler)
#   PAGER                        less (or more)
#
# - maldito shellcheck:
#   SC1090 [ShellCheck can't follow non-constant source]
#   SC2002 [Useless cat. Consider 'cmd < file | ..' or 'cmd file | ..' instead]
#   SC2016 [Expressions don't expand in single, use double]
#   SC2028 [Echo may not expand escape sequences. Use printf.]
#   SC2086 [Double quote to prevent globbing and word splitting]
# - most are addressed individually, excepting:
#   shellcheck disable=SC1090
#
# - By the way, "maldito" is Spanish for "damn", which is a mild expletive in English.
#................................................................................
# Examples:
# TODO2: show the corresponding alias; also move git-mv example later to this section)
# - Update
#     git stash;  git pull --all;  git stash pop
# - Commit changes
#     git add tomohara-aliases.bash;  git commit -m "reconciliation";  git push
# - Delete merge state (to allow update)
#     git reset --hard HEAD
#...............................................................................
# via https://stackoverflow.com/questions/10169328/git-your-branch-is-ahead-of-origin-master-by-1-commit:
#
# The order of operations is:
#
# [0. Make your change.]
# 1. git add - this stages your changes for committing
# 2. git commit - this commits your staged changes locally
# 3. git push - this pushes your committed changes to a remote
#...............................................................................
# based on https://stackoverflow.com/questions/2641146/handling-file-renames-in-git:
#
# 1: rename the file from old-file to new-file
#     git mv old-file new-file
# 1.5 mark old file as changed
#     git add old-file
# 2: commit and add comments
#     git commit -m "renamed old-file to new-file"
# 3: push this change to the remote server
#     git push
#................................................................................
# Deleting file from repo:
#   git rm old-file
#   git commit -m "deleted old-file"
#   git push
#
# See https://stackoverflow.com/questions/2047465/how-do-i-delete-a-file-from-a-git-repository.
#...............................................................................
# Steps in fleshing out empty repo (just created via Github)
#  - via https://github.com/tomasohara/temporary-repo:
#    …or create a new repository on the command line
#    echo "# temporary-repo" >> README.md
#    git init
#    git add README.md
#    git commit -m "first commit"
#    git branch -M main
#    git remote add origin https://github.com/tomasohara/temporary-repo.git
#    git push -u origin main
#................................................................................
# Aliases from tomohara-aliaes.bash:
#-------------------------------------------------------------------------------
# TODO:
# - ** TODO: diagnose problem with git checkin for simple_batspp.py [Fri 15 Jul 22].
# - * Get a git guru to critique (e.g., how to make more standard)!
# - Add an option for verbose tracing (and for quiet mode).
# - Simplify environment-based variable initializations using "${ENV:-default}" approach.
# - Remove extraneous semicolons at end of commands.
#
# TODO1:
# - Filter miscellaneous output from git command execution (e.g., "enumerating objects"
#   from git-update-commit-push), such as by just showing 'issuing' output.
#
# TODO2:
# - Make sure -- used throughout to separate filenames from revision specs:
#     Use '--' to separate paths from revisions, like this:
#     'git <command> [<revision>...] -- [<file>...]'
#
# TODO3:
# - Fix issues noted under docs/claude-git-alias-quirks-nov2026.txt.
#
## UPDATE 2026-12-26: refines git-move-to-dir; makes parameter references strict; fixes echo-plus
## UPDATE 2026-12-24: adds spaces after filename in templates (to avoid concatenation)
## UPDATE 2026-12-17: makes env var references strict
## UPDATE 2026-10-25: adds dynamic env. lookup for GIT_DRY and GIT_NO_CONFIRM.
## UPDATE 09 Aug 26: tags long-standing issues: see "quirk/bug"

## DEBUG: echo "in ${BASH_SOURCE[0]}"

#................................................................................
# Constants

## OLD: egrep="grep --extended-regexp"
function egrep-wrapper { grep --extended-regexp "$@"; }
PERL="perl -Ssw"     # S: find in path; s: enable switches; w: show warnings

# Functions for dynamic GIT-related env lookup
# note: needed because git-aliases.bash gets sourced
# TODO2: use different naming convention to avoid confusion
function GIT_DRY { echo "${GIT_DRY:-0}"; }
function GIT_NO_CONFIRM { echo "${GIT_NO_CONFIRM:-${GIT_DRY:-}}"; }

#................................................................................
# Aliases

# git: wrapper for blocking commands in dry-run mode
function git {
    if [ "$(GIT_DRY)" == "1" ]; then
        echo "# git " "$@";
    else
        command git "$@";
    fi
}

# echo-plus(arg, ...): wrapper around echo command with ARG, used for optional diagnostics.
# For example, when GIT_TIME_DIFF set, this shows time since last command.
# Warning: *** Intended for output at various milestones so that time diff meaningful;
# however, as it might lead to evaluation issues due to interpolation or eval,
# plain echo should be used instead (e.g., git-checkin-single-template and supporting macros).
# note: via Codex 5.3
#
# note: integral time in seconds and nanoseconds with implicit decimal
# TODO2: use decimal and add helper function
last_time_ns=$(date +%s%N)
#
function echo-plus {
    local now_ns diff_ns sec nsec diff
    ## BAD: declare -f last_time_ns
    declare -g last_time_ns
    local use_git_time_diff="${GIT_TIME_DIFF:-0}"
    ## DEBUG: trace-vars use_git_time_diff

    if [ "$use_git_time_diff" != "0" ]; then
        now_ns=$(date +%s%N)

        if [[ -n "${last_time_ns:-0}" ]]; then
            diff_ns=$(( now_ns - last_time_ns ))
            sec=$(( diff_ns / 1000000000 ))
            nsec=$(( diff_ns % 1000000000 ))
            printf -v diff '%d.%09d' "$sec" "$nsec"
        else
            diff="0.000000000"
        fi

        # Note: Uses stderr for diagnostics to avoid incorporation into templates
        ## BAD: command echo "$@" "[diff=${diff}s]"
        command echo "$@"
        command echo -e "\t[diff=${diff}s]" 1>&2
        # optional extra diagnostics:
        # command echo -e "time_ns=$now_ns\nlast_ns=${last_time_ns:-<unset>}\ndiff=$diff" >&2

        last_time_ns=$now_ns
    else
        command echo "$@"
    fi
}

# git-pause-for-enter(): print message and wait for user to press enter
# TODO: extend to press-any-key; see
#    https://unix.stackexchange.com/questions/293940/how-can-i-make-press-any-key-to-continue
# TODO3?: use /dev/tty to prevent silent pass through (see pause-for-enter in tomohara-aliases.bash)
function git-pause-for-enter () {
    local message="${1:-}"
    ## TODO2: add "enter or ^C" to user message
    if [ "$message" = "" ]; then message="Press enter to continue"; fi
    # Maldito shellcheck: SC2162 [read without -r will mangle backslashes].
    # shellcheck disable=SC2162
    if [ "$(GIT_NO_CONFIRM)" = "1" ]; then
        echo-plus "GIT_NO_CONFIRM set to 1, so skipping confirmation"
    else 
        read -p "$message "
    fi
}

# downcase-stdin-alias: return stdin made lowercase
function downcase-stdin-alias () 
{ 
    perl -pe "use open ':std', ':encoding(UTF-8)'; s/.*/\L$&/;"
}

# quiet-unalias-alias(name): undefines NAME alias w/o error message
# NOTE: used during transition from an alias proper to a function
# TODO: add clear-and-redefine-aliases function elsewhere to address this
function quiet-unalias-alias {
    unalias "$@" 2> /dev/null || true;
}

# alias-function(name, command, ...): define NAME alias via function def w/ COMMAND ...
# NOTE: This is a simplified version of simple-alias-fn from tomohara-aliases.bash
# intended as replacement for 'alias name=command' usages.
# It takes the alias name and a command, appending "$@" to the command.
function alias-function {
    local alias="${1:-}"
    shift
    local command="$*"
    eval "function $alias { $command" '"$@"' "; }"
}

# indent-text([filename]): indent text in input by 4 spaces
# echo "some text" | indent-text => "    some text"
# note: ignores SC2120 [[function] references arguments, but none are ever passed]
# shellcheck disable=SC2120
function indent-text {
    perl -pe "s/^/    /;" "$@";
}

function unexpected-error {
    : "Helper for unexpected error condition in function"
    echo "Unexpected error in ${FUNCNAME[1]}";
}

# HACK: wrapper around check_errors.perl w/ new QUIET option
function get-log-errors () { (QUIET=1 DEBUG_LEVEL=1 ${PERL:-} check_errors.perl -context=5 "$@") 2>&1; }

#................................................................................

# get-temp-log-name([label=temp]: Return unique file name of the form _git-LABEL-MMDDYY-HHMM-NNN.log
# note: the temp file gets created
#
function get-temp-log-name {
    local label=${1:-temp}
    local now_mmddyyhhmm
    # note: done each time in case user cd's to a different directory
    ## NOTE: global so that default stored in environment
    declare -g GIT_LOG_DIR
    GIT_LOG_DIR="${GIT_LOG_DIR:-./log-files}"
    mkdir --parents "${GIT_LOG_DIR:-}"
    now_mmddyyhhmm=$(date '+%d%b%y-%H%M' | downcase-stdin-alias);
    # TODO: use integral suffix (not hex)
    local log_file
    log_file=$(mktemp "${GIT_LOG_DIR:-}/_git-$label-${now_mmddyyhhmm}-XXX.log")
    # note: renames existing temp file (MacOs quirk/bug)
    if [ -s "${log_file}" ]; then
        echo-plus "FYI: applying get-temp-log-name workaround"
        rename-with-file-date "$log_file"
        touch "$log_file"
    fi
    echo-plus "$log_file"
}

# git-alias-review-log(file): review log FILE checking for common errors
# note: returns non-zero status code upon likely error (using heuristics in check_errors.perl)
function git-alias-review-log {
    local status=0
    local log="${1:-}"
    local errors
    errors=$(get-log-errors "$log")
    if [ "$errors" != "" ]; then
        echo-plus "*** Error(s):"
        echo-plus "$errors"
        local status=1
    fi
    ## TODO3: use ellipses when info truncated
    tail "$log" | cat | truncate-width;
    return $status
}

# git-is-repo-accessible(): returns true if current directory is a fully accessible git repo
function git-is-repo-accessible {
    ## OLD: git rev-parse --is-inside-work-tree >/dev/null 2>&1
    ## TODO3: add option to invoke-git-command to ignore output
    ## OLD:
    ## local log
    ## log=$(get-temp-log-name "git-is-repo-accessible")
    ## invoke-git-command rev-parse --is-inside-work-tree >> "$log" 2>&1
    invoke-git-command rev-parse --is-inside-work-tree
}

# git-update-plus(): updates local from global repo. This uses git-stash to hide local changes
# does a git-pull, and then restores local changes.
# Note:
# - If PRESERVE_GIT_STASH is 1, then timestamps are preserved.
# - If GIT_NO_CONFIRM is 1, pause for enter does not pause
# - Requires GIT_FORCE of 1 if there are changed files (to avoid inadvertant conflict).
# - TODO2: decompose this monster of a function!
# - Warning (quirk/bug): This can produce conflicts in repos not changed, so backup beforehand (see git-alias-usage).
# note: ignores SC2120 [[function] references arguments, but none are ever passed]
# shellcheck disable=SC2120
function git-update-plus {
    if [ "${UNSAFE_GIT_CREDENTIALS:-}" = "1" ]; then
       set-global-credentials
       echo-plus "GIT_USER: ${GIT_USER:-};  GIT_TOKEN: ${GIT_TOKEN:-}"
    fi
    #
    local log
    log=$(realpath "$(get-temp-log-name 'update')")
    ## UPDATE 03 Jul 2026: moves stash zip to ${TMP:-}
    local stash_zipfile="${TMP:-}/_git-stash.$$.zip"

    # Optionally preserve timestamps for changed files
    # NOTES:
    # - The stash-pop causes the timestamps to be changed. The workaround to this quirk/bug
    #   backups and restore the modified files via zip (for subdirs and symbolic links).
    local changed_files
    changed_files="$(git-diff-list "$@")"
    local restore_dir=""
    if [ "$changed_files" != "" ]; then

        # Require force to perform update when there are changed files
        local git_force="${GIT_FORCE:-0}"
        ## DEBUG: echo-plus "git-update-plus: git_force=$git_force"
        if [ "$git_force" = "0" ]; then
            echo-plus "Error: Use 'git-update-force' to update with changed files (n.b., potential for conflicts)"
            return
        fi
            
        if [ "${PRESERVE_GIT_STASH:-0}" = "1" ]; then
            ## TODO3: rename to GIT_PRESERVE_STASH??? (i.e., GIT_ prefix not affix)
            # Make sure root active for relative path names in zip file
            local root_dir
            root_dir="$(git-root-alias)"
            if [ "${PWD:-}" != "$root_dir" ]; then
                echo-plus "Temporarily changing working directory to root: $root_dir"
                restore_dir="${PWD:-}"
                ## OLD: cd "$(git-root-alias)"
                cd "$(git-root-alias)" || unexpected-error
            fi

            # Create zip (-v for verbose & -y for symlinks)
            command rm -f "$stash_zipfile"
            echo-plus "issuing: zip over changed files (for later restore)"
            echo-plus "git-diff-list | zip -v -y -@ \"$stash_zipfile\"" >> "$log" 2>&1
            git-diff-list | zip -v -y -@ "$stash_zipfile" >> "$log" 2>&1
        else
            # note: zip options: -y retain links; -v verbose
            echo-plus "Not zipping changes because PRESERVE_GIT_STASH not 1"
        fi
    else
        echo-plus "No changed files so no pre-stash-pop timestamp check"
    fi

    # Do the stash[-push]/pull/stash-pop
    echo-plus "issuing: git stash"
    git stash >> "$log" 2>&1
    ## TODO4: filter the old repos from the update listing (see git-alias-review-log)
    echo-plus "issuing: git pull --all --verbose"
    git pull --all --verbose >> "$log" 2>&1
    local status=$?
    if [ $status -ne 0 ]; then
        echo-plus "Warning: problem with pull (status=$status)"
    fi
    echo-plus "issuing: git stash pop"
    git stash pop >> "$log" 2>&1

    # Optionally restore timestamps for changed files
    if [ "$changed_files" != "" ]; then
        if [ "${PRESERVE_GIT_STASH:-0}" = "1" ]; then
            echo-plus "issuing: unzip over \"$stash_zipfile\" (to restore timestamps)"
            # note: unzip options: -o overwrite; -v verbose:
            echo-plus "unzip -v -o \"$stash_zipfile\"" >> "$log"
            unzip -v -o "$stash_zipfile" >> "$log" 2>&1
            
            # Restore working directory
            if [ "$restore_dir" != "" ]; then
                echo-plus "Restoring working directory: $restore_dir"
                ## OLD: cd "$restore_dir"
                cd "$restore_dir" || unexpected-error
            fi
        else
            echo-plus "Not unzipping changes (because PRESERVE_GIT_STASH not 1)"
        fi
    else
        echo-plus "No changed files so no post-stash-pop timestamp check"
    fi

    # Show end of log
    # TODO: filter unzip output
    echo-plus >> "$log"
    git-alias-review-log "$log"
}

# git-update-force(): Run git-update-plus with forced update
# note: used to avoid overly conservative git-update-plus
#
function git-update-force {
    GIT_FORCE=1 git-update-plus
}

# git-update-verified(): Run git-update-force if user agrees
#
function git-update-verified {
    local changed
    changed="$(git-diff-list)"
    if [ "$changed" != "" ]; then
        echo-plus "Current changes: $changed"
        git-pause-for-enter "Proceed with update even though potential for conflict? (Enter for Y otherwise ^C)"
    fi
    git-update-force
}

function git-rename-file {    # Rename file OLD to NEW and update index
    local old_file="${1:-}"
    local new_file="${2:-}"
    
    invoke-git-command mv "$old_file" "$new_file"
    git-commit-and-push "$new_file"
    # do same as git-revert-file-alias
    invoke-git-command reset HEAD "$old_file"
}


# git-move-to-dir(dir, file1, file2, ...)
function git-move-to-dir {    # Move files to specified directory
    if [ "${2:-}" = "" ]; then
        echo "usage: ${FUNCNAME[0]} dir file1 ..."
        echo "example: ${FUNCNAME[0]} old script1.sh script2.sh"
        return
    fi    
    local dir="${1:-}"
    shift
    local file
    local changes=()
    for file in "$@"; do
        invoke-git-command mv "$file" "$dir"
        ## OLD:
        ## # TODO2: cut down on extraneous confirmations
        ## git-commit-and-push "$dir/$file"
        changes+=("$dir/$file")
    done
    git-commit-and-push "${changes[@]}"
}

# sets globals for user, password (or token), etc. by sourcing external file
# note: deprecated approach checking for _my-git-credentials-etc.bash.list in current dir and home dir
function set-global-credentials {
    local credentials_file="_my-git-credentials-etc.bash.list"
    # Note: check stored credentials
    if [[ -e ~/.git-credentials ]]; then
        echo-plus "Using git-based credentials via ~/.git-credentials"
    else
        echo-plus "Warning: use deprecated credentials file sourcing"
        for dir in . ~; do
            if [[ (${GIT_USER:-} = "") && (-e "$dir/$credentials_file") ]]; then
                echo-plus "Sourcing credentials ($dir/$credentials_file)"
                source "$dir/$credentials_file"
                break
            fi
        done
   fi
}

# git-add-commit-push(file, ...): commits FILE... to local repo, which is then
# pushed to global repo
# note:
# - [deprecated] gets user credentials from ./_my-git-credentials-etc.bash.list
# - also does an implicit add unless GIT_SKIP_ADD (TODO3: rename to git-add-commit-and-push?)
# TODO: add message argument
function git-add-commit-push {
    local file_spec="$*"
    local log
    log=$(get-temp-log-name "commit")
    #
    # TODO: rework so that message passed as argument (to avoid stale messages from environment)
    local message="${GIT_MESSAGE:-...}"
    if [ "$message" = "..." ]; then 
        echo-plus "Error: '...' or '' not allowed for commit message"
        echo-plus "This is to avoid cut-n-paste errors (e.g., [G]IT_MESSAGE-typo)"
        return 1
    fi
    #
    if [ "${UNSAFE_GIT_CREDENTIALS:-}" = "1" ]; then
       set-global-credentials
       echo-plus "GIT_USER: ${GIT_USER:-};  GIT_TOKEN: ${GIT_TOKEN:-}"
    fi
    #
    local dir
    if [ "$file_spec" = "" ]; then
        echo-plus "Warning: *** No file specified (¡cuidado!)"
    elif [ "${GIT_SKIP_ADD:-0}" = "1" ]; then
        echo-plus "skipping: git add $*"
    else
        echo-plus "issuing: git add" "$@"
        git-add-plus "$@" >> "$log" 2>&1
    fi

    # Push the changes after showing synopsis and getting user confirmation
    echo-plus ""
    git-pause-for-enter "About to commit $file_spec (with message '$message')"
    echo-plus "issuing: git commit -m '$message'"
    git commit -m "$message" >> "$log" 2>&1
    perl -pe 's/^/    /;' "$log"
    #
    if [ "${GIT_SKIP_PUSH:-0}" == "1" ]; then
        echo-plus "Skipping push (due to GIT_SKIP_PUSH)"
    else    
        git-pause-for-enter 'FYI: About to push, so review commit log above.'
        echo-plus "issuing: git push --verbose"
        if [ "${UNSAFE_GIT_CREDENTIALS:-}" = "1" ]; then
           git push --verbose <<EOF >> "$log" 2>&1
${GIT_USER:-}
${GIT_TOKEN:-}
EOF
        else
           git push --verbose >> "$log" 2>&1
        fi
    fi
    echo-plus >> "$log"

    # Sanity check
    git-alias-review-log "$log"
}
#
# note: following for backward compatibility
alias-function git-commit-and-push git-add-commit-push


# git-update-commit-push(file, ...): updates local repo and then commits FILE... to global repo
# TODO: skip commit if problem with update
function git-update-commit-push {
    # DEBUG: set -o xtrace
    git-update-force
    local status=$?
    if [ $status -ne 0 ]; then
        echo-plus "Warning: consider canceling given possible update error (status=$status)"
    fi
    git-commit-and-push "$@"
    # DEBUG: set +o xtrace
}
#
# git-update-commit-push-all(): adds all files for checkin
alias git-update-commit-push-all='git-update-commit-push *'

# run git COMMAND with output saved to command-specific temp file
#
function invoke-git-command {
    local command="${1:-}"
    shift
    local log
    log=$(get-temp-log-name "$command")
    echo-plus "issuing: git $command $*"
    git "$command" "$@" >> "$log" 2>&1
    local status="$?"
    ## PREVIOUS: less
    ## NOTE: unfortunately, less clears the screen
    ## TODO: less --quit-if-one-screen "$log"
    cat "$log"
    # TODO: git-alias-review-log "$log"
    return $status
}
# TODO: git-command => git-command-alias
alias git-command='invoke-git-command'
alias git-cmd=git-command
## TODO3: git-push-plus => git-push-alias (as simple wrapper)
alias git-push-alias='invoke-git-command push'
alias git-pull-alias='invoke-git-command pull'

# Misc git commands (redirected to log file)
# NOTE: commands with much output like git-log-plus invoke less
# TODO: add invoke-git-command-paged wrapper (a la git ... | less)
alias git-status='invoke-git-command status'
function git-log-plus { invoke-git-command log --name-status "$@" | less --quit-if-one-screen; }
# note: git-log-diff-plus shows diff-style log
alias git-log-diff-plus='invoke-git-command log --patch'
alias git-log-follow='git-log-plus --follow'
alias git-blame-alias='invoke-git-command blame'
alias git-rm-alias='invoke-git-command rm'
alias git-checkout-alias='invoke-git-command checkout'
alias git-branch-plus='git-command branch -vv'
alias git-create-branch='git-command switch -C'

# git-add-plus: add filename(s) to repository
# note: if GIT_FORCE is 1 then --force added (e.g., to override .gitignore)
function git-add-plus {
    local log;
    log=$(get-temp-log-name "add");
    local options=""
    if [ "${GIT_FORCE:-}" = "1" ]; then options="--force"; fi
    ## TODO2: fix; TODO3: apply ignore-error option to other operations
    if [ "${GIT_IGNORE:-}" = "1" ]; then options="--ignore-errors"; fi
    git add $options "$@" >> "$log" 2>&1;

    # Sanity check
    git-alias-review-log "$log"
}


# git-reset-file(file, ...): move FILE(s) out of way and "revert" to version in repo (i.e., reset)
# NOTE: via https://www.atlassian.com/git/tutorials/undoing-changes/git-reset
#     If git revert is a “safe” way to undo changes, you can think of git reset as the dangerous method.
# Also see
#     https://stackoverflow.com/questions/1125968/how-do-i-force-git-pull-to-overwrite-local-files
#     https://stackoverflow.com/questions/11200839/why-git-cant-do-hard-soft-resets-by-path
# TODO: clarify whether git add needed as well (due to maldito git)
function git-reset-file {
    local log;
    log=$(get-temp-log-name "revert");
    ## TODO:
    ## local reset_options=""
    ## if [ "${1:-}" = "--hard" ]; then
    ##     reset_options="${1:-}";
    ##     shift
    ##     git-pause-for-enter $'Warning: reset --hard changes the both index and working tree!\nPress enter to proceed'
    ## fi
    if [ "$*" = "" ]; then
        echo-plus "Error: need to specify a file"
        return 1
    fi

    # Isolate old versions
    mkdir -p _git-trash >> "$log" 2>&1;
    echo-plus "issuing: cp -vpf $* _git-trash";
    # Note: Uses  'command cp' to avoid confirmation when same file already in trash.
    # This is a design decision since resets aren't common (e.g., vs. timestamping trash files).
    command cp -vpf "$@" _git-trash >> "$log" 2>&1;

    # Forget state
    echo-plus "issuing: git reset HEAD $*";
    git reset HEAD "$@" >> "$log" 2>&1;
    ## TODO: git reset HEAD $reset_options "$@" >> "$log" 2>&1;
    ## NOTE: leads to "Cannot do hard reset with paths" error
    
    # Re-checkout
    # TODO: add option for 'git checkout HEAD -- ...'???
    echo-plus "issuing: git checkout -- $*";
    git checkout -- "$@" >> "$log" 2>&1;

    # Issue warning if stash non-empty
    echo-plus "issuing: git stash list"
    local stash
    stash=$(git stash list)
    if [ "$stash" != "" ]; then
        echo-plus "Warning: non-empty stash:"
        echo-plus "$stash" | perl -pe 's/^/    /;'
        echo-plus "Consider issuing following: git stash drop"
    fi

    # Sanity check
    git-alias-review-log "$log"
}
#
# Note: git-reset-file is a soft reset: a hard reset would only done explcitly via
# --hard and moreover would lead to a warning requiring confirmation.
# (In addition, the support for --hard is currently disabled.)
alias git-revert-file-alias='git-reset-file' 
## TODO: alias git-reset-hard-alias='git-reset-file --hard'

# git-restore-file-alias(file, ...): move FILE(s) out of way and "revert" to version in repo (i.e., reset)
# NOTE: via https://stackoverflow.com/questions/7751555/how-to-resolve-git-stash-conflict-without-commit:
#     Use 'git restore --staged' to mark conflict as resolved and unstage
function git-restore-file-helper {
    local log;
    local option="${1:-}"
    shift
    log=$(get-temp-log-name "restore");
    if [ "$option" = "--both" ]; then
        option="--worktree --staged"
    fi

    # Isolate old versions
    mkdir -p _git-trash >> "$log" 2>&1;
    echo-plus "issuing: cp -vpf $* _git-trash";
    # Note: Uses  'command cp' to avoid confirmation when same file already in trash.
    # This is a design decision since restores aren't common (e.g., vs. timestamping trash files).
    command cp -vpf "$@" _git-trash >> "$log" 2>&1;

    # Restore working tree files
    echo-plus "issuing: git restore $option $*";
    # shellcheck disable=SC2086
    git restore $option "$@" >> "$log" 2>&1;
    
    # Sanity check
    git-alias-review-log "$log"
}
alias git-restore-worktree-alias="git-restore-file-helper --worktree"
alias git-restore-staged-alias="git-restore-file-helper --staged"
alias git-restore-both-alias="git-restore-file-helper --both"

# git-revert-commit(commit): effectively undoes COMMIT(s) by issuing new commits
## OLD: alias git-revert-commit-alias='git-command revert'
function git-revert-commit-alias {
    git-pause-for-enter "Warning: this can lead to file deletion (TODO: clarify)"
    git-command revert
}

# escape-at-sign(text): escape @ in stdin with \ for use in regexes
# note: rare except for certain node repos (e.g., n8n)
# ex: echo "@n8n" | escape-at-sign => "\\@n8n"
function escape-at-sign {
    perl -pe 's/@/\\@/g;';
}
# unescape-at-sign(text): un-escape \@ in stdin after used of escaped regex input
# ex: echo "\\@n8n" | unescape-at-sign => "@n8n"
function unescape-at-sign {
    perl -pe 's/\\@/@/g;';
}

# git-diff-plus([files-etc]: show repo diff
# Note:
# - Normalizes the listing such as by changing a/<path> to a: <path> and likwise for b.
# - The optional FILES-ETC are passed along to git-diff command.
#
# ex: git-diff-plus HEAD~1 tomohara-aliases.bash
#
# Note: See gitrevisions(7) for details on revision syntax.
#
# FUTURE WORK: Expose useful git revision/diff features (e.g., passing HEAD~1)
# transparently to other alias wrappers such as git-difftool-plus,
# git-vdiff-alias, and the git-checkin-* templates.
#
# TODO2: Refactor the revision parsing logic (using git rev-parse) into a helper
# function to make it reusable in other git-xyz-plus wrappers.
function git-diff-plus {
    local log;
    log=$(get-temp-log-name "diff");
    # Perform diff and convert a/ and /b path prefixes to 'a: ' and 'b: '
    # ex: diff --git a/.github/act.yml b/.github/... => "diff --git a: .github/..."
    # ex: --- "a/.github/act.yml" => "--- a: .github/act.yml"
    ## TODO? (account for subdirectories 'a' or 'b'):
    ## git diff "$@" | perl -pe 's@^(diff|\-\-\-|\+\+\+) (?!.*[ab]/.*)([ab])/@\1\2 \3: @;' >| "$log";
    ## Note:
    ## - Uses git-diff-list[-template] so file order reflects subdir embedding level.
    ## - The 'diff -- file' format is used in case of spaces or other special characters.

    local -a git_args=()
    local seen_dash_dash=0
    for arg in "$@"; do
        if [[ "$arg" == "--" ]]; then
            seen_dash_dash=1
        elif [[ $seen_dash_dash -eq 1 ]]; then
            continue
        elif [[ "$arg" == -* ]]; then
            git_args+=("$arg")
        elif git rev-parse --verify --quiet "$arg^{commit}" >/dev/null 2>&1 || \
             git rev-parse --verify --quiet "$arg^{tree}" >/dev/null 2>&1 || \
             git rev-parse --verify --quiet "$arg^{blob}" >/dev/null 2>&1; then
            git_args+=("$arg")
        fi
    done

    local OLDIFS="${IFS:-}"                 # save inter-field separator
    IFS=$'\n'
    echo-plus "" >| "$log"
    for f in $(git-diff-list "$@"); do
        ## TODO:
        ## local f_escape
        ## f_escape="$(echo "$f" | perl -pe 's/@/\\@/g;')"
        git diff "${git_args[@]}" -- "$f" | escape-at-sign | perl -pe 'while(s@^(diff|\-\-\-|\+\+\+)(.*) ([ab])/@${1}${2} ${3}: @g) {}' | unescape-at-sign >> "$log" 2>&1
    done
    IFS="${OLDIFS:-}"                       # restore inter-field separator
    #
    less -p '^diff' "$log";
    ## TODO: less --quit-if-one-screen --pattern='^diff' "$log";
}

# git-difftool-plus: visual repo diff
# git-vdiff: alias w/ & (i.e., run in background)
# Note: the tool must be configured separately (e.g., ~/.gitconfig)
#   [difftool "kdiff3"]
#       path = /usr/bin/kdiff3
#       trustExitCode = false
# TODO1: work around quirk/bug with plain diff being invoked in certain situations (e.g., merge conflict)
#
function git-difftool-plus {
    ## TODO: add trace-command function
    ## TODO: echo-plus "issuing: git difftool --no-prompt ..." 1>&2
    git difftool --no-prompt "$@";
}
#
# maldito Bash:
# TODO: see if way to have functions trump aliases
#
function git-vdiff-alias {
    ## DEBUG: echo-plus in git-vdiff;
    git-difftool-plus "$@" &
    }

# Produce listing of changed files, optionally restricted to subset of specified files
#
# note:
# - Used in check-in templates, so level of indirection involved
# - Uses following one-line from ChatGPT
#     git diff --name-only | awk -F'/' '{ print NF-1 "\t" $0 }' | sort --key=1 --numeric-sort | cut -f2-
#   where -F'/' sets the field separator to /; awk splits line and prints the depth (i.e., #/'s - 1) plus line;
#   it then sorts the output and removes the depth count.
# - Additional arguments passed along to git-diff (e.g., specific filenames or commits)
# - Warning: *** Templates should not use echo-plus to avoid having diagnostics in template output.
#
function git-diff-list-template {
    declare -g diff_list_file
    # TODO: use unique tempfile (e.g., mktemp)
    ## TODO2: diff_list_file=$(get-temp-log-name "diff")
    echo "diff_list_file=\${TMP:-}/_git-diff.\$\$.list"
    # ex: "diff --git a/tomohara-aliases.bash b/tomohara-aliases.bash" => "tomohara-aliases.bash:
    # TODO: ex: "diff --cc mezcla/data_utils.py" => "mezcla/data_utils.py"
    ## TODO3: rework to avoid shellcheck warning [SC2028 (info): echo may not expand escape sequences. Use printf.]
    ## BAD:
    ## echo-plus "git diff --name-only | awk -F'/' '{ print NF-1 \"\t\" \$0 }' | sort --key=1 --numeric-sort | cut -f2- >| \$diff_list_file"
    # note: sometimes duplicate entries are produced, so uniq used
    # TODO2: handle filenames with spaces
    # shellcheck disable=SC2028
    echo "git diff --name-only" "$@" "| awk -F'/' '{ print NF-1 \"\t\" \$0 }' | sort --key=1 --numeric-sort | cut -f2- | uniq >| \$diff_list_file"
}
function git-diff-list {
    declare -g diff_list_file
    ## TODO2: local diff_list_script=$(get-temp-log-name "diff")
    local diff_list_script="${TMP:-}/_git-diff-list.$$.bash"
    git-diff-list-template "$@" >| "$diff_list_script"
    source "$diff_list_script"

    # Change path to absolute and drop current directory
    # note: in case of sibling directories the root is shown via a variable
    # (e.g., "/home/tomohara/python/Mezcla/README.md" => "$(git-root-alias)/README.md"
    # TODO3: simplying regex fixup's; use relative path (e.g., "../README.md")
    local root
    root="$(git-root-alias)"
    local pwd
    ## PREVIOUS:
    pwd="$(realpath ".")"
    ## TODO: pwd="$(realpath --relative-to="$root" ".")"
    # note: Uses case insenstive matching for sake of Windows
    local pwd_esc root_esc;
    pwd_esc="$(echo -n "$pwd" | escape-at-sign)"
    ## TODO2:
    root_esc="$(git-root-alias | escape-at-sign)"
    # shellcheck disable=SC2002
    cat "$diff_list_file" | escape-at-sign | perl -pe "s@^@$root_esc/@i;" | perl -pe "s@^${pwd_esc}/?@@i;" | unescape-at-sign;
    ## TEST: cat "$diff_list_file" | escape-at-sign | perl -pe "s@^@$root/@i;" | perl -pe "s@^$pwd_esc/?@@i;" | perl -pe "s@^$root_esc/?@\\\$\(git-root-alias\)/@i;" | unescape-at-sign;
}

# Output templates for doing checkin of modified files
function git-checkin-template-aux {
    git-diff-list-template
}
#
function git-checkin-single-template {
    git-checkin-template-aux
    echo "# To check in one file (ideally with main differences noted):"
    ## OLD: echo "mod_file=\$(head -1 < \"\$diff_list_file\"); git-difftool-plus \"\$mod_file\""
    # note: includes space at end of line to avoid inadvertent filename concatenation
    echo "echo GIT_MESSAGE=\\\"...\\\" git-update-commit-push \"\$mod_file\" "
}
#    
function git-checkin-multiple-template {
    git-checkin-template-aux
    echo "# To generate template from above diff for individual check-in's:"
    echo "cat \$diff_list_file | xargs -I \"{}\" echo-plus GIT_MESSAGE=\\\"...\\\" git-update-commit-push \"{}\""
}
#
function git-checkin-all-template {
    git-checkin-template-aux
    echo "# To do shamelessly lazy check-in of all modified files:"
    # shellcheck disable=SC2028
    echo "echo-plus GIT_MESSAGE=\'misc. update\' git-update-commit-push \$(cat \$diff_list_file)"
}

# invoke-next-single-checkin: outputs and runs the next single-checking template
function invoke-next-single-checkin {
    # TODO: use unique tempfile (e.g., mktemp)
    git-checkin-single-template >| "${TMP:-}/_git-template.$$e.sh"
    source "${TMP:-}/_template.$$.sh"
}
#
# alt-invoke-next-single-checkin([filename]) alternative version that uses readline
# with template text for checking in next change (or FILENAME if given)
# NOTE: although potentially dangerous given eval environnment, the user still needs to
# confirm the commit operation (and thus can verify done OK).
# This is used for git-next-checkin with an empty filename.
function alt-invoke-next-single-checkin {
    # If unspecified, determine file to check in, based on next modified file
    local mod_file="${1:-}"
    if [ "$mod_file" = "" ]; then
        mod_file="$(git-diff-list | head -1)";
        if [ "$mod_file" = "" ]; then
            echo "Warning: unable to infer modified file. Perhaps,"
            echo "    Tha-tha-that's all folks"'!'
            echo ""
            local divider
            divider=$(perl -e 'print("." x 80);')
            echo "$divider"
            git-status
            echo "..."
            return;
        fi
    fi

    # Read the user's commit message
    # note: shows visual diff (TODO: and pauses so user can start message)
    # TODO: position cursor at start of ... (instead of pause)
    local is_text
    ## TODO: fix problem identifying scripts with UTF-8 as text (e.g., common.perl reported as data by file command)
    ## OLD: is_text=$(file "$mod_file" | $egrep -i ':.*(text|JSON|UTF-8)')
    is_text=$(file "$mod_file" | egrep-wrapper -i ':.*(text|JSON|UTF-8)')
    ## HACK: add special case exceptions
    if [ "$is_text" = "" ]; then
        case "$mod_file" in *.css | *.csv | *.html | *.ipynb | *.java | *.js | *.perl | *.py | *.[a-z]*sh | *.text| *.txt) is_text="1"; echo "Special case hack for brain-dead file command (known program extension in $mod_file)" ;; esac
    fi;
    if [ "$is_text" != "" ]; then
        if [ "$(GIT_NO_CONFIRM)" = "1" ]; then
            echo-plus "GIT_NO_CONFIRM enabled, so skipping difftool (e.g., for visual diff)"
        else
            # Show brief excerpt of diff excluding meta-data
            echo "$mod_file diff excerpt:"
            ## OLD: git diff -- "$mod_file" | egrep -v '\-\-\-|\+\+\+' | grep -1 '^[-+]' | indent-text | head
            git diff -- "$mod_file" | egrep-wrapper -v '\-\-\-|\+\+\+' | grep -1 '^[-+]' | indent-text | head

            # note: pauses a little so that user can update cursor before focus shifts
            # TODO: see how to keep focus on terminal window for git update
            local delay=5
            echo "issuing: (sleep $delay; git-difftool-plus \"$mod_file\") &"
            (sleep $delay; git-difftool-plus "$mod_file") &
        fi
    else
        ## TODO: summarize binary differenecs
        echo-plus "Note: binary file so bypassing diff"
        git diff --numstat -- "$mod_file" | head
        true
    fi
    # note: Uses single quote to avoid interpolating variable references (e.g., $- or ${TRACE:-})'.
    ## OLD: local prompt="GIT_MESSAGE='...' git-update-commit-push \"$mod_file\""
    # note: includes space at end of line to avoid inadvertent filename concatenation
    local prompt="GIT_MESSAGE='...' git-update-commit-push \"$mod_file\" "
    local command
    echo-plus "TODO: modify the GIT_MESSAGE (escaping $'s, etc.) and verify read OK in commit confirmation."
    local OLD_GIT_MESSAGE=${GIT_MESSAGE:-}
    # note: options: -e use readline; -i initialize readline buffer; -r backslash is not an escape
    if [ "$(GIT_NO_CONFIRM)" = "1" ]; then 
        echo-plus "GIT_NO_CONFIRM set to 1, so skipping git-update-commit-push confirmation"
        export GIT_MESSAGE=${GIT_TEST_MESSAGE:-"default"}
        command="git-update-commit-push \"$mod_file\""
    else 
        read -r -e -i "$prompt" command
    fi
    # Evaluate the user's checkin command
    # TODO: rework using a safer approach with reading checking comment and issuing git-update-commit-push directly
    ## DEBUG:
    ## echo-plus "Running (n,b, *** be careful nothing lost ***):"
    ## echo-plus "   $command"
    eval "$command"

    # Restore message
    export GIT_MESSAGE="${OLD_GIT_MESSAGE:-}"

    # Start next checkin or show if no more updates to do
    if [ "${GIT_AUTO_NEXT:-1}" == "1" ]; then
        git-next-checkin
    fi
}
#
# invoke-alt-checkin(filename): run alternative template-based checkin for filename
function invoke-alt-checkin { alt-invoke-next-single-checkin "${1:-}"; }

# Various miscellaneous aliases
alias git-template=git-alias-usage
alias git-template-misc=git-misc-alias-usage
function git-root-alias {
    local root
    root=$(git rev-parse --show-toplevel)
    # Under Windows, convert c:/xyz => /c/xyz, etc.
    if [[ ${OS:-} =~ Windows.* ]]; then
        ## OLD" root=$(echo "$root" | perl -pe 's@([a-z]):@/\1@i;')
        root=$(echo -n "$root" | escape-at-sign | perl -pe 's@([a-z]):@/${1}@i;' | unescape-at-sign)
    fi
    echo-plus "$root"
}
## OLD: alias git-cd-root-alias='cd $(git-root-alias)'
function git-cd-root-alias { cd "$(git-root-alias)" || unexpected-error; }
alias git-invoke-next-single-checkin=invoke-next-single-checkin
## BAD:
## # NOTE: squashes maldito shellcheck warning (i.e., SC2139: This expands when defined)
## # shellcheck disable=SC2139
## alias-function git-alias-refresh "source '${BASH_SOURCE[0]}'"    # bash idiom for current script filename
function git-alias-refresh {
    source "${BASH_SOURCE[0]}"    # bash idiom for current script filename
}
alias-function git-refresh-aliases 'git-alias-refresh'
alias-function git-next-checkin 'invoke-alt-checkin'      # uses alt-invoke-next-single-checkin
alias-function git-extract-all-versions 'extract-all-git-versions.bash'
## TEST: hide tracing output alias git-next-checkin='invoke-alt-checkin 2> /dev/null'
# git-tar-repo(): create tar archive of entire repo
alias git-tar-repo=tar-this-dir-dated
# git-tar-repo-proper(): create tar archive of repo excluding .git
# note: this is to create backup before updating repo (in case of conflicts)
function git-tar-repo-proper {
    (echo-plus "FYI: Omitting .git from backup"; TAR_FILTER="\.git\b" tar-this-dir-dated) 2>&1 | less;
}
#
# TODO2: add some type of confirmation; also allow for changing the message
alias git-checkin-new-alias="GIT_MESSAGE='initial version' git-update-commit-push"
# git-branch-files-changed: show changes relative to main (or default branch)
# TODO3: use arg to specify branch override? also, work out more intuitive name
function git-branch-files-changed {
    local branch="${GIT_DEFAULT_BRANCH:-main}"
    invoke-git-command diff --name-status "$branch"...HEAD "$@";
}

# TODO:
# NOTE: maldito git is too polymorphic, making it difficult to limit and easy to mess thing up!
function git-checkout-branch {
    local branch="${1:-}"
    local log
    log=$(realpath "$(get-temp-log-name 'checkout-branch')")
    # TODO2: define helper function for usage
    if [[ ("$branch" = "") || ("$branch" == "--help") ]]; then
        echo-plus "usage: git-checkout-branch [--help | branch]"
        echo-plus "note: available branches:"
        # TODO: get maldito git to cooperate better (e.g., plain text option)!
        # shellcheck disable=SC2016
        PAGER="" git branch --all | ${PERL:-} extract_matches.perl -replacement='    ${1}' 'remotes/origin/(\S+)$'
        ## BAD: PAGER="" git branch --all | ${PERL:-} extract_matches.perl -replacement='    ${1}:' 'remotes/origin/(\S+)$'
        return
    fi
    local branch_ref
    branch_ref=$(git branch --all | grep -c "$branch")
    if [ "$branch_ref" -gt 0 ]; then
        # Do the stash[-push]/checkout/stash-pop
        # TODO: use 'git switch'
        echo-plus "issuing: git stash"
        git stash >> "$log" 2>&1
        # note: uses -- after branch to avoid ambiguity in case also a file [confounded git!]
        ## OLD: git-command checkout "$branch" --  >> "$log" 2>&1
        git-command checkout "$branch" --
        echo-plus "issuing: git stash pop"
        git stash pop >> "$log" 2>&1
    else
        echo-plus "Error: unknown branch '$branch'"
    fi;

    # Show end of log
    ## TODO2: use git-command for stash/pop and drop local log
    git-alias-review-log "$log"
}
alias-function git-branch-checkout  git-checkout-branch 

# git-branch-alias(): return current branch for repo
function git-current-branch {
    local git_branch
    git_branch="$(git status | ${PERL:-} extract_matches.perl "On branch (\S+)")"
    echo-plus "$git_branch"
}
alias git-branch-alias='git-current-branch'

# git-conflicts-alias(): show conflicts in the local git repo
function git-conflicts-alias {
    ## TODO3: get ls-tree to show output relative to current subdirectory
    local restore_dir="${PWD:-}"
    git-cd-root-alias
    git ls-tree -r --full-tree --name-only HEAD | xargs -I '{}' grep --with-filename --directories=skip '^<<<<<<<' {};
    ## OLD: cd "$restore_dir"
    cd "$restore_dir" || unexpected-error
}

# git-toggle-push(): toggle automatic push in git-add-commit-push
function git-toggle-push {
    # TODO: GIT_SKIP_PUSH=$((1 - GIT_SKIP_PUSH))
    if [ "${GIT_SKIP_PUSH:-0}" == "1" ]; then
        GIT_SKIP_PUSH=0
    else
        GIT_SKIP_PUSH=1
    fi
    echo-plus "GIT_SKIP_PUSH=${GIT_SKIP_PUSH:-}"
}

# git-ls-tree-relative([tree_ish=HEAD]): shows repo files relative to current dir
# note: relative-listing support via POE Assistant
function git-ls-tree-relative {
    local tree_ish="${1:-HEAD}"
    ## OLD: local depth=$(git rev-parse --show-prefix | tr -cd '/' | wc -c);
    local depth
    depth=$(git rev-parse --show-prefix | tr -cd '/' | wc -c);
    local up=""
    if [[ $depth -gt 0 ]]; then
        ## OLD: local up=$(printf '../%.0s' $(seq 1 "$depth"));
        up=$(printf '../%.0s' $(seq 1 "$depth"));
    fi
    ## DEBUG: trace-vars tree_ish depth up
    git ls-tree -r --full-tree --name-only "$tree_ish" | sed "s#^#$up#";
}

# git-checkout-from(timestamp): checking out repository at particular TIMESTAMP [for given BRANCH]
# see https://stackoverflow.com/questions/6990484/how-to-checkout-in-git-by-date
# ex: git-checkout-from 2026-01-01
function git-checkout-from {
    local timestamp="${1:-}";
    if [ "$timestamp" = "" ]; then
        echo-plus "usage: ${FUNCNAME[0]} timestamp"
        echo-plus "example: ${FUNCNAME[0]} 2025-12-31"
        echo-plus "note: Use git-checkout-branch to go from detached-head state back to normal."
        return
    fi
    ## OLD: local branch=$(git-current-branch)
    local branch
    branch=$(git-current-branch)
    ## TODO2: make sure before-timespec usage OK
    # ex: git checkout $(git rev-list -n 1 --first-parent --before="$timestamp" "$branch")
    ## TODO3:
    ## local command="git rev-list -n 1 --first-parent --before='$timestamp' '$branch'"
    ## echo-plus "Issuing: git checkout \$($command)"
    ## git checkout "$($command)"
    git checkout "$(git rev-list -n 1 --first-parent --before="$timestamp" "$branch")"
}

#-------------------------------------------------------------------------------

# git-alias-usage (): tips on interactive usage (n.b., aka git-template)
# shellcheck disable=SC2016
function git-alias-usage () {
    # Refresh
    ## TODO2: fix refresh problem: manual git-alias-refresh required; also, make optional
    git-alias-refresh

    # Show usage
    echo "Usage examples for git aliases, most of which create log files as follows:"
    echo "   _git-CMD-MMDDYY-HHMM-tmp.log      # ex: _git-status-03jul22-1105-HTV.log"
    echo ""
    # note: 'clear's -x option doesn't clobber history (to work around a disruptive Linux change that fell through maldito Q&A cracks!)'
    echo "Get changes from repository (set PRESERVE_GIT_STASH=1 to keep timestamps)":
    echo "    git-update-plus"
    echo ""
    echo "To add regular files to repo (via git-add):"
    echo "    GIT_MESSAGE='initial version' git-update-commit-push file..."
    echo "Note: use GIT_FORCE=1 ... if file matches .gitignore patterns"
    echo ""
    echo "To check in specified changes:"
    echo "    GIT_MESSAGE='...' git-update-commit-push file..."
    echo ""
    echo "To switch to another branch (n.b., to list, use 'git branch --list --all'):"
    echo "    git-checkout-branch"
    echo ""
    echo "Miscellaneous alias template (e.g., for deletions):"
    echo "    git-template-misc"
    echo ""
    echo "Check-in specific file:"
    local next_mod_file
    next_mod_file="$(git-diff-list 2> /dev/null | head -1)"
    if [ "$next_mod_file" = "" ]; then next_mod_file="TODO:filename"; fi
    echo '    git-next-checkin "'"${next_mod_file}"'"'
    echo ''
    echo 'Usual check-in process (n.b., use git-tar-repo-proper if large):'
    # TODO1: rework git-update-force via dry-run git-update with conflict check
    ## NOTE: reverted to including .git for sake of conflict post-mortem
    echo '    git-cd-root-alias; git-tar-repo; git-update-force; git-status; git-next-checkin'
    echo '    # -or-: git-cd-root-alias; git-update-verified; git-conflicts-alias; git-next-checkin'
    echo '    git-next-checkin                      # repeat, as needed'

    ## TODO: echo '* invoke git-cd-root-alias automatically!'
}

# git-misc-alias-usage: Show miscelleanous tips
#
# Notes:
# - Unfortunately just for next statement, so applied to entire funtion
#    See https://github.com/koalaman/shellcheck/issues/1295 [Allow directives in trailing comments].
#
# shellcheck disable=SC2016
function git-misc-alias-usage() {
    # Refresh
    git-alias-refresh

    # Show usage
    echo "Warning: Some of these can be dangerous!"
    echo "   Incorrect usage might be undoable (e.g., disconnected histories with mv)."
    echo "   *** It is safer to use github web interface instead!"
    echo ""
    echo "To revert modified file (n.b., during merge fix, dummy change might be needed):"
    echo "    git-revert-file-alias file"
    echo "You also might need the following (or git-restore-{worktree|both}-alias:"
    echo "    git-restore-staged-alias file"
    echo ""
    echo "To override file additions (e.g., blocked by .gitignore):"
    echo "    GIT_FORCE=1 GIT_MESSAGE='...' git-update-commit-push file..."
    echo ""
    echo "To use git manual merge resolution (n.b., trial and error required):"
    echo "    git mergetool"
    echo ""
    echo "To move or rename (¡mucho cuidado!):"
    echo "    GIT_MESSAGE='renamed' git-rename-file OLD-file NEW-file"
    echo "    GIT_MESSAGE='moved' git-move-to-dir DIR file1 file2"
    echo "Similarly:"
    echo "    mkdir -p archive; GIT_MESSAGE='archived' git-move-to-dir archive file"
    echo ""
    echo "To delete files (¡muchisimo cuidado!):"
    # note: git-rm-alias stages the deletion, but git-update-force's stash/pop cycle unstages it.
    # So 'git add' (implicit in git-update-commit-push) re-stages the deletion—do NOT use GIT_SKIP_ADD=1.
    # See https://stackoverflow.com/questions/37279654/when-should-i-use-rm-git-rm-git-rm-cached-git-add.
    ## BAD (GIT_SKIP_ADD=1 skips re-staging after stash/pop, so commit finds nothing staged):
    ## echo '   old="TODO..."; git-rm-alias "$old"; GIT_MESSAGE="deleted" GIT_SKIP_ADD=1 git-update-commit-push "$old"'
    ## TODO3: rework to avoid stash by git-update-commit-push when just deleting files
    echo '   old="TODO-filename"; git-rm-alias "$old"; GIT_MESSAGE="deleted" git-update-commit-push "$old"'
    echo ""
    echo "To compress files (¡cuidado!):"
    echo '   old="TODO-filename"; gzip "$old"; git-rm-alias "$old"; GIT_MESSAGE="compressed" git-update-commit-push "$old" "$old.gz"'
    echo ""
    echo "To check in all tracked files with changes (¡examinar primero!):"
    ## OLD: echo "   GIT_MESSAGE='...' git-update-commit-push \$(git-files-changed)"
    # note: includes space at end of line to avoid inadvertent filename concatenation
    echo "   GIT_MESSAGE='...' git-update-commit-push \$(git-files-changed) "
    echo ""
    echo "Environment variables:"
    echo "   GIT_AUTO_NEXT GIT_FORCE GIT_LOG_DIR GIT_MESSAGE GIT_NO_CONFIRM GIT_SKIP_ADD GIT_SKIP_PUSH GIT_TEST_MESSAGE GIT_TOKEN GIT_USER PRESERVE_GIT_STASH"
    echo ""
    echo "Source code grepping:"
    #
    # NOTE: -r for recurse dirs; --name-only to omit details; and HEAD for current commit head;
    #
    echo "   (git-ls-tree-relative | xargs -I '{}' grep --with-filename 'pattern' {}) 2>&1 | less"
    echo ""
    echo "Odds and ends:"
    echo '   head $(git-root-alias)/config'
    echo '   git-alias-refresh'
}
