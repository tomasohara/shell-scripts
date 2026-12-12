#! /usr/bin/env bash
#
# Wrapper aroung git-template alias and also invokes a bash shell
# note: used in script-update alias to show template in new shell for git updates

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
fi

# Enable Bash aliases, etc.
# shellcheck disable=SC1090
{
    shopt -s expand_aliases
    ##
    ## BAD:
    ## source ~/bin/tomohara-aliases.bash
    ## source ~/bin/tomohara-proper-aliases.bash
    ## source ~/bin/tomohara-settings.bash
    ## OLD:
    ## src_dir="$(dirname "${BASH_SOURCE[0]}")"
    ## bin_dir="${src_dir}/.."
    ## source "$bin_dir/tomohara-aliases.bash"
    ## source "$bin_dir/tomohara-proper-aliases.bash"
    ## source "$bin_dir/tomohara-settings.bash"
    ##
    alias_script="all-tomohara-aliases-etc.bash"
    source_dir="$(dirname "$(which "$alias_script")")"
    # filters shellcheck SC1090 [Can't follow non-constant source]
    # shellcheck disable=SC1090
    source "$source_dir/$alias_script"
}

# Show template and then start a bash session
git-template
bash -i
