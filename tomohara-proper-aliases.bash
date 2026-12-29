#! /usr/bin/env bash
#
# tomohara-proper-aliases.bash: aliases not intended for general consumption
# (e.g., new location for idiosyncratic stuff in tomoohara-aliases.bash)
#
# note:
# - Maldito shellcheck (i.e., lack of mnemonic codes on top of nitpicking):
#   SC2002 (style): Useless cat. Consider 'cmd < file | ..' or 'cmd file | ..' instead.
#   SC2010 (warning): Don't use ls | grep. Use a glob or a for loop with a condition to allow non-alphanumeric filenames.
#   SC2016 (info): Expressions don't expand in single quotes
#   SC2027 (warning): The surrounding quotes actually unquote this.
#   SC2046: Quote this to prevent word splitting
#   SC2068: Double quote array expansions to avoid re-splitting elements
#   SC2086: Double quote to prevent globbing
#   SC2181: Check exit code directly with e.g. 'if mycmd;', not indirectly with $?.
#   SC2206: Quote to prevent word splitting/globbing.
#
## UPDATE 2026-12-18: makes sure parameter references have defaults
## UPDATE 2026-12-16: makes env var references strict
## UPDATE 2026-11-24: let v++ cleanup

# Change git-xyz-plus to git-xyz- for sake of tab completion
# TODO: automate the derivation of the following (e.g., drop 'plus' or 'alias' suffix)
alias git-add-='git-add-plus'
alias git-diff-='git-diff-plus'
## TEMP:
alias git-diff='git-diff-plus'
alias gdiff=git-diff
alias git-difftool-='git-difftool-plus'
alias git-log-='git-log-plus'
alias glog='git-log-'
alias git-update-='git-update-plus' 
alias git-vdiff='git-vdiff-alias'
alias gvdiff=git-vdiff
# git-all-update[-verbose]: update main repos, optionally with URL dislay
alias git-all-update='update-main-repos.bash'
## TODO2: add check for complex aliases involving environment usage (e.g., only applied to first command)
simple-alias-fn git-all-update-verbose 'VERBOSE_MODE=1 update-main-repos.bash'
alias git-extract-all-versions='VERBOSE=1 extract-all-git-versions.bash --human'
alias alt-git-extract-all-versions='alt-extract-all-git-versions.bash --human --verbose'
alias git-files-changed=git-diff-list
alias git-clone-alias='clone-repo'
alias git-script-update='script-update'
#
# git-repo-url: returns URL for git repo in current dir
# example: https://github.com/tomasohara/shell-scripts
# sample entry from .git/config:
#   [remote "origin"]
#       url = https://github.com/tomasohara/shell-scripts
## BAD: function git-repo-url { extract-matches -slurp 'remote[^\[]+url\s*=\s*(\S+)' .git/config | head -1; }
function git-repo-url { extract-matches -slurp 'remote[^\[]+url\s*=\s*(\S+)' "$(git-root-alias)/.git/config" | head -1; }
#
# git-slug: returns name for git repo in current dir
# example: tomasohara/shell-scripts
# Note: avoids "git-repo-url" for sake of tab completion;
# for nomenclature, see https://support.atlassian.com/bitbucket-cloud/kb/what-is-a-repository-slug.
function git-slug { git-repo-url | extract-matches '([^\/]+/[^\/]+)$'; }
alias git-is-repo-accessible-alias='git-is-repo-accessible'
alias git-push='git-push-alias'
# git-check-ignore-plus(file): see if FILE excluded by .gitignore, ignoring index
simple-alias-fn git-check-ignore-plus 'git check-ignore --no-index --non-matching --verbose'
## TODO: alias git-X-='git-X-plus'
## -or- TODO: alias git-X-alias='invoke-git-command pull'

#
# Github
alias git-hide='git update-index --skip-worktree'
alias git-unhide='git update-index --no-skip-worktree'
alias git-hidden='git ls-files -v | grep -v ^H'
alias git-status-sans-tom="git-status | egrep -v '(^|[-_/.])tom([-_/.]|$)'"
alias git-status-tom=git-status-sans-tom
# TODO: work out better alias name
## NOTE: short ones just used for frequent aliases
alias git-stat=git-status-sans-tom
alias gstat=git-stat
alias gnext=git-next-checkin
## NOTE: name avoid tab-completion conflict with git-next-checkin (i.e., git-n)
alias git-diff-name-only-main='git diff --name-only main..HEAD | cat'
#
# git-rename-revert(file, ...): renames FILE with data and then reverts
# note: uses touch to avoid extraneous error message
# TODO2: move into git-aliases.bash
function git-rename-revert {
    rename-with-file-date "$@" && touch "$@";
    git-revert-file-alias "$@";
}

# Other misc. stuff
alias nvidia-batched='batch-nvidia-smi.sh'
alias nvidia-batched-advanced='ADVANCED_USAGE=1 nvidia-batched -'
alias nvidia-top='nvtop'
alias nvsmi=nvidia-smi

# convert-emoticons-aux(cmd, arg, ...): runs command and converts emoticons to text
# ex: convert-emoticons-aux black /tmp/__init__.py
# note: stderr redirected onto stdout
function convert-emoticons-aux {
    "$@" 2>&1 | convert-emoticons-stdin
}

#...............................................................................
# Python stuff

# plint(...): shortcut for python-lint
simple-alias-fn plint 'PAGER=cat python-lint'
# shellcheck disable=SC2016
{
# plint-torch(...): pylint w/ torch no-member warnings, etc. ignored
alias-fn plint-torch 'plint "$@" | egrep -v "torch.*(no-member|no-name-in-module)"'
# plint-tester-testee(filename): run pylint over test file and tested file
function plint-tester-testee {
    local script="${1:-}"
    local test_script="tests/test_$script"
    if [[ (! -e "$script") || (! -e "$test_script") ]]; then
        ## TODO: local func="${BASH_SOURCE[0]:-func}"
        ## DEBUG: echo "${BASH_SOURCE[@]}"
        local func=plint-tester-testee
        echo "Usage: [PYLINT=prog] [TEST=B] [PYTEST_OPTS=text] $func script"
        echo "ex: TEST=1 PYLINT=python-lint-work $func cut.py"
        if [ ! -e "$test_script" ]; then
            echo "Error: can't find \"$test_script\": this should be run from same dir as script being tested"
        fi
        return
    fi
    if [ "${VERBOSE:-0}" == "1" ]; then
        echo "$script"
        echo "$test_script"
    fi
    
    # Show python lint result
    local pylint_result
    local pylint="${PYLINT:-python-lint}"
    pylint_result=$($pylint "$script" "$test_script")
    local pylint_status=$?
    if [ "$pylint_result" != "" ]; then
        echo "$pylint_result"
    fi
    ## DEBUG: echo "pylint_status=$pylint_status"

    # Test the script (n.b., verifies whether to proceed when pylint errors)
    if [ "${TEST:-0}" == "1" ]; then
        # check for specific error ignoring module line  (e.g., *...* Module mezcla.cut)
        # ex: "cut.py:10:0: C0301: Line too long (103/100) (line-too-long)"
        if [[ $pylint_result =~ [0-9]:[0-9] ]]; then
            local newline_tab=$'\n\t'
            ## TODO4: add support for reading response (e.g., N)
            pause-for-enter "pylint issues:${newline_tab}proceed? (Enter for Y otherwise ^C)"
        fi
        test-python-script "$test_script"
    fi
    return "$pylint_status"
}
}
#
# plint-tester-testee-strict: likewise with pytest run strict mode
function plint-tester-testee-strict {
    TEST=1 PYTEST_OPTS="--runxfail ${default_pytest_opts[*]}" plint-tester-testee "$@";
}
# plint-tester-testee-method-strict: likewise for just a method
function plint-tester-testee-method-strict {
    local method="${1:-}";
    shift;
    TEST=1 PYTEST_OPTS="--runxfail -k $method ${default_pytest_opts[*]}" plint-tester-testee "$@";
}
# plint-tester-testee-regular: similarly without strict
simple-alias-fn plint-tester-testee-regular 'TEST=1 plint-tester-testee';
## TODO3?: plint-tester-testee-method-regular

