#! /usr/bin/env bash
#
# Bash file for making temporary settings for the tests. This is intended
# for adhoc debugging and avoids having to specify settings seperately
# for Docker images vs. Github VM runners. This get sourced via run_tests.bash.
#
# Warning:
# - *** It is ok to check-in change in temporary changes for testing Github
#   actions on your branch. However, make sure no temporary changes are pushed
#   to main or development (e.g., SCP_OUTPUT=1 or any use of TEST_REGEX).
# - Make sure environment variable references use "${env:-default}" to support
#   strict mode evaluation (e.g., `set -euo pipefail` in run_tests.bash).
#
# Example settings:
#    export DEBUG_LEVEL=5               # run with verbose tracing
#
#    export TEST_REGEX="tips|README"    # run tests with tips or README in file
#
## UPDATE 2026-12-11: script cleanup

# Regular settings
#
# Note: Archiving output will only be done if running under docker;
# also, scp will be skipped. It is used for debugging Github Actions
#
## Template:
## export ARCHIVE_OUTPUT=1    # create output archive in repo root under docker
## export SCP_OUTPUT=0        # don't copy results to server via scp
## export USE_SSH_AUTH=0      # don't use ssh w/ _TODO-project.pem for git updates

# Override settings if under testing VM
# Note: 1. Most settings off so user can override when running locally,
# but, it is awkward to do so for docker or Github runner jobs.
# See https://docs.github.com/en/actions/reference/workflows-and-actions/variables.
## OLD:
## # 2. For other Github Actions env. vars, see https://www.theserverside.com/blog/Coffee-Talk-Java-News-Stories-and-Opinions/environment-variables-full-list-github-actions
## OLD: if [ "$DEPLOYMENT_BASEPATH" == "/opt/runner" ]; then
## OLD: if [ "${DEPLOYMENT_BASEPATH:-}" == "/opt/runner" ]; then
if [ "${GITHUB_ACTIONS:-}" == "true" ]; then
    echo "FYI: Enabling settings for Github Runner: USE_SSH_AUTH, etc."
    export ARCHIVE_OUTPUT=1  # create tar archive under docker
    export USE_SSH_AUTH=1    # use ssh for git
    ## OLD: export DEBUG_LEVEL=5     # set verbose debug tracing
    # ensure verbose debug tracing
    (( DEBUG_LEVEL < 5 )) && echo export DEBUG_LEVEL=5
    # note: sanity check with alias for GITHUB_ACTIONS
    [ "${CI:-}" == "" ] && echo "Warning: CI not set"
fi

# Temporary settings
#
# Note: set regex for debugging specific tests. You can check it in to
# test Github actions, but again *** don't merge into main or development ***.
#
## export TEST_REGEX="git|tips|entropy|testing-support-script-tests|eval-condition|sanity"
## export REMAP_TMP=1               # all /tmp files => $BATSPP_TEMP (see summary_stats.bash)
## export SHOW_FAILURE_CONTEXT=0    # hide redundant error report (see batspp_report.py)
## export DEBUG_LEVEL=6                # run with "quite detailed" tracing
#
## OLD: if [ "$OS" == "Windows_NT" ]; then
if [ "${OS:-}" == "Windows_NT" ]; then
    ## TODO:
    ## export TEST_REGEX="README|dummy|pattern-matching|tips"    # run testing-tip related tests
    ## echo "Warning: running reduced tests under Windows ($TEST_REGEX)"
    true
fi
