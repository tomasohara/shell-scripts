#! /usr/bin/env bash
# Anaconda support based on conda installation
#
# usage example:
#    source ~/bin/tomohara-aliases.bash
#    source ~/bin/anaconda-aliases.bash
#
# Warning:
# - Anaconda support is being phased out due to too many problems related to library conflicts (e.g., during C++ builds for GNU utilities).
#
# Note:
# - This depends on Tom's usual aliases (see all-tomohara-aliases-etc.bash).
# - Disables shellcheck nitpicking:
#   [SC1090]: Can't follow non-constant source. Use a directive to specify location.
#   [SC2010]: Don't use ls | grep. Use a glob or a for loop ...
# shellcheck disable=SC1090,SC2010
#
# TODO: reproduce alias definitions from tomohara-aliases.bash here so independent
# TODO3: document environment variables: CONDA_PROMPT_MODIFIER, XTERM_TITLE_SUFFIX, etc.
# TODO4: fix issues under docs/claude-anaconda-aliases-quirks-nov2026.txt.
#
#------------------------------------------------------------------------
# Copyright (c) 2020-2025 ScrappyCito, LLC
#
# This software is Open Source, licensed under the GNU Lesser General Public Version 3 (LGPLv3). See LICENSE.txt in directory (or repository).
#

# Uncomment the following line(s) for tracing:
## set -o xtrace
startup-trace "in anaconda-aliases.bash"

# Globals
python="python3"
perl="perl -Ssw"
anaconda3_dir="$HOME/anaconda3"
anaconda2_dir="$HOME/anaconda2"

# Find directory for conda
# TODO: Use a more standard fallback location
if [ "$ANACONDA_HOME" == "" ]; then
    export ANACONDA_HOME
    ## TODO3: rework to check for missing conda prior to path derivation
    ## BAD: ANACONDA_HOME=$(realpath "$(dirname "$(which conda)" 2> /dev/null )"/../)
    conda_path="$(which conda)"
    if [ -n "$conda_path" ]; then
        ANACONDA_HOME="$(realpath "$(dirname "$conda_path")"/../)"
    fi
    if [[ ("$ANACONDA_HOME" = "") || ("$ANACONDA_HOME" = "/home") ]]; then
        export ANACONDA_HOME=/usr/local/misc/programs/anaconda3
    fi
fi

# add-conda-env-to-xterm-title(): puts conda prompt modifier in xterm title
# along with python version (e.g., "...; Py3.6:(old_tensorflow)")
# note: also resets prompt to '$ ' (following change by conda scripts)
# See set_xterm_title.bash for underyling support (e.g., XTERM_TITLE_SUFFIX).
function add-conda-env-to-xterm-title {
    startup-trace "in add-conda-env-to-xterm-title"
    export XTERM_TITLE_SUFFIX
    ## OLD: XTERM_TITLE_SUFFIX="Py$($python --version 2>&1 | $perl extract_matches.perl -i 'python (\d+.\d+)')"
    XTERM_TITLE_SUFFIX="Py$($python --version 2>&1 | $perl -pe 's/^.*Python (\d+.\d+).*/$1/i;')"
    declare CONDA_PROMPT_MODIFIER
    # note: removes extraneous trailing spaces
    if [[ $CONDA_PROMPT_MODIFIER =~ \ *$ ]]; then
        CONDA_PROMPT_MODIFIER="$(echo "$CONDA_PROMPT_MODIFIER" | perl -pe 's/ *$//;')"
    fi
    if [ "$CONDA_PROMPT_MODIFIER" != "" ]; then
        XTERM_TITLE_SUFFIX="$XTERM_TITLE_SUFFIX:$CONDA_PROMPT_MODIFIER"
    fi
    ## Note: temp check for odd repeated version spec (e.g., "Py3.10; Py3.10")
    if [[ $XTERM_TITLE_SUFFIX =~ Py[0-9]\.[0-9].*Py[0-9]\.[0-9] ]]; then
        echo "Warning: unexpected python spec in w/ xterm title suffix ($XTERM_TITLE_SUFFIX)"
    fi

    reset-prompt
    set-title-to-current-dir
}

## OLD:
## anaconda3_dir="$HOME/anaconda3"
## anaconda2_dir="$HOME/anaconda2"