# clone-repo(url, args, ...): clone github repo at URL into current dir with logging
# example: git-clone-alias https://github.com/ChromeDevTools/devtools-frontend --branch main --single-branch --depth 1
# TODO2: move to git-related section (better yet into git-aliases.bash)
function clone-repo () {
    local url repo log
    url="${1:-}"
    shift
    ## TODO4: rework args to use last one as repo
    local args
    args=("$@")
    repo=$(basename "$url" .git)
    log="_clone-$repo-$(T).log"
    # maldito linux: -c option required for command for
    # shellcheck disable=SC2086
    if [[ ("$(under-linux)" == "1") || ("$(under-cygwin)" == "1") ]]; then
        command script "$log" -c "git clone ${args[*]} '$url'"
    else
        command script "$log" git clone "${args[@]}" "$url"
    fi
    #
    ls -R "$repo" >> "$log"
    check-errors-excerpt "$log"
    ## Note: outputs warning that script now done (to avoid user closing the window assuming script active)
    ## TODO: add trace-stderr
    echo "FYI: script-based clone done (see $log)" 1>&2
}
# black-plain(file): run black python reformatted over FILE filtering out emoticons
simple-alias-fn black-plain 'convert-emoticons-aux black'
alias batspp-simple=simple_batspp.py
alias batspp-prep=jupyter_to_batspp.py

# run-python-script(script, args): run SCRIPT with ARGS with output to dir/_base-#.out
# and stderr to dir/_base-#.log where # is value of global $_PSL_.
# The arguments are passed along unless USE_STDIN is 1.
# note: Checks for errors afterwards. Uses non-locals _PSL_, out_base and log.
function run-python-script {
    ## DEBUG: trace-vars _PSL_ out base log
    if [ "${1:-}" = "" ]; then
        echo "Usage: [ENV-OPTIONS] run-python-script script arg ..."
        echo "   ENV-OPTIONS: [USE_STDIN=B] [USE_STDOUT=B] [PROFILE_SCRIPT=B] [TRACE_SCRIPT=B] [PYTHON_DEBUG_LEVEL=n] [PYTHON_OUT_DIR=p] [KEEP_EMPTY_OUT=b] [PYTHON=path] [PYTHON_RUN_LABEL=str]"
        echo "note:"
        echo "- PYTHON_DEBUG_LEVEL uses 4 by default (unless regular DEBUG_LEVEL higher)"
        echo "- PYTHON_OUT_DIR is script dir unless a full path"
        return
    fi
    # Check args
    # note: "tests" might be specified for script (e.g., test-python-script tests)
    local script_path="${1:-}"
    if [ ! -e "$script_path" ]; then
        ## BAD: script_path="$(which "$script_path")"
        # Uses script path based on Bash path if exists
        local temp_script_path
        temp_script_path="$(which "$script_path")"
        if [ -e "$temp_script_path" ]; then
            script_path="$temp_script_path"
        fi
    fi
    shift
    local script_args=("$@")
    local script_dir
    script_dir="$(dirname "$script_path")"
    local script_base
    local default_out_dir="$script_dir"
    if [[ $default_out_dir =~ ^/.* ]]; then
        default_out_dir="."
    fi
    local out_dir="${PYTHON_OUT_DIR:-"$default_out_dir"}"
    script_base="$(basename "$script_path" .py)"
    # TODO: find shortcut for min
    python_debug_level=${PYTHON_DEBUG_LEVEL:-$(max DEBUG_LEVEL 4)}
    #
    # Run script and check for errors
    # note: $_PSL_, $log and $out are not local, so available to user afterwards
    # TODO3: rework to avoid problem with _PSL_ not being updated (or at least detect the error)!
    declare -g _PSL_ base log out PYTHON      # global declaration
    local module_spec=""
    (( _PSL_++ ))
    # TODO3: add OUT_BASE to override default
    local run_label="${PYTHON_RUN_LABEL:-"run"}"
    run_label=$(echo "$run_label" | perl -pe 'chomp; s/\.$//;')
    local out_base
    out_base="$out_dir/_$script_base.$(TODAY).$run_label.$_PSL_"
    if [ "${PROFILE_SCRIPT:-}" == "1" ]; then
       out_base="$out_base.profile"
       module_spec="-m cProfile -o $out_base.data"
    fi
    if [ "${TRACE_SCRIPT:-}" == "1" ]; then
       out_base="$out_base.trace"
       module_spec="-m trace --trace"
    fi
    base="$out_base"
    reference-variable "$base"
    log="$out_base.log"
    out="$out_base.out"
    ## DEBUG: trace-vars _PSL_ base out log
    local python_arg="-"
    # shellcheck disable=SC2086
    {
        if [ "${USE_STDIN:-0}" == "1" ]; then
            # note: assumes python script uses - to indicate stdin as per norm for mezcla
            ## TODO2:
            echo "${script_args[*]}" | DEBUG_LEVEL=$python_debug_level $PYTHON $module_spec "$script_path" $python_arg > "$out" 2> "$log"
        else
            # note: disables - with explicit arguments or if running pytest
            if [[ ("${script_args[*]}" != "") || ($PYTHON =~ pytest) ]]; then python_arg=""; fi
            if [ "${USE_STDOUT:-1}" == "1" ]; then
                DEBUG_LEVEL=$python_debug_level $PYTHON $module_spec "$script_path" "${script_args[@]}" $python_arg > "$out" 2> "$log"
            else
                # TODO3: extend to handle special case with USE_STDIN
                DEBUG_LEVEL=$python_debug_level $PYTHON $module_spec "$script_path" "${script_args[@]}" $python_arg > "$log" 2>&1
                touch "$out"
            fi
        fi
    }
    # Finalize code profiling
    if [ "${PROFILE_SCRIPT:-}" == "1" ]; then
       alias-python -m mezcla.format_profile "$out_base.data" > "$out_base.list"
    fi
    # Show output and sample of errors, along with file size info
    tail "$log" "$out" | truncate-width
    check-errors-excerpt "$log" "$out"
    ## TEMP: remove emtpy output file (TODO3: streamline -e/-s tests below)
    if [ "$python_debug_level" -ge 4 ]; then
        ls -lt "$log" "$out"
    fi
    # note: omitting empty-output pruning useful for background job (e.g., "run-python-script ... &")
    if [ "${KEEP_EMPTY_OUT:-0}" == "0" ]; then
        if [[ (-e "$out") && (! -s "$out") ]]; then
            command rm -v "$out"
        fi
    fi
}
# run-python-script-reset(): reset variables used in run-python-script
function run-python-script-reset {
    declare -g _PSL_
    _PSL_=0
    trace-vars _PSL_
}
# run-python-app: invoke run-python-script-reset in background
## NOTE: workaround for Bash quirk with subshell-specific _PSL_ due to '... &'
function run-python-app {
    (( _PSL_++ ))
    _PSL_=$_PSL_ run-python-script "$@" &
}

