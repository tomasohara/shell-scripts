#! /usr/bin/env bash
#
# Compare the test-result sections from two shell-scripts test runs.
#
# Each input may be a commit ID, which is resolved through the Github-Tests
# workflow and its Linux test-log artifact, or a downloaded _run_tests.log file.
#
# Note:
# - The Linux artifact is uploaded by .github/workflows/github.yml.
# - Results are sorted by testing script before compare-log-output.sh is called,
#   so discovery-order changes do not obscure actual test-result changes.
#
# TODO:
# - Add support for selecting a non-Linux matrix artifact.
#
## UPDATE 2026-12-18: extracts mean and shows excerpt of diff

# Set bash regular and/or verbose tracing
# - xtrace shows arg expansion (and often is sufficient)
# - verbose shows source commands as is (but usually is superfluous w/ xtrace)
#
if [ "${DEBUG_LEVEL:-0}" -ge 4 ]; then
    echo "$0 $*"
fi
if [[ "${TRACE:-0}" == "1" ]]; then
    set -o xtrace
fi
if [[ "${VERBOSE:-0}" == "1" ]]; then
    set -o verbose
fi
if [[ "${STRICT:-0}" == "1" ]]; then
    set -euo pipefail
    trap 'echo "ERROR status=$? at ${BASH_SOURCE:-$0}:${LINENO} (${FUNCNAME[0]:-main}): $BASH_COMMAND" >&2' ERR
    set -o errtrace
fi

function usage {
    local script
    script=$(basename "$0")
    echo ""
    echo "Usage: $script [--test-summary] [--verbose] [--trace] [--help] snapshot1 snapshot2"
    echo ""
    echo "Each snapshot is a commit ID or a downloaded _run_tests.log file."
    echo ""
    echo "Examples:"
    echo ""
    echo "$script 350ff9602f8e333c510d0fb029fe4f0dddce90c5 80157068"
    echo "$script _run-tests-before.log _run-tests-after.log"
    echo "$script 80157068 _run-tests-after.log"
    echo "$script --test-summary 80157068 _run-tests-after.log"
    echo ""
    echo "Environment overrides:"
    echo "- GH_REPO: repository passed to gh (default: tomasohara/shell-scripts)"
    echo "- COMPARE_TESTS_WORKFLOW: workflow file (default: .github/workflows/github.yml)"
    echo "- COMPARE_TESTS_ARTIFACT: Linux artifact name (default: run-tests-log-ubuntu-24.04-py3.12)"
    echo ""
}

# Initialize options
show_usage=0
[ $# -eq 0 ] && show_usage=1
trace=0
verbose=0
test_summary=0
DEBUG_SCRIPT=$([ "${DEBUG_SCRIPT:-0}" -eq 1 ] && echo true || echo false)

TEMP=$(getopt -o htv --long help,trace,verbose,test-summary -n "$0" -- "$@")
status=$?
$DEBUG_SCRIPT && echo "TEMP=$TEMP \$#=$#"
if [ "$status" != 0 ]; then
    echo "Error: getopt failed (status=$status); terminating." >&2
    usage
    exit 1
fi
eval set -- "$TEMP"

while [ $# -gt 0 ]; do
    $DEBUG_SCRIPT && echo "\$1=$1"
    case "$1" in
        -h|--help)
            show_usage=1
            ;;
        -t|--trace)
            trace=1
            ;;
        -v|--verbose)
            verbose=1
            ;;
        --test-summary)
            test_summary=1
            ;;
        -|--)
            shift
            break
            ;;
        *)
            echo "Internal error: unexpected option: $1" >&2
            usage
            exit 1
            ;;
    esac
    shift
done

if [ "$trace" == "1" ]; then
    set -o xtrace
fi
if [ "$verbose" == "1" ]; then
    set -o verbose
fi

if [ "$show_usage" == "1" ]; then
    usage
    exit
fi

if [ "$#" -ne 2 ]; then
    echo "Error: exactly two snapshots are required." >&2
    usage
    exit 1
fi

repo="${GH_REPO:-tomasohara/shell-scripts}"
workflow="${COMPARE_TESTS_WORKFLOW:-.github/workflows/github.yml}"
artifact="${COMPARE_TESTS_ARTIFACT:-run-tests-log-ubuntu-24.04-py3.12}"
work_dir="${TMPDIR:-/tmp}/compare-tests-runs-$(date +%Y%m%d-%H%M%S)-$$"
mkdir "$work_dir"
tmp_dir="${TMP:-$work_dir/tmp}"
mkdir -p "$tmp_dir"
export TMP="$tmp_dir"