# init-condaN([- | dir]): initialize anaconda using specified dir (or ~/anaconda3)
function init-condaN {
    local anaconda_dir="$1"
    startup-trace "in init-condaN $1*"
    if [ "$anaconda_dir" = "" ]; then echo "Usage: init-condaN anaconda-dir"; return; fi
    if [ "$anaconda_dir" = "-" ]; then anaconda_dir="$anaconda3_dir"; fi
    # start: >>> conda initialize >>>
    #        !! Contents within this block are managed by 'conda init' !!
    # Note: assignment separated so that $? preserved:
    #     local x; x="$(...)"; if [ $? -eq 0 ]; ...
    # See https://unix.stackexchange.com/questions/506352/bash-what-does-masking-return-values-mean
    local conda_setup
    conda_setup="$("$anaconda_dir"'/bin/conda' 'shell.bash' 'hook' 2> /dev/null)"
    local status=$?
    if [ $status -eq 0 ]; then
        eval "$conda_setup"
    else
        local conda_script="$anaconda_dir/etc/profile.d/conda.sh"
        startup-trace "FYI: Return code $status from default conda setup so trying $conda_script"
        if [ -f  "$conda_script" ]; then
            . "$conda_script"
        fi
        prepend-path "$anaconda_dir/bin"
    fi
    # end:   <<< conda initialize <<<

    # Restore Bash prompt and put conda environment in xterm title instead
    add-conda-env-to-xterm-title

    # HACK: make sure cls aliased to default Unix version of clear (anaconda3 quirk) and also that it doesn't clear the terminal buffer [n.b., maldito stupid feature introduction in long-stading utility!]
    alias cls='/usr/bin/clear -x'

    startup-trace "out: init-condaN()"
}
alias init-conda3='init-condaN "$anaconda3_dir"'
alias init-conda2='init-condaN "$anaconda2_dir"'
# note: version that makes dir arg optional
alias init-conda3-new='init-condaN'
## TODO:
reference-variable "$anaconda2_dir"
## OLD: echo "$anaconda2_dir" > /dev/null

# show-python-path(): display current path for python binary to stderr
function trace-python-path {
    local python_path=""
    python_path=$(command which $python 2> /dev/null)
    ## OLD:
    ## trace-vars python_path
    ## reference-variable "$python_path"
    echo "python_path: $python_path" 1>&2
}

# Work around for intermittent problems w/ 'conda activate' requiring 'source activate' instead.
# activation-helper is to handle deactivate as well
function activation-helper {
    startup-trace "in activation-helper($@)"
    local command="$1"
    local env="$2"
    local conda_command="conda"
    local alt_conda_command=""
    ## DEBUG: trace-vars conda_command alt_conda_command
    # Note: need to use conda's alias not the script returned by which
    local conda_path=""
    conda_path=$(/usr/bin/which conda 2> /dev/null)
    if [ "$conda_path" = "" ]; then
        startup-trace "Switching conda command"
        conda_command="source"
        alt_conda_command="conda"
    else
        ## TODO:
        ## conda_command=""
        ## alt_conda_command="conda"
        true
    fi
    ## DEBUG: trace-vars conda_command alt_conda_command
    ## DEBUG:
    echo "Issuing: $conda_command" "$command" "$env"
    echo "Alt: $alt_conda_command" "$command" "$env"
    $conda_command "$command" "$env"
    local status=$?
    if [ $status -ne 0 ]; then
        echo "Warning: status $status from invocation"
    fi
    ## DEBUG: trace-python-path
    startup-trace "out activation-helper($@)"
}
alias conda-activate='activation-helper activate'
alias conda-deactivate='activation-helper deactivate'
#
alias add-tensorfow='conda-activate env_tensorflow_gpu'
alias all-conda-to-pythonpath='export PYTHONPATH=$anaconda3_dir/envs/env_tensorflow_gpu/lib/python3.7/site-packages:$anaconda3_dir/lib/python3.7:$PYTHONPATH'
# note: various conda-xyz aliases for sake of tab completion
# conda-list-env: show environent names
alias conda-list-env='conda list env'
#
# conda-list-env-hack(): show environent names from typical directories
function conda-list-env-hack-aux { ls ~/.conda/envs "${ANACONDA_HOME}"/envs 2> /dev/null | grep -v ':$' | sort; }
function conda-list-env-hack { conda-list-env-hack-aux | echoize; }
#
alias conda-env-list='conda env list'
alias conda-env-name='conda env list | $perl extract_matches.perl "^(\S+ )  " | echoize'