# pytest stuff
## UPDATE: 05/09/2006: adds summary for all at end
# options: --vv: doubly verbose; --capture=no: don't capture stderr; -rA: report all
# shellcheck disable=SC2206
default_pytest_opts=(${PYTEST_OPTS:-"-s"})
#
# test-python-script(test-script): run TEST-SCRIPT via pytest
function test-python-script {
    if [ "${1:-}" = "" ]; then
        echo "Usage: [PYTEST_OPTS=[\"${default_pytest_opts[*]}\"]] [PYTEST_DEBUG_LEVEL=N] [PYTEST=path] test-python-script script"
        echo "Note: When debugging you might need to use --runxfail and -s to see full error info."
        echo "The debugging level defaults to 5 (unlike run-python-script)."
        return
    fi

    # Derive test script filename
    local test_script="${1:-}"
    shift
    # note: specifying "tests" for script handled indirectly;
    # this also handles cases like "tests/misc_tests.py" without associated module.
    ## DEBUG: echo "checking script $test_script"
    if [ -e "tests/test_$test_script" ]; then
        # Add test/test_ prefix (e.g., debug.py => tests/test_debug.py)
        test_script="tests/test_$test_script"
    else
        # Insert tests directory and test_ prefix (e.g., mezcla/debug.py => mezcla/tests/test_debug.py)
        local alt_test_script
        alt_test_script="$(dirname "$test_script")/tests/test_$(basename "$test_script")"
        ## DEBUG: echo "checking alternative script $alt_test_script"
        if [ -e "$alt_test_script" ]; then
            test_script="$alt_test_script"
        fi
    fi
    #
    if [ -e "$test_script" ]; then
        true;
    else
        ## NOTE: Pauses before executing all tests from running due to run-python-script/pytest quirk
        sleep-for 3 "Warning: cannot resolve test for $test_script" 1>&2
    fi

    # Run the test
    local pytest_opts="${PYTEST_OPTS:-"${default_pytest_opts[*]}"}"
    # TODO3: drop inheritance spec in summary
    # ex: "tests/test_convert_emoticons.py::TestIt::test_over_script <- mezcla/unittest_wrapper.py XPASS" => "tests/test_convert_emoticons.py::TestIt::test_over_script XPASS"
    PYTHON_DEBUG_LEVEL="${PYTEST_DEBUG_LEVEL:-5}" PYTHONUNBUFFERED=1 PYTHON="$PYTEST $pytest_opts" run-python-script "$test_script" "$@" 2>&1;
    # Summarize result (n.b., redundant in case check-errors excerpt in run-python-script obscures pytest summary
    echo -n "Summary: "
    tail --lines=1 "$out" | extract-matches "=== ([^=]+) ==="
}
#
# test-python-script-method(test-name, ...): like test-python-script but for specific test
function test-python-script-method {
    local method="${1:-}";
    shift;
    PYTEST_OPTS="-k $method ${default_pytest_opts[*]}" test-python-script "$@";
}
#
# test-python-script-strict(test-script): run TEST-SCRIPT via pytest with xfail ignored
function test-python-script-strict {
    PYTEST_OPTS="--runxfail ${default_pytest_opts[*]}" test-python-script "$@";
}
#
# test-python-script-method-strict: likewise for just a method
function test-python-script-method-strict {
    local method="${1:-}";
    shift;
    PYTEST_OPTS="--runxfail -k $method ${default_pytest_opts[*]}" test-python-script "$@";
}
#
# run-main: invoke main.py with debug level 5 or higher
## TODO3: lower debug level to 4 (e.g., Android apps stable)
function run-main {
    DEBUG_LEVEL="$(max "${DEBUG_LEVEL:-}" 5)" run-python-script ./main.py;
}
# run-main-app: invoke main.py in background
## NOTE: workaround for Bash quirk with subshell-specific _PSL_ due to '... &'
## TODO3: add run-python-app
function run-main-app {
    (( _PSL_++ ));
    _PSL_=$_PSL_ run-main &
}

# disable-python-warnings(): Ignore warning due to Pydantic quirks
## TODO:PYTHONWARNINGS="ignore:::pydantic"
# Note: Format is PYTHONWARNINGS="action:message:category:module:lineno";
# but, have to use the Sledge hammer approach due to Pydantic module organization.
function disable-python-warnings {
    ## TODO: export PYTHONWARNINGS="ignore::UserWarning,ignore::LangChainDeprecationWarning"
    ## NOTE: maldito langchain makes life difficult
    ##    isinstance(LangChainDeprecationWarning, UserWarning) => False
    export PYTHONWARNINGS="ignore"
}
 
# pip-freeze([env_name=""]): save pip freeze in _pip-freeze-$ENV_NAME-ddMMMyy.log,
# where ENV_NAME defaults to virtual env root dir basename (e.g., android-py-3-11) if python3
# is in /usr/local/misc/programs/anaconda3/envs/android-py-3-11/bin
## TODO2: handle non-venv directories better (rather than using interactive override)
## note: the ghost of python 2 lives on--ex: need for explicit python3 [WTH?!]
function pip-freeze {
    # TODO2: rework via cmd-output
    local env_spec=""
    local env_name="${1:-""}"
    # derive default env name label from python bin path
    # ex: /Users/eafqe/python/.venv-nlp-py-12/bin/python => .venv-nlp-py-12
    if [ "$env_name" == "" ]; then
        env_name="$(which python3 | extract-matches "([^\/]+)\/bin\/python")"
    fi
    if [ "$env_name" == "" ]; then
        # note: options: -e use readline; -i initialize readline buffer; -r backslash is not an escape
        ## TODO2: make interactive override an option
        env_name="$(which python3 | perl -pe "s@$HOME/+@@; s@.python3?@@; s@/+@-@g;")"
        echo "Override env label for pip-freeze affix ($env_name)?"
        read -r -e -i "$env_name" env_name
    fi
    if [ "$env_name" != "" ]; then
        env_spec="-$env_name"
    fi
    local freeze_file
    freeze_file="_pip-freeze${env_spec}-$(T).log"
    freeze_file="${freeze_file//--/-}"
    rename-with-file-date "$freeze_file"
    pip3 freeze > "$freeze_file"
    $PAGER "$freeze_file"
}

# venv-activate([dir=venv]): activate VENV and add python to xterm
function venv-activate {
    local dir="${1:-venv}"
    source "$dir/bin/activate"
    add-conda-env-to-xterm-title
    which python3
    python3 --version
}

# ansifilter-typescript(arg, ...): invoke adaptive_log_filter.py with ARG(s)
simple-alias-fn ansifilter-typescript 'alias-python-which adaptive_log_filter.py --collapse'

#-------------------------------------------------------------------------------
# Jupyter notebook stuff
 