resolve_snapshot() {
    local snapshot="$1"
    local label="$2"
    local download_dir
    local run_id
    local log_file

    if [ -f "$snapshot" ]; then
        if [ ! -r "$snapshot" ]; then
            echo "Error: snapshot is not readable: $snapshot" >&2
            return 1
        fi
        printf '%s\n' "$snapshot"
        return
    fi

    if [[ ! "$snapshot" =~ ^[[:xdigit:]]{7,40}$ ]]; then
        echo "Error: expected a commit ID or readable log file: $snapshot" >&2
        return 1
    fi

    echo "Finding Linux test run for commit $snapshot" >&2
    run_id="$(gh run list --repo "$repo" --workflow "$workflow" --commit "$snapshot" \
        --limit 20 --json databaseId,status \
        --jq '.[] | select(.status == "completed") | .databaseId' | head -1)"
    if [ -z "$run_id" ]; then
        echo "Error: no completed $workflow run found for commit $snapshot" >&2
        return 1
    fi

    download_dir="$work_dir/download-$label"
    mkdir "$download_dir"
    echo "Downloading $artifact from run $run_id" >&2
    if ! gh run download "$run_id" --repo "$repo" --name "$artifact" --dir "$download_dir"; then
        echo "Error: unable to download Linux test artifact from run $run_id" >&2
        return 1
    fi
    log_file="$(find "$download_dir" -type f -name '_run_tests.log' -print -quit)"
    if [ -z "$log_file" ]; then
        echo "Error: downloaded artifact has no _run_tests.log: $download_dir" >&2
        return 1
    fi
    printf '%s\n' "$log_file"
}

isolate_and_sort_results() {
    local input="$1"
    local output="$2"

    COMPARE_TESTS_SUMMARY_ONLY="$test_summary" perl -ne '
        if ($ENV{COMPARE_TESTS_SUMMARY_ONLY} && /Successful Tests:/) {
            $section = "Successful Tests:";
            push @lines, $_;
            next;
        }
        if ($ENV{COMPARE_TESTS_SUMMARY_ONLY} && /Failure Tests:/) {
            $section = "";
            next;
        }
        if ($ENV{COMPARE_TESTS_SUMMARY_ONLY} && !$section) {
            next;
        }
        if (/Successful Tests:|Failure Tests:/) {
            $section = $&;
        }
        push @lines, $_;
        if ($section && /^(\S+\s+)\d+\.\s+(\S+)(\s+\(.*)$/) {
            push @{$tests{$section}}, [$#lines, lc($2), $2, $3, $1];
        }
        if ($section && /^=+$/) {
            $section = "";
        }
        END {
            for $section (keys %tests) {
                @sorted = sort {
                    $a->[1] cmp $b->[1] || $a->[2] cmp $b->[2]
                } @{$tests{$section}};
                @positions = sort { $a->[0] <=> $b->[0] } @{$tests{$section}};
                for ($i = 0; $i < @sorted; $i++) {
                    $lines[$positions[$i][0]] =
                        sprintf("%s%d. %s%s\n",
                                $sorted[$i][4], $i + 1,
                                $sorted[$i][2], $sorted[$i][3]);
                }
            }
            print @lines;
        }
    ' "$input" > "$output" || return 1
}

function extract-mean-stats {
    : "extracts micro success score from LOG"
    # example: Macro success score: 86.326% (37.120/43)
    local log="${1:-}"
    extract_matches.perl "Micro success score: (\S+% \(\d+/\d+\))" "$log"
}

log1="$(resolve_snapshot "$1" one)" || exit 1
score1="$(extract-mean-stats "$log1")"
log2="$(resolve_snapshot "$2" two)" || exit 1
score2="$(extract-mean-stats "$log2")"
isolated1="$work_dir/isolated-one.log"
isolated2="$work_dir/isolated-two.log"
isolate_and_sort_results "$log1" "$isolated1"
isolate_and_sort_results "$log2" "$isolated2"

# Show result, diff excerpt, and then invoke visual diff
echo "Comparing isolated Linux test results:" >&2
echo "1. $score1: $log1" >&2
echo "2. $score2: $log2" >&2
compare-log-output.sh --plain-diff --filter-time "$isolated1" "$isolated2" | head
compare-log-output.sh --filter-time "$isolated1" "$isolated2"