# conda-activate-env(name, [use_hack=0]): Activate NAME or show list of environment if empty or "-"
# Note: 'conda env list' is slow, so USE_HACK resorts to 'ls ~/.conda/envs'
function conda-activate-env {
    startup-trace "in conda-activate-env $*"
    local env="$1"
    local use_hack="${2:-0}"
    if [[ ("$env" = "") || ("$env" = "-") ]]; then
        echo "Usage: conda-activate-env env [use_hack=0]"
        echo ""
        echo "Note: available environments:"
        ## TODO: use columns
        ## BAD:
        if [ "$use_hack" != "0" ]; then
            conda-list-env-hack | perl -pe 's/ /  /;'
        else
            conda-env-name
        fi
        echo ""
    fi
    conda-activate "$env"
    add-conda-env-to-xterm-title;
}
# conda-activate-env-hack(name): invokes conda-activate-env with hack enabled
function conda-activate-env-hack { conda-activate-env "$1" "1"; }
#
# conda-activate-env-like(env): switch from current anaconda environment to ENV
# note: this currently just modifies the path and is only intended for quick switching
# ex: /home/tomohara/anaconda3/envs/nlp-py-3-10 => /home/tomohara/anaconda3/envs/test-nlp-py-3-10
function conda-activate-env-like {
    local env_name="$1"
    ## OLD:
    ## # note: regex groups                        1 222       3333333333  
    ## #                                            /.../_ENV_/bin/python
    local bin_dir="$ANACONDA_HOME/envs/$env_name/bin"
    if [ ! -e "$bin_dir" ]; then
        bin_dir="$ANACONDA_HOME/$env_name/bin"
        startup-trace "FYI: alt bin_dir=$bin_dir"
    fi
    if [ ! -e "$bin_dir" ]; then
        ## OLD: bin_dir=$(which $python | perl -pe "s@^((.*)/[^/]+/bin/$python$)@\2/$env_name/bin@;")
        local python_path="$(which $python)"
        if [ -z "$python_path" ]; then
            echo "Error: neither ANACONDA_HOME set nor python in path"
        else
            startup-trace "FYI: inferring ANACONDA_HOME from python path ($python_path)"
            # note: regex groups                    1    22222
            #                                       /.../_ENV_/bin/python
            bin_dir=$(which $python | perl -pe "s@^((.*)/[^/]+/bin/$python$)@\2/$env_name/bin@;")
        fi
    fi
    #
    if [ ! -e "$bin_dir" ]; then
        echo "Error: unable to resolve anaconda bin dir"
    else
        startup-trace "FYI: only prepending PATH w/ $bin_dir (e.g., no CONDA_ env updates)"
        export PATH="$bin_dir:$PATH";
    fi
    add-conda-env-to-xterm-title
    ## DEBUG: trace-python-path
}
#
function conda-deactivate-env {
    conda-deactivate
    add-conda-env-to-xterm-title
}

# older Miniconda3-based initializaion
#   # >>> conda initialize >>>
#   # !! Contents within this block are managed by 'conda init' !!
function old-init-conda {
    local base="$ANACONDA_HOME"
    local conda_setup
    conda_setup="$("$base/bin/conda" 'shell.bash' 'hook' 2> /dev/null)"
    local status=$?
    if [ $status -eq 0 ]; then
        eval "$conda_setup"
    else
        local conda_script="$base/etc/profile.d/conda.sh"
        startup-trace "FYI: Return code $status from default conda setup so trying $conda_script"
        if [ -f "$conda_script" ]; then
            . "$conda_script"
        fi
        prepend-path "$base/bin"
    fi

    # Restore Bash prompt and put conda environment in xterm title instead
    add-conda-env-to-xterm-title
}
#   # <<< conda initialize <<<

# conda-create-env(name, [python_version=3.NN]): create Python3 environment for Python 3.12+ by default
# TODO: determine the version, make sure ipython gets installed
function conda-create-env {
    local default_version="3.12"
    local latest_version="3.14"
    if [ "$1" = "" ]; then
        local env_label="py-${latest_version/./-}"
        echo "usage: conda-create-env name [python_version=$default_version]"
        echo "ex: conda-create-env $env_label $latest_version"
        return
    fi
    local name="$1"
    local python_version="$2"
    if [ "$python_version" = "" ]; then
        sleep-for 5 "Warning: using default version $default_version"
        python_version="$default_version";
    fi
    ensure-conda-loaded
    echo "issuing: conda create --yes --name '$name' python='$python_version'"
    conda create --yes --name "$name" python="$python_version"
}

# ensure-conda-loaded(): Make sure conda environment loaded (e.g., via old-init-conda)
#
function ensure-conda-loaded {
    if [ "$CONDA_PYTHON_EXE" = "" ]; then
        echo "Warning: Conda not initialized so using old-init-conda"
        old-init-conda;
    fi
}

# conda-init-env(name): make sure conda environment NAME is active, as well
# as ensuring conda itself is active.
#
function conda-init-env {
    local env_name="$1"
    ensure-conda-loaded
    conda-activate "$env_name"
    add-conda-env-to-xterm-title
}

# disable-conda(): remove anaconda components from path.
# note: via Gemini-3.
function disable-conda {
    export PATH=$(perl -e '
        %seen=();
        @p = grep { $_ ne "" && !/conda|anaconda/i && !$seen{$_}++ }
             split(/:/, $ENV{PATH});
        print join(":", @p);
      ')
}
alias conda-disable=disable-conda

# Misc. aliases
alias conda-info-env='conda info --envs'

# Uncomment the following line for tracing:
startup-trace "out anaconda-aliases.bash"

## OLD:
## ## TODO: delete
## ## dummy change for git