# export-notebook(file, out): export file[.ipynb] to OUT (or $TMP/_file[.py])
# With env. PRETTY=1, the result is pretty printed for readability
## TODO2: add option for Bash (n.b., better yet infer via metadata)
function export-notebook {
    local notebook="${1:-}"
    local out_path="${2:-}"
    local pretty="${PRETTY:-0}"
    local relative="${RELATIVE:-0}"
    local tmp="${TMP:-/tmp}"
    if [ "$relative" == "1" ]; then
        # use temp subdir based on notebook dir (e.g., /tmp/notebooks/indexing/pim)
        tmp="$TMP/$(dirname "$notebook")"
    fi
    mkdir -p "$tmp"
    if [ "$out_path" == "" ]; then
        # put exported script in temp dir
        out_path="$tmp/$(basename "$notebook" .ipynb).py";
    fi
    rename-with-file-date "$out_path" "$out_path".pylint
    jupyter nbconvert "$notebook" --to script --stdout > "$out_path"
    if [[ "${RUN_PYLINT:-0}" == "1" ]]; then
        python-lint "$out_path" > "$out_path".pylint
        $EGREP -v 'get_ipython|missing-module-docstring' "$out_path".pylint
    fi
 
    # Account for indentation
    perl -i.bak -0777 -pe 's/\n\n( +)/\n${1}#\n${1}/g;' "$out_path"
   
    # Pretty print
    if [ "$pretty" != "0" ]; then
        # Make sure run_cell_magic are split across lines for sake of diff
        # ex: "get_ipython().run_cell_magic('time', 'x += 1\ny += 2\n'...)" => "... 'x += 1\n" \\<newline>\ny += 2\n \\<newline>'...)"
        perl -i.bak -pe 'while (/^get_ipython.*\\n/) { s/^(get_ipython.*)\\n/${1} \\\\\n/g; }' "$out_path"
    fi

    # Make read-only and show line count, etc.
    chmod -w "$out_path"
    wc "$out_path"
}
function export-notebook-temp { TMP=_temp export-notebook "$@"; }
 
 
# run-notebook(jupyter-notebook): runs notebook in batch mode. The script is exported
# to $TMP/basename.py and the output.log is placed in ./basename.out/.log.
#
IPYTHON_TMP="$TMP/ipython"
IPYTHON=(command ipython --no-confirm-exit --simple-prompt --ipython-dir="${IPYTHON_TMP:-}")
#
function run-notebook {
    local file="${1:-}"
    local base
    base="$(basename "$file" .ipynb)"
    rename-with-file-date "$TMP/$base.py" "$base".{out,log}
    export-notebook "$file"
    ("${IPYTHON[@]}" "$TMP/$base.py" | ansifilter) > "$base.out" 2> "$base.log"
    check-errors-excerpt "$base.log"
    head "$base.out" "$base.log"
}
 
 
# export-all-notebooks([dir=.], [temp_dir=_temp]): convert all Jupyter notebooks under DIR into Python script under TEMP_DIR
function export-all-notebooks {
    local dir="${1:-.}"
    local temp="${2:-_temp}"
    mkdir -p "$temp";
    for f in "$dir"/*.ipynb; do
        TMP="$temp" export-notebook "$f";
    done
}
 
# compare-exported-notebooks(notebook): compares Python export of current notebook vs. last one saved
function compare-exported-notebooks {
    local file="${1:-}"
    local base
    if [[ ! ("$file" =~ .ipynb) ]]; then
        echo "usage: compare-exported-notebooks notebook.ipynb"
        echo "note:"
        echo "- Exports notebook to python and compares against most recent"
        echo "- Use compare-notebook-scripts to compare .py version"
        return
    fi
    base="$(basename "$file" .ipynb)"
    local temp_dir
    temp_dir="$(dirname "$base.py")/_temp"
    mkdir -p "$temp_dir"
    local python_path="$temp_dir/$base.py"
    PRETTY=1 export-notebook "${1:-}" "$python_path"
    local last
    # note: old version gets timstamp added (e.g., my_notebook.py.08Apr24
    # shellcheck disable=SC2010
    last="$(ls -t "$python_path".* | grep -v .bak | head -1)"
    compare-notebook-scripts --ignore '^# In.*:' "$last" "$python_path"
}
 
# compare-notebook-scripts(export1, export2): Compares EXPORT1 and EXPORT2 of Noteboooks
# passes arguments to compare-log-output.sh (q.v.)
function compare-notebook-scripts {
    compare-log-output.sh --ignore '^# In.*:' "$@"
}
 
# run-jupyter-notebook-pristine(port): invoke jupter notenook w/o startup config
# note: uses fixed DEBUG_LEVEL for warnings (2)
alias run-jupyter-notebook-pristine='DEBUG_LEVEL=2 IPYTHONDIR="${IPYTHON_TMP:-}" run-jupyter-notebook'

#...............................................................................
# Python utiities

# color-test-failures(): show color-coded test result for pytest run (yellow for xfailed and red for regular fail)
# color-test-results: likewise with green for passed and faint green xpassed
function color-output {
    # note: in python 3.12: colout issues a bunch of SyntaxWarnings
    ## TEST: colout --case-insensitive "$@" 2>&1 | grep -v 'SyntaxWarning: invalid escape sequence';
    PYTHONWARNINGS="ignore::SyntaxWarning" colout --case-insensitive "$@" 2>&1 | grep -v 'SyntaxWarning: invalid escape sequence';
}
function color-test-failures {
    cat "$@" | color-output "\b(failed|error)" red | color-output "(xfaile?d?)" yellow;
}
function color-test-results {
    cat "$@" | color-output "\b(failed|error)" red | color-output "(xfaile?d?)" yellow | color-output "\bpassed" green | color-output "xpassed" green faint;
}

# ocr-image(image-filename): run image through optical character recognition (OCD)
# shellcheck disable=SC2016
{
    alias-fn ocr-image-stdout 'tesseract "$@" -'
    alias-fn ocr-image 'tesseract "${1:-}" "${1:-}"; $PAGER "${1:-}".txt'
}

#...............................................................................
# Misc. stuff (e.g., JSON, Yaml)
# 

# json-validate(file): make sure file is valid JSON
function json-validate () {
    local file="${1:-}"
    alias-python -c "import json; from mezcla import system; print(json.loads(system.read_file('$file')))" | head -5 | truncate-width
}

# yaml-validate(file): make suire file is valid YAML
function yaml-validate () {
    local file="${1:-}"
    alias-python -c "from mezcla import file_utils; print(file_utils.read_yaml('$file'))" | head -5 | truncate-width
}

# action-lint-yaml: run Github actions yaml file through actionlint
alias action-lint-yaml='actionlint'

# script-config: open dated typescript under ~/config
function script-config {
    mkdir -p ~/config
    script ~/config/"_config-$(T).log"
}
simple-alias-fn act-plain 'convert-emoticons-aux act'

# para-len-alt(file, ...): show length of each paragraph with embedded newlines replaced with CR's to allow chaining
# note: strips the 0-len paragraph indicator
function para-len-alt { perl -00 -pe 's/\n(.)/\r${1}/g;' "$@" | line-len | perl -pe 's/^0\t//;'; }

# extract-text(document-file): extracts text from structured document file (e.g., Word or PDF)
# note: to avoid hardcoded 'python -m mezcla.extract_document_text' invovation uses awkward which-based approach
## TODO: figure out way for python to pull script from path (as with perl -S)
function extract-text() { alias-python "$(which extract_document_text.py)" "$@"; }
alias xtract-text='extract-text'
alias extract-text-html='html_utils.py --regular'
#
# extract-text-html(filename): extract text from HTML in FILENAME
# shellcheck disable=SC2016
simple-alias-fn extract-text-html 'alias-python -m mezcla.html_utils --regular'
alias extract-html-text='extract-text-html'

# expand-timestamp(text): convert timestamps in TEXT to floating point
# EX: expand-timestamp <<<"in: 2026-06-25T03:52:31.9868345Z" => "in: 2026-06-25T03:52:31.9868345Z 1782373951.986834"
#
## TODO3
## function convert-timestamp {
##     alias-python -c "from mezcla.misc_utils import parse_timestamp as pts; print(pts('$*').timestamp())"
## }
function expand-timestamp {
    # note: time require that cpan DateTime be installed.
    perl -pe 'BEGIN { require "extra.perl"; }
              s/(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d+Z)/
                $1 . " " . parse_iso_timestamp(${1})/ex;'
}

#-------------------------------------------------------------------------------
# MS Office like stuff

# MS Office conversions
function excel-to-csv {
    local file="${1:-}"
    local base;
    base="$(remove-extension "$file")";
    python -c "import pandas as pd; df = pd.read_excel('$file', dtype=str); df.to_csv('$base.csv', index=False, encoding='utf-8-sig');";
}


# libreoffice-text([filename]): open LibreOffice for new text document
# via POE Assistant
function libreoffice-text {
    if missing-options "$@"; then
        function-usage --synopsis "create new LibreOffice text document (or open existing)" --example "memo-para-jefe"
        return        
    fi
    local file="${1:-}"
    file="${file%.odt}.odt"

    # Only create if missing
    if [[ ! -e "$file" ]]; then
        touch -- "$file"
    fi
    run-app libreoffice --writer "$file"
}
#
## OLD/BAD:
## libroffice-text-from-html-clipboard(filename): creates LibreOffice document from clipboard HTML data
## # via POE Assistant
## function libroffice-text-from-html-clipboard() {
#
# libreoffice-text-from-html-clipboard(filename): creates LibreOffice document from clipboard HTML data
# via POE Assistant
function libreoffice-text-from-html-clipboard() {
    local base="${1:-}"
    base="${base%.odt}"
    local doc_file="$base.odt"
    local doc_exists=false
    if [[ -e "$doc_file" ]]; then doc_exists=true; fi
    if missing-options "$@" || $doc_exists ; then
        function-usage --synopsis "create LibreOffice text document from clipboard" --example "$HOME/Documents/chat-google-gemini-billing"
        $doc_exists && { printf "Error: new filename should be specified:\n    "; ls -lt -- "$doc_file"; }
        return 1
    fi
    local temp_html
    temp_html="$TEMP/$(basename "$base.html")"

    # Copy from clipboard and make sure html header included
    rename-with-file-date "$temp_html"
    xclip -selection clipboard -t text/html -o > "$temp_html"
    if [ "" == "$(grep "<body>" "$temp_html")" ]; then
        ## BAD: perl -i.bak -pe 's@.*@<!DOCTYPE html><html lang="en">\n$&\n</body></html>\n@;' "$temp_html"
        # ex: <pre><font ...></pre> => <!DOCTYPE html><html lang="en"><pre>...</pre></html>"
        perl -i.bak -pe 's@.*@<!DOCTYPE html><html lang="en">\n$&\n</html>\n@;' "$temp_html"
    fi

    # Remove inline border styles to avoid extraneous borders around text
    # note: LibreOffice renders zero-width or transparent borders as black hairlines;
    # this leaves 'box-sizing: border-box' intact but also drops any intentional borders.
    # ex: style="box-sizing: border-box; border: 0px solid lab(90.952 0 0); margin: 0px;" => style="box-sizing: border-box; margin: 0px;"
    ## NOTE: Change facilitated by Claude Code using model Claude Fable 5.2
    perl -i -pe 's@(?<![-\w])border(-[a-z]+)*\s*:[^;"]*;?\s*@@g' "$temp_html"

    # Convert HTML to document and then open
    libreoffice --headless --convert-to odt "$temp_html" --outdir "$(dirname "$base")"
    libreoffice "$doc_file" &
}
alias libreoffice-from-clipboard=libreoffice-text-from-html-clipboard
simple-alias-fn libreoffice-to-pdf 'libreoffice --headless --convert-to pdf'
alias extract-pdf=libreoffice-to-pdf

#-------------------------------------------------------------------------------

# Github/ssh stuff
# ssh-cache: activate ssh agent and add user's private key
function ssh-cache {
    # note: ignores SC2046 (warning): Quote this to prevent word splitting
    # shellcheck disable=2046
    eval $(ssh-agent)
    local one_month=$((60 * 60 * 24 * 31))
    ssh-add -t "$one_month" "$HOME/.ssh/id_$USER"
}
alias ssh-access=ssh-cache

# consolidate-notes[-here](): create index of notes for use with grepl-entry
# note: older here version sets the xterm title
alias consolidate-notes-here="consolidate-notes.bash --"
alias consolidate-notes="consolidate-notes.bash --skip-xterm-title --"
 
# copy-relative(path, dir): copy file at PATH to DIR/PATH
function copy-relative {
    local path="${1:-}";
    local dir="${2:-}";
    copy "$path" "$dir/$path";
}

#...............................................................................
# Bash stuff

# bashrc(): [re-]source .bashrc
alias bashrc='source ~/.bashrc'

# shell-check-last-snippet(notes-file): extract last Bash snippet from notes
# file and run through shellcheck
# The snippet should be bracketted by lines with "$: {" and "}"
function shell-check-last-snippet {
    # shellcheck disable=SC2002
    cat "${1:-}" | perl -0777 -pe 's/^.*\$:\s*\{(.*)\n\s*\}\s*[^\{]*$/${1}\n/s;' | shell-check --shell=bash -;
}

# Viewing images, etc.
# get-last-snapshot(dir=.): return last image in DIR (sorted by date)
# view-last-snapshot(dir=.): view last image in DIR (sorted by date);
# when AS_THUMBNAIL, as thumbnail is displayed (for PREVIEW_TIME)
# TODO3: add more general image retrieval (not just popular extensions)
# note: uses nullglob so that unmatched wildcards expand to nothing
function get-last-snapshot {
    local dir="${1:-.}"
    local image;
    shopt -s nullglob
    image="$(realpath "$(ls -t "$dir/"*.png "$dir/"*.jpg /dev/null | head -1)")";
    shopt -u nullglob
    echo "$image";
}
function view-last-snapshot {
    local image dir
    image=$(get-last-snapshot "$@")
    if [ "$image" != /dev/null ]; then
        echo "Viewing image $image"
        if [ "${AS_THUMBNAIL:-0}" == "1" ]; then
            show-thumbnail "$image"
        else
            start "$image"
        fi
    else
        ## TODO2: add better error handling and default dir coordination
        dir="${*:-.}"
        echo "Warning: no snapshots found (e.g., in dir '$dir')"
    fi
}
function view-last-snapshot-thumbnail { AS_THUMBNAIL=1 view-last-snapshot "$@"; }
#
function show-thumbnail {
    : "show-thumbnail(image-path): shows a thumbnail for IMAGE [for env:PREVIEW_TIME secs]"
    local preview_time="${PREVIEW_TIME:-5}"
    local H W
    W=256
    H=$((9*$W/16))
    timeout "$preview_time" feh --borderless --geometry="${W}x${H}-0-0"  --scale-down "$@" &
}


# shell-check-stdin(): run shell-check over stdin
function shell-check-stdin {
    ## DEBUG: echo "in shell-check-stdin: args='$*'"
    echo "Enter snippet lines and then ^D"
    shell-check -
    [[ $? -eq 0 ]] && echo "shellcheck OK"
}
#
# shell-check-loose(): run shellcheck with relaxed rules
# shell-check-stdin-loose(): likewsie over stdin
cond-export LOOSE_SHELL_CHECK_EXCLUDE "SC2046,SC2068,SC2086"
# shellcheck disable=SC2016
simple-alias-fn shell-check-loose 'shellcheck --exclude="${LOOSE_SHELL_CHECK_EXCLUDE:-}"'
function shell-check-stdin-loose {
    SHELL_CHECK_EXCLUDE="$LOOSE_SHELL_CHECK_EXCLUDE,$SHELL_CHECK_EXCLUDE" shell-check-stdin "$@"
}

# tabify(text): convert spaces in TEXT to tabs
# note: consecutive spaces become one tab
# TODO: account for quotes
function tabify {
    perl -pe 's/ +/\t/g;'
}
# trace-vars(var, ...): trace each VAR in command line to stderr
# note: output format: VAR1=VAL1; ... VARn=VALn;
# TODO2: fix bug with trailing whitespace being ignored
function trace-vars {
    local var
    local value
    for var in "$@"; do
        ## TODO3: get old eval/echo approach to work in general
        ## # shellcheck disable=SC2027,SC2046
        ## echo -n "$var="$(eval echo "\$$var")"; "
        ## TODO: value="$(eval "echo \$$var")"
        ## NOTE: See https://stackoverflow.com/questions/11065077/the-eval-command-in-bash-and-its-typical-uses
        ## OLD: echo -n "$var=$(eval echo "\${$var}"); " 1>&2
        # note: uses single quotes around values if needed (via Gemini)
        ## OLD: printf '%s=%s; ' "$var" "${!var@Q}" >&2
        value="${!var-}"
        if [[ $value =~ ^[a-zA-Z0-9_./:-]+$ ]]; then
            printf '%s=%s; ' "$var" "$value" >&2
        else
            printf '%s=%s; ' "$var" "${value@Q}" >&2
        fi
    done
    echo 1>&2
}
# trace-array-vars(var, ...): trace each ARRAY in command line
# note: output format: ARR1=(VAL11 ... VAL1n); ARR2=(VAL21 ... VAL2n);
function trace-array-vars {
    local var
    for var in "$@"; do
        # note: ignores SC1087 (error): Use braces when expanding arrays
        # shellcheck disable=SC2027,SC2046,SC1087
        echo -n "$var=("$(eval echo "\${$var[@]}")"); "
    done
    echo
}
# trace-vars-export: add "export" before "var=value;" output
function trace-vars-export {
    trace-vars "$@" 2>&1 | perl -pe 's/(^|(; ))(\w+)=/${2}export ${3}=/g;' 1>&2
}

# remote-prompt([prompt="_nickname[0]", suffix-"@']): set prompt to _N@ where N is first letter of host nickname
# note: uses SUFFIX for @ id specified
function remote-prompt {
    local prompt="${1:-}"
    local suffix="${2:-"@"}"
    if [ "$prompt" = "" ]; then prompt="_$(echo "${HOST_NICKNAME:-}" | perl -pe 's/^(.).*/${1}/;')$suffix"; fi
    reset-prompt "$prompt"
}
alias-fn remote-prompt-root 'remote-prompt "" "#"'
# TODO3: put alias aliases in separate file to minimize clutter (e.g., to be enabled upon temporary memory lapse)
alias root-prompt-remote=remote-prompt-root
#
# reset-prompt-label(label): reset part of prompt prior to $, #, etc. with text
# For example, if PS_symbol is 'clone $' and label "alt-clone", the result would
# set PS_symbol to 'alt-clone $'
# note: Issues warning if $PS_symbol not set to avoid messing with PS1, etc.
function reset-prompt-label {
    local label="${1:-}"
    local old_symbol="$"
    declare -g PS_symbol                # global declaration
    if [ "$PS_symbol" == "" ]; then
        echo "Warning: reset-prompt-label assumes PS_symbol usage" 1>&2
    fi
    ## TODO2: if [[ $PS_symbol =~ ^[\w\s+][\W+]$ ]]; then
    if [[ $PS_symbol =~ [^A-Za-z0-9\ _-]$ ]]; then
        # TODO3: avoid duplication of regex
        # NOTE: ideally should be like @vals = $(get_matches(regex))
        # Change facilitated by Antigravity AI Assistant using Gemini 3.1 Pro (Low)
        old_symbol=$(echo "$PS_symbol" | perl -pe 's/^([\w\s\-]+)(.*\W)$/${2}/;')
        ## DEBUG: trace-vars old_symbol
    else
        echo "FYI: PS_symbol w/o trailing symbol: '$PS_symbol'" 1>&2
    fi
    reset-prompt "$label $old_symbol"
}
# reset-prompt-here(): sets prompt label to dir basename with existing PS_symbol proper (e.g., "alt $" => "bin $")
# shellcheck disable=SC2016
## BAD: alias-fn reset-prompt-here 'reset-prompt-label "$(basename $PWD)"'
function reset-prompt-here {
    reset-prompt-label "$(basename "${PWD:-}")";
}
# reset-prompt-alt/NOTES/...(): resets prompt label to affix;
# example: alias reset-prompt-NOTES='reset-prompt-label NOTES'
for label in alt NOTES; do
    eval "alias reset-prompt-$label=\"reset-prompt-label $label\""
