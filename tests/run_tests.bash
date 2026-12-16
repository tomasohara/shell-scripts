#! /usr/bin/env bash
#
# Wrapper around master_test.py and summary_stats.bash
#
# Note:
# - Includes support for overriding DEBUG_LEVEL and TEST_REGEX for use with Docker,
#   working around quirks for Nektos/Act (see local-workflows.sh).
#
## UPDATE 2026-12-12 2: define env setting fallbacks
## UPDATE 2026-12-12: adds full command-line parsing and --core/all
## UPDATE 2026-10-29: show env. diff after _temp_test_settings.bash

# Helper functions

function usage {
    : "Display command-line usage."
    local script
    script=$(basename "$0")
    echo ""
    echo "Usage: $script [--core | --all] [--help] [-- | -]"
    echo ""
    echo "Examples:"
    echo ""
    echo "TEST_REGEX='clipboard_button' PYTHONPATH=\"\$PWD:\$PWD/tests:\$PYTHONPATH\" ./$script"
    echo "RUN_BASH_TESTS=0 TEST_REGEX='bash2python_diff' ./$script"
    echo ""
    echo "Notes:"
    echo "- The runner automatically prepends the repository root and tests directory to PYTHONPATH."
    echo "- The shorter second form is normally sufficient for Python-only runs; the first remains compatible with template.bash-style invocations."
    echo "- Set RUN_BASH_TESTS=0 when a Python test filter does not select any BatsPP notebooks."
    echo "- The -- option uses defaults and avoids the usage statement."
    echo ""
}

function trace-vars {
    : "Trace variable values"
    local v
    for v in "$@"; do
        echo "$v=$(eval "echo \$$v");"
    done
}

#...............................................................................

# Parse command line
show_usage=0
[ $# -eq 0 ] && show_usage=1
#
while [ $# -gt 0 ]; do
    case "${1:-}" in
        --all)
            export TEST_REGEX="."
            ;;
        --core)
            export TEST_REGEX="((.**tomohara.*aliases.*)|README|pattern-matching|testing-tips)"
            ;;
        -h|--help)
            ## OLD:
            ## usage
            ## exit 0
            show_usage=1
            ;;
        -|--)
            show_usage=0
            ;;
    esac
    shift
done
#
if [ "$show_usage" == 1 ]; then
    usage
    exit 0
fi

# Set bash regular and/or verbose tracing
DEBUG_LEVEL=${DEBUG_LEVEL:-0}
if [ "$DEBUG_LEVEL" -ge 3 ]; then
    echo "in $0 $* [$(date)]"
fi
if [ "${TRACE:-0}" = "1" ]; then
    set -o xtrace
fi
if [ "${VERBOSE:-0}" = "1" ]; then
    set -o verbose
fi
if [[ "${STRICT:-0}" == "1" ]]; then
    set -euo pipefail
fi
dir=$(dirname "${BASH_SOURCE[0]}")

# Make sure directory and parent directory on PATH and PYTHONPATH (at start).
# TODO3: find out why not being done under Github runner (docker OK)
SCRIPT_DIR="$(realpath "$dir/..")"
test_dir="$(realpath "$dir")"
## OLD:
## export PATH="$PATH:$script_dir:$test_dir:$script_dir/archive:$script_dir/adhoc:$script_dir/linux"
## export PYTHONPATH="$PYTHONPATH:$script_dir:$test_dir"
export PATH="$SCRIPT_DIR:$test_dir:$SCRIPT_DIR/archive:$SCRIPT_DIR/adhoc:$SCRIPT_DIR/linux:$PATH"
export PYTHONPATH="$SCRIPT_DIR:$test_dir:$PYTHONPATH"
#
# note: overrides TOM_BIN in case set to another repo
export TOM_BIN="$SCRIPT_DIR"

# Make sure common environment defined
# note: under Github Runner for Windows, USER is not defined (even with Cygwin)
if [ "$USER" = "" ]; then
    ## BAD: USER="${USERNAME:-unknown}"
    export USER="${USERNAME:-unknown}"
    echo "FYI: falling back to USERNAME for USER ($USER)"
fi

# Show main settings
## TODO2: flesh out
echo "Main settings:"
trace-vars DEBUG_LEVEL PYTHONPATH RUN_BASH_TESTS RUN_BASH_TESTS RUN_PYTHON_TESTS TEST_REGEX USER

# Optionally source temporary settings script
# Note: workaround for adhoc environment settings (see local-workflow.sh)
temp_script="$dir/_temp_test_settings.bash"
if [ -e "$temp_script" ]; then
    env_before="$TEMP/_printenv-before-$$.log"
    env_after="$TEMP/_printenv-after-$$.log"
    printenv >| "$env_before"
    source "$temp_script"
    printenv >| "$env_after"
    env_diff="$(diff "$env_before" "$env_after")"
    if [ "$env_diff" != "" ]; then
       echo "FYI: environment changes made via $temp_script: {"
       echo "$env_diff" | perl -pe "s/^/    /;"
       echo "}"
    fi
fi

# Get environment overrides
# TODO3: Get optional environment settings from _test-config.bash
## DEBUG: export DEBUG_LEVEL=6
## TEST: export TEST_REGEX="calc-entropy-tests"
# Show environment if detailed debugging
## OLD: DEBUG_LEVEL=${DEBUG_LEVEL:-0}
if [ "$DEBUG_LEVEL" -ge 5 ]; then
    ## OLD: echo "in $0 $*"
    echo "Environment: {"
    printenv | sort | perl -pe "s/^/    /;"
    echo "   }"
fi

# Run the python tests and then the alias tests
# note: the python stdout and stderr streams are unbuffered so interleaved
## OLD: dir=$(dirname "${BASH_SOURCE[0]}")
python_result=0
if [ "${RUN_PYTHON_TESTS:-1}" == "1" ]; then
    export PYTHONUNBUFFERED=1
    echo -n "Running tests under "
    python3 --version
    python3 "$dir"/master_test.py
    python_result="$?"
fi

# Run the alias tests and show info from show output log (-o)
## TODO: python3 "$dir"/batspp_report.py --text
## TODO2: run via su (or sudo) with a non-root account!
bash_result=0
if [ "${RUN_BASH_TESTS:-1}" == "1" ]; then
    bash "$dir"/summary_stats.bash -o
    bash_result="$?"
fi

# End of processing
if [ "$DEBUG_LEVEL" -ge 3 ]; then
    echo "out $0 [$(date)]"
fi

# Return status code used by Github actions
# *** Note: need to make sure both the Python tests and the bash alias ones get accounted for in the final status code
combined_result=$(($python_result + $bash_result))
exit "$combined_result"