done
alias alt-xterm-title='reset-prompt-label alt'

# pristine-bash(): invoke Bash with fresh environment, with prompt to 'pristine $' as a reminder
function pristine-bash {
    env --ignore-environment PS1='pristine $ ' bash --noprofile --norc
}

# indent-text([filename]): indent text in input by 4 spaces
# echo "some text" | indent-text => "    some text"
function indent-text {
    perl -pe "s/^/    /;" "$@";
}

#...............................................................................
# Organizer stuff

# rename-adhoc-notes(): rename adhoc notes under $PWD from HOST-adhoc-notes to {dir-basename}-adhoc-notes-HOST
# shellcheck disable=SC2016
alias-fn rename-adhoc-notes 'rename-files -q "$(get-host-nickname)-adhoc-notes" "$(basename $PWD)-adhoc-notes-$(get-host-nickname)"'

#...............................................................................
# Temp file (n.b., for use with online tools like AI assistants)

# copy-to-temp-as-txt(file, ...): copies file to temp and add .txt extension for braindead web upload interfaces (e.g., AI assistants)
# note: basically copy $f ~/temp/$b.txt with touch
# TODO2: apply de-identification
#
function copy-to-temp-as-txt {
    for file in "$@"; do
        local temp_file
        ## TODO3: global TEMP
        declare -g TEMP
        temp_file="$TEMP/$(basename "$file").txt"
        # note: rename .xyz to dot-xyz (e.g., temp/dot-emacs.txt)
        temp_file="$(echo "$temp_file" | perl -pe 's@/\.([^/]+)$@/dot-${1}@;')"
        copy "$file" "$temp_file"
        touch "$temp_file"
    done
}

#...............................................................................
# AI Assistant related

# view-claude-code-transcripts: show Claude Code transcripts reformatted as HTML
alias view-claude-code-transcripts='uvx claude-code-transcripts'

#...............................................................................
# Snapshot related

# rename-last-snapshot(new-name): rename most recent snapshot to NEW-NAME (excluding renamed files)
# Note: includes dated suffix unless date-like one used
# example:
#    $ rename-last-snapshot "sagemaker-users.pnmg"
#    "Screen Shot 2023-02-01 at 12.21.06 PM.png" -> "sagemaker-users.pnmg"
function rename-last-snapshot {
    local new_name="${1:-}"
    # Append dated image suffix unless date-like suffix w/ extension used
    if [[ ! "$new_name" =~ [0-9][0-9]*.png ]]; then
        # TODO: derive timestamp via rename-with-file-date (in case last snapshit taken earlier)
        new_name="$new_name-$(T).png"
    fi
    local last_file
    local pictures_dir="$HOME/Pictures"
    if [ "$(under-cygwin)" == "1" ]; then
        # note: there might be several Screenshots subdirs so use last (n.b., OneDrive quirk)
        pictures_dir="$(ls -td "$HOME/Pictures/Screenshots"* | head -1)"
    fi
    # TODO: have options to use latest file (regardless of name) 
    # shellcheck disable=SC2010
    last_file="$(ls -t "$pictures_dir/"*.png | grep -i '/screen.*shot' | head -1)"
    move "$last_file" "$new_name"

    # Optionally preview result
    # TODO3: add getenv_value helper a la mezcla that gets env. value as well as
    # sets a description.
    if [ "${RENAME_SNAPSHOT_PREVIEW:-0}" = "1" ]; then
        pause-for-enter "About to preview $new_name"
        # TODO2: just preview for a few seconda
        start "$new_name"
    fi
}
alias-fn rename-last-snapshot-no-preview 'RENAME_SNAPSHOT_PREVIEW=0 rename-last-snapshot'
alias rename-last-snapshot-thumbnail='rename-last-snapshot'

#................................................................................
# Media related
#
# fix-transcript-timestamp(file): put text on same line in YouTube transcripts in FILE
alias-fn fix-transcript-timestamp 'perl -i.bak -pe "s/(:\d\d)\n/${1}\t/;" "$@"'
alias youtube-transcript-fix=fix-transcript-timestamp

# youtube-transcript(url, file): download YoutTube transcript at URL to FILE
# TODO1: reconcile with youtube-transcript-alt below
function youtube-transcript {
    # note: checks for missing filename (see yt-transcript macro below)
    if [[ ($# -lt 2) || (${2} =~ ^-.*) || ("${1}" == "--help") ]]; then
        echo "Usage: youtube-transcript url prefix"
        echo ""
        echo "Example:"
        echo "    yt-transcript vivobook 'https://www.youtube.com/watch?v=miJRWAEeuUY'"
        echo ""
        echo "Note:"
        echo "- The prefix forms basis for output file:"
        echo "    {prefix}-youtube-{date}.list"
        echo "  where date uses ddmmmyy format."
        echo ""
        echo "- More details follow (n.b., python script interface):" 
        echo ""
        ## TODO3: add alias for showing condensed mezcla script usage notes
        ## TODO2: alias-python -m mezcla.examples.youtube_transcript --help 2>&1 | perl -pe 's/^/  /g; s/    /   /g;'
        alias-python -m mezcla.examples.youtube_transcript --help 2>&1 | perl -pe 's/    /  /; s/^/  /;'
        return
    fi
    local url="${1:-}"
    local file="${2:-}"
    alias-python -m mezcla.examples.youtube_transcript "$url" > "$file"
    head --verbose "$file"
}
# youtube-transcript-alt(url, file): workaround for bash problem w/ youtube-transcript
# over URL due to missing FILE argument:
#    $ youtube-transcript 'https://www.youtube.com/watch?v=gcgMyRfE8a4&t=247s'
#    bash: : No such file or directory
# Specifically, when FILE option was unspecified, the bad expansion was as follows:
#    $ youtube-transcript 'https://www.youtube.com/...' > ""
# This macro also allows for stdout instead of requiring a file (via use of "-").
# TODO: check for &'s in URL and issue warning
# DUH: The "$file" redirection was causing problems (Thanks, Grok!)
# TODO2: check for other aliases with similar issues
function youtube-transcript-alt {
    local url="${1:-}"
    local file="${2:-}"
    if [[ ("$file" == "") || ("${1:-}" == "--help") ]]; then
        echo "Usage: youtube-transcript-alt url [file | -]" 1>&2
        echo "See youtube-transcript --help for details"  1>&2
        return
    fi
    if [[ "$file" == "-" ]]; then
        alias-python "$(which youtube_transcript.py)" "$url"
    else
        alias-python "$(which youtube_transcript.py)" "$url" > "$file"
    fi
}
# yt-transcript(prefix, url): download YouTube video transcript at URL and save to PREFIX-youtube-mmmyy.list
# note: PREFIX specified before URL for better clarity; see usage under youtube-transcript macro above.
function yt-transcript {
    local prefix="${1:-}"
    local url="${2:-}"
    local filename
    filename="$prefix-youtube-$(todays-date-mmmYY).list"
    youtube-transcript "$url" "$filename"
}

#...............................................................................
# System stuff

# host-nickname(): return HOST_NICKNAME or ~/.host-nickname or tpo-host
function get-host-nickname {
    local nickname="${HOST_NICKNAME:-}"
    if [ "$nickname" = "" ]; then
        nickname="$(grep -v '^#' ~/.host-nickname 2> /dev/null)"
    fi
    if [ "$nickname" = "" ]; then
        nickname="tpo-host"
    fi
    echo "$nickname"
}

#...............................................................................
# Signatures

# derive-signatures(): Generate aliases for signatures from files like ~/info/.home-signature
# example: for ~/info/.po-signature, generate 'alias po-signature="signature po"'
function derive-signatures() {
    local f prefix
    for f in "$HOME/info/".*signature; do
        if [[ ! -e "$f" ]]; then
            echo "Warning: Signature not found: '$f'"
            break
        fi
        prefix="$(echo "$f" | perl -pe 's/^.*\.(.*)-signature/${1}/;')"
        # shellcheck disable=2046
        eval "alias $prefix-signature='signature $prefix'"
    done
}
#
if [[ -e "$HOME/info" ]]; then
    derive-signatures
fi

#...............................................................................
# Archive related

# create-zip(dir): create zip archive with DIR
# note: -r for recursive and -u for update
function create-zip {
    local dir="${1:-}"
    shift
    if [[ ("$dir" == "") || ("$dir" == --help) ]]; then
        ## TODO4: $* =~ --help
        echo "Usage create-zip [dirname]"
        echo "ex: [ENCRYPT=b] [TEMP=d] create-zip /mnt/resmed"
        return
    fi
    local extra_args=()
    if [ "${ENCRYPT:-0}" == "1" ]; then
        extra_args+=("-e")
    fi
    local archive
    archive="${TEMP:-/tmp}/$(basename "$dir").zip"
    echo "issuing: zip -r -u ${extra_args[*]} \"$archive\" \"$dir\""
    # options: -r recursive; -u update
    zip -r -u "${extra_args[@]}" "$archive" "$dir";
}
#
# create-zip-dir(dir=pwd): create zip of DIR in context of parent
function create-zip-from-parent {
    local path="${1:-$PWD}"
    local dir
    dir="$(basename "$path")"
    pushd "$(realpath "$path/..")";
    create-zip "$dir"
    popd
}
alias zip-from-parent=create-zip-from-parent
alias zip-from-parent-encrypted='ENCRYPT=1 zip-from-parent'

#...............................................................................
# Unix stuff

# chmod-execute([args], file): add execute permission for FILE w/ optional ARGS
simple-alias-fn chmod-execute 'chmod --changes +x'

#...............................................................................
# Linux stuff

# calendar: wrapper for cal using ncal variant (n.b., to ensure highlighting)
# options: -b: old-style formatting
alias calendar="ncal -b"
## HACK (can't find ncal via homebrew):
under-macos 1 && alias calendar="cal"

# Ps-time: show processes by time via ps_sort.perl
# shellcheck disable=SC2016
alias-fn ps-time 'LINES=1000 COLUMNS=256 alias-perl ps_sort.perl -time2num -num_times=1 -by=time - 2>&1 | $PAGER'
#
# screen-reattach: restart GNU screen session
# options: -d -RR: reattach a session and if necessary detach or create it
alias-fn screen-reattach 'screen -d -RR'

# image-metadata(file): show metadata about image (e.g., associated text)
simple-alias-fn image-metadata 'identify -verbose'
# show-sd-prompts(file): show keywords in image file for Stable Diffusion prompts
function show-sd-prompts { image-metadata "$@" | egrep --text --ignore-case '(parameters|(negative prompt)):'; }
# sd-style(image): make note that IMAGE has given style
simple-alias-fn sd-note 'todo style: '
simple-alias-fn sd-grotesque 'sd-note grotesque'

# distro-version-info(): show various information related to distribution, including window and display managers
# note: screenfetch sans the ascii art
# distro-version-info-neo(): likewise using newer neofetch
alias distro-version-info='screenfetch -n'
alias distro-version-info-neo='neofetch --off'

# detach-job: disassociate last (GUI) command from terminal (-h is for SIGHUP)
# See https://unix.stackexchange.com/questions/484276/do-disown-h-and-nohup-work-effectively-the-same
alias detach-job='disown -h'

# screenshot-window(): take screen shot of another window in 2 seconds
# TODO3: add option for --screen and for specifying --file
# shellcheck disable=SC2016
simple-alias-fn screenshot-window 'gnome-screenshot --window --delay ${SCREENSHOT_DELAY:-3}'

# show-window-list(): show window title, etc.
alias show-window-list='wmctrl -l'

# curl-save(url): download URL and save in file with similar name
# note: --location enables redirections
# TODO3: strip URL args
alias curl-save='curl --location --remote-name'

# remove-path-entries(pattern): remove entries matching pattern from PATH_VAR and prune duplicate entries
# ex: remove-path-entries "conda|anaconda"
# ex: remove-path-entries cuda LD_LIBRARY_PATH
# note: via Gemini-3 and POE Assistant
function remove-path-entries {
    if missing-options "$@"; then
        function-usage --synopsis "remove env path var entries" --example "games"
        return        
    fi
    local pattern="${1:-}"
    if [[ $pattern =~ \/ ]]; then
       echo "Error: pattern can't contain slashes (/); consider '.' instead."
       return
    fi
    local var="${2:-PATH}"
    local new_value
    ## TODO3: convert to python help to allow for convenient tracing
    ## TODO4:                   ^^^^ typo???
    new_value="$(
        REMOVE_PATTERN="$pattern" \
        TARGET_VAR="${!var}" \
        perl -e '
            require "common.perl";  ## TODO4 make optional (e.g., minimal install)
            my $pattern = $ENV{REMOVE_PATTERN};
            my %seen;
            # Find path entries to retain
            ## TODO2: use two passes to allow for tracing removed components
            ## NOTE: debug_print(L, T) false if no output with level L
            my @parts = grep {
                $_ ne "" &&
                (debug_print(4, "Testing $_\n") || 1) &&      ## always true
                $_ !~ /$pattern/i &&
                (! $seen{$_}++) &&
                (debug_print(3, "Retaining $_\n") || 1) &&    ## TODO3: just trace removals
                &TRUE
            } split(/:/, $ENV{TARGET_VAR});
            # Reconstruct path (n.b., ignores duplicates)
            print join(":", @parts);
        '
    )"
    
    printf -v "$var" '%s' "$new_value"
    eval 'export $var'
}


#...............................................................................
# Linux admin

# free-memory: show available memory
alias free-memory='free --wide --human | grep -v Swap:'
# clear-cache: clear disk cache
# See https://linux-mm.org/Drop_Caches and https://www.linuxatemyram.com
# TODO: get this to work completely; explain Admin filter
## NOTE: 71 is ANSI color index for mediumseagreen (#5faf5f)
simple-alias-fn clear-cache 'echo; date; echo before; free-memory; sync; sysctl vm.drop_caches=3; echo after; free-memory | colout "free" 71'

#...............................................................................
# Emacs related

# reset-under-emacs: clear settings added for Bash under emacs
# note: for use in external terminal invoked under Emacs term (e.g., via gterm)
function reset-under-emacs {
    unset UNDER_EMACS SCRIPT_PID
    all-tomohara-settings
}
simple-alias-fn emacs-wide-horizontal 'tpo-invoke-emacs.sh -geometry 288x50 -eval "(split-window-right)"'

# df-h(dir=[.], ...): show DIR disk free in human readable format
function df-h {
    local dirs=("${@:-.}")
    df -h "${dirs[@]}"
}

#................................................................................
# Media stuff

# make-screencast-video: produce video capturing the screen interaction
alias make-screencast-video=kazam

#-------------------------------------------------------------------------------
# Other stuff

# oscar: run Open Source CPAP Analysis Reporter
alias oscar="run-app OSCAR"

# 1pass: run 1password (snap)
alias 1pass="run-app 1password"

# pinta image editor
alias pinta='run-app pinta'

# Docker
# shellcheck disable=SC2046
function docker-cleanup {
    pause-for-enter "Removing all docker containers, images, etc. (Press Enter to proceed or ^C to abort)"
    # shellcheck disable=SC2046
    {
        docker rm -vf $(docker ps -aq)
        docker rmi -f $(docker images -aq)
        docker system prune --force
    }
}

#...............................................................................
# Multimedia stuff

# test-audio: plays a small audio file (to test volume)
simple-alias-fn test-audio 'start /usr/share/sounds/Yaru/stereo/complete.oga'

#................................................................................
# Doubly idiosyncratic stuff (i.e., given "tomohara-proper" part of filename)
# note: although 'kill-it xyz' is not hard to type 'kill-xyz' allows for tab completion
#
alias tomohara-proper-aliases='source "$TOM_BIN/tomohara-proper-aliases.bash"'
## TODO2: add sanity check to detect aliases masking functions (e.g., all-tomohara-aliases).
function all-tomohara-aliases { ALIASES_PROCESSED=0 source "$TOM_BIN/all-tomohara-aliases-etc.bash"; }
## TODO4: fallback version for scripts where TOM_BIN is not preset:
## function all-tomohara-aliases { ALIASES_PROCESSED=0 source "${TOM_BIN:-$(dirname "${BASH_SOURCE[0]:-$0}")}/all-tomohara-aliases-etc.bash"; }
# all-tomohara-aliases-here(): reload tomohara aliases from current directory showing invocations
function all-tomohara-aliases-here {
    # note: fixes DEBUG_LEVEL at detailed (4)
    DEBUG_LEVEL=4 TOM_BIN="${PWD:-}" all-tomohara-aliases
}
# all-tomohara-settings(): enable tomohara settings as well as aliases
# note: a function (not an alias) so that env-var prefixes carry over to both
# parts (with an alias, "V=1 all-tomohara-settings" only affects the aliases part)
function all-tomohara-settings {
    all-tomohara-aliases
    source "$TOM_BIN/tomohara-settings.bash"
}
# update-env-path(env_var, old-path, new-path): change OLD-PATH to NEW-PATH in PATH-like ENV-VAR
# note: OLD-PATH only matches at the start of a path component (i.e., ^ or :) and must
# end the component (i.e., : or end-of-string) or continue into a subdir (i.e., /)
# EX: XYZPATH="/home/me/a:/tmp/a:/home/me/a/1"; update-env-path XYZPATH /home/me/a /home/me/z; echo "${XYZPATH:-}"
#     => "/home/me/z:/tmp/a:/home/me/z/1"
function update-env-path {
    (( DEBUG_LEVEL >= 4 )) && echo "${FUNCNAME[0]}" "$@"
    if missing-options "$@" || [ "${3:-}" == "" ]; then
        function-usage --args "env-var old-path new-path" --synopsis "change OLD-PATH to NEW-PATH in PATH-like ENV-VAR" --example "PYTHONPATH /home/me/a /home/me/z"
        return
    fi
    local env_var="${1:-}"
    # note: trailing slashes dropped so that subdirectory matching works
    local old_path="${2:-}"
    old_path="${old_path%/}"
    local new_path="${3:-}"
    new_path="${new_path%/}"
    # note: guards against an empty old-path, which would otherwise match everywhere
    if [ "$old_path" == "" ]; then
        echo "Error: ${FUNCNAME[0]} requires a non-empty old-path" 1>&2
        return 1
    fi
    local old_value="${!env_var}"
    local new_value
    # note: values passed via environment so that perl sees them literally (see remove-path-entries)
    # TODO2: fix the buggy global regex; applied twice to handle adjacent entries
    new_value="$(
        printf '%s' "$old_value" |
            OLD_PATH="$old_path" NEW_PATH="$new_path" \
                perl -pe 's/(^|:)\Q$ENV{OLD_PATH}\E(?=[:\/]|$)/${1}$ENV{NEW_PATH}/g;'
    )"
    #                       path-delim  --------      dir-delim       ++++++++
    if [ "${DEBUG_LEVEL:-0}" -ge 5 ]; then
        echo "issuing: export $env_var='$new_value'" 1>&2
    fi
    printf -v "$env_var" '%s' "$new_value"
    export "${env_var?}"
    if [[ "$(trace-var "$env_var" 2>&1)" =~ $old_path ]]; then
        echo "Warning: problem applying in update-env-path for $env_var"
    fi
}
# all-tomohara-settings-here(): reset TOM_BIN to . and update env path vars, etc.
# note: TOM_BIN must already be set, as it gives the old path to be replaced
function all-tomohara-settings-here {
    ## OLD: local old_tom_bin="${TOM_BIN%/}"
    local old_tom_bin="${TOM_BIN:-}"
    old_tom_bin="${old_tom_bin%/}"
    local new_tom_bin="${PWD:-}"
    local env_var
    if [ "$old_tom_bin" == "" ]; then
        echo "Error: ${FUNCNAME[0]} requires TOM_BIN to be set" 1>&2
        return 1
    fi
    ## TEMP (get revised aliases): all-tomohara-aliases-here

    # Replace existing PATH-related settings
    if [ "$old_tom_bin" != "$new_tom_bin" ]; then
        echo "Updating PATH env vars"
        for env_var in PATH PYTHONPATH PERLLIB; do
            update-env-path "$env_var" "$old_tom_bin" "$new_tom_bin"
            ## TEMP (via Gemini): try again via realpath:
            local old_real
            old_real="$(realpath "$old_tom_bin" 2>/dev/null)"
            if [ -n "$old_real" ] && [ "$old_real" != "$old_tom_bin" ]; then
                update-env-path "$env_var" "$old_real" "$new_tom_bin"
            fi
        done
        if [ "${DEBUG_LEVEL:-0}" -ge 4 ]; then
            echo "Path revision:"
            show-path | cat -n | egrep "($old_tom_bin)|($new_tom_bin)"
        fi
        ## DEBUG:
        local old_usage
        old_usage="$(show-path | grep "${old_tom_bin}[:/]")"
        if [ "$old_usage" != "" ]; then
            echo "Warning: old dir '$old_tom_bin' still used:"
            echo $'\t'"$old_usage"
        fi
        
    fi

    # Update other settings
    export TOM_BIN="$new_tom_bin"
    # note: fixes DEBUG_LEVEL at detailed (4)
    DEBUG_LEVEL=4 all-tomohara-settings
}
#
# note: kill-em targets process name, and kill-it uses pattern (hence riskier)
alias kill-kdiff3='kill-it kdiff3'
alias kill-firefox='kill-it firefox'
alias kill-jupyter='kill-it python.*jupyter'
alias kill-chromiun='kill-it chromium'
alias kill-sleep='kill-em sleep'
alias kill-hp='kill-it hp-systray'
