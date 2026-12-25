# Docker file to support CI/CD via Github actions
#
# Usage:
# 1. Build the image:
#   $ docker build --tag name:shell-scripts-dev -f- . <Dockerfile
#   # TODO3: what the hell is -f- for (why so effing cryptic, docker)!
# 2. Run tests using the created image (n.b., uses entrypoint at end below with run_tests.bash):
#   $ docker run -it --rm --mount type=bind,source="$(pwd)",target=/home/shell-scripts shell-scripts-dev
#   NOTE: --rm removes container afterwards; -it is for --interactive with --tty
#   TODO2: --mount => --volume???
# 3. [Optional] Run a bash shell using the created image:
#   $ docker run -it --rm --entrypoint='/bin/bash' --mount type=bind,source="$(pwd)",target=/home/shell-scripts shell-scripts-dev
#   # note: might need to tag the image (maldito docker): see local-workflows.sh
# 4. Remove the image:
#   $ docker rmi shell-scripts-dev
#
# Note:
# - Environment overrides not supported during build, so arg's must be used instead. See
#       https://vsupalov.com/docker-arg-env-variable-guide/#overriding-env-values
#
# Warning:
# - *** Changes need to be synchronized in 3 places: Dockerfile, local-workflow.sh, and .github/workflows/*.yml!
# - Python scripts should be invoked with python3 due to quirk with distribution archive
#   lacking plain python executable (unlike anaconda).
#
## UPDATE 2026-11-30: Gets system packages from required-packages.txt; adds notes on reconciling with mezcla
## (facilitated by Claude Code using model Fable 5.2).
##
## TODO3: Reconcile with the Dockerfile for mezcla (https://github.com/tomasohara/mezcla), which was revised
## in Oct 2026 for Ubuntu 26.04 and Python 3.13. The main differences are as follows:
## - Base image: mezcla uses the smaller catthehacker/ubuntu:act-26.04-dev (vs. act-22.04 here).
## - Stage scope: both now repeat "ARG UBUNTU_VERSION" after FROM, so the value is visible in the python download
##   URL (fixed here 30 Nov 2026, as the build failed without it).
## - Python: mezcla uses 3.13.17 with a sha256sum check on the archive (vs. 3.11.4 unchecked here),
##   via a single RUN that removes the archive (vs. separate "TEMP" RUN steps here); it also only uses
##   get-pip.py when PYTHON_VERSION is empty (i.e., opposite condition from here).
## - System packages: mezcla hardcodes them (lsb-release, enchant-2, and rcs) rather than using its own
##   packages-required.txt (n.b., different name than required-packages.txt here); it also installs build
##   support for pip (e.g., build-essential, python3-dev and libffi-dev).
## - Environment: mezcla sets PYTHONPATH and puts WORKDIR at end of PATH (vs. before system dirs here with tests).
## - Style: mezcla uses heredocs (i.e., RUN <<END_RUN) instead of line continuations; it also shows disk usage
##   unconditionally and removes unneeded software (i.e., /opt/acttoolcache/node).
## - Only here: GIT_BRANCH override for mezcla, emacs when debugging, and apt-get autoremove cleanup.
## - Only in mezcla: NLTK data download.
#


# Use the GitHub Actions runner image with Ubuntu
# See https://github.com/catthehacker/docker_images
ARG UBUNTU_VERSION="22.04"
## OLD: FROM catthehacker/ubuntu:act-${UBUNTU_VERSION}
FROM catthehacker/ubuntu:runner-${UBUNTU_VERSION}
## NOTE: via https://github.com/catthehacker/docker_images
##     /linux/ubuntu/act - image used in github.com/nektos/act as medium size image retaining compatibility with most actions while maintaining small size
##     ...
##     /linux/ubuntu/runner - ghcr.io/catthehacker/ubuntu:act-* but with runner as user instead of root
# Make the version visible within the build stage (n.b., ARG's before FROM are otherwise out of scope)
## NOTE: Fix facilitated by Claude Code (Sonnet 5.5).
ARG UBUNTU_VERSION

# The runner image defaults to the non-root runner account; use root for image setup.
USER root

# Set default debug level (n.b., use docker build --build-arg "arg1=v1" to override)
# Also optionally set the regex of tests to run.
# Note: can be overriden via _temp-user-docker.env
ARG DEBUG_LEVEL=4
ARG TEST_REGEX=""

# [Work in progress]
# Set branch override: this is not working due to subtle problem with the tfidf package
#   ValueError: '/home/tomohara/python/tfidf' is not in the subpath of '/tmp/pip-req-build-4wdbom6g'
#   OR one path is relative and the other is absolute.
# Note: this is intended to avoid having to publish an update to PyPI.
ARG GIT_BRANCH=""
## TEST: hardcode branch to tom-dev due to stupid problems with act/docker
## DEBUG: ARG GIT_BRANCH="tom-dev"

# Trace overridable settings
RUN echo "DEBUG_LEVEL=$DEBUG_LEVEL; GIT_BRANCH=$GIT_BRANCH"

# Set the working directory
ARG WORKDIR=/home/shell-scripts
WORKDIR $WORKDIR

# Install necessary dependencies and tools
# note: The main packages come from required-packages.txt as with the workflows (see .github/workflows/github.yml).
# The ones given explicitly are just for docker support (e.g., ca-certificates for wget downloads below and
# time for timing commands); kdiff3 was dropped, because it is now optional.
# The GL libraries are needed by PyQt6 (e.g., clipboard_button.py), and were formerly pulled in via kdiff3.
ARG REQUIRED_PACKAGES=$WORKDIR/required-packages.txt
COPY required-packages.txt $REQUIRED_PACKAGES
RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates libegl1 libgl1 time && \
    apt-get install -y --no-install-recommends $(sed 's/ #.*//' $REQUIRED_PACKAGES | grep -v '^#') && \
    true
    ## TODO4: rm -rf /var/lib/apt/lists/*

# Install other stuff
# note: this is to support logging into the images for debugging issues
# TODO3: get to work
RUN if [ "$DEBUG_LEVEL" -ge 4 ]; then apt-get install --yes emacs || true; fi

# Set the Python version to install
# Note: The workflow yaml files only handle version for VM runner (e.g., via matrix support)
## TEST: ARG PYTHON_VERSION=3.8.12
ARG PYTHON_VERSION=3.11.4

# Download pre-compiled python build
# To find URL links, see https://github.com/actions/python-versions:
# ex: https://github.com/actions/python-versions/releases/tag/3.11.4-5199054971
#
# maldito https://github.com/actions uses stupid idiosyncratic tag
## TEST: ARG PYTHON_TAG="117929"
ARG PYTHON_TAG="5199054971"
#
## TODO2:
## RUN if [ "$PYTHON_VERSION" != "" ]; then                                                \
##        wget -qO /tmp/python-${PYTHON_VERSION}-linux-${UBUNTU_VERSION}-x64.tar.gz "https://github.com/actions/python-versions/releases/download/${PYTHON_VERSION}-${PYTHON_TAG}/python-${PYTHON_VERSION}-linux-${UBUNTU_VERSION}-x64.tar.gz" && \
##        mkdir -p /opt/hostedtoolcache/Python/${PYTHON_VERSION}/x64 &&                    \
##        tar -xzf /tmp/python-${PYTHON_VERSION}-linux-${UBUNTU_VERSION}-x64.tar.gz                    \
##            -C /opt/hostedtoolcache/Python/${PYTHON_VERSION}/x64 --strip-components=1 && \
##        echo TODO: rm /tmp/python-${PYTHON_VERSION}-linux-${UBUNTU_VERSION}-x64.tar.gz;              \
##     fi
##
## TEMP:
RUN wget -qO "/tmp/python-${PYTHON_VERSION}-linux-${UBUNTU_VERSION}-x64.tar.gz" "https://github.com/actions/python-versions/releases/download/${PYTHON_VERSION}-${PYTHON_TAG}/python-${PYTHON_VERSION}-linux-${UBUNTU_VERSION}-x64.tar.gz"
RUN mkdir -p "/opt/hostedtoolcache/Python/${PYTHON_VERSION}/x64"
RUN tar -xzf "/tmp/python-${PYTHON_VERSION}-linux-${UBUNTU_VERSION}-x64.tar.gz" -C "/opt/hostedtoolcache/Python/${PYTHON_VERSION}/x64" --strip-components=1
RUN echo TODO: rm "/tmp/python-${PYTHON_VERSION}-linux-${UBUNTU_VERSION}-x64.tar.gz";
# Make plain python resolve to the downloaded version (n.b., the base image's /usr/local/bin/python is the system python,
# which lacks the pip packages: e.g., tests/test_count_it.py fails with "No module named 'unidecode'").
## NOTE: Fix facilitated by Claude Code (Sonnet 5.5).
RUN ln -sf python3 "/opt/hostedtoolcache/Python/${PYTHON_VERSION}/x64/bin/python"
##
## TODO2: add variable for basenames, /opt dir, /tmp dir, etc.

# Set environment variables to use the installed Python version as the default
ENV PATH="/opt/hostedtoolcache/Python/${PYTHON_VERSION}/x64/bin:$WORKDIR:$WORKDIR/tests:${PATH}"

# Install pip for the specified Python version
RUN if [ "$PYTHON_VERSION" != "" ]; then                                                \
        wget -qO /tmp/get-pip.py "https://bootstrap.pypa.io/get-pip.py" &&              \
        python3 /tmp/get-pip.py &&                                                      \
        true || /tmp/get-pip.py;                                                        \
    fi

# Copy the project's requirements file to the container
ARG REQUIREMENTS=$WORKDIR/requirements.txt
COPY requirements.txt $REQUIREMENTS

# Install the project's dependencies
## TODO3: install wheel and other optional packages used by pip
RUN if [ "$PYTHON_VERSION" != "" ]; then                                                \
        pip3 install --verbose --no-cache-dir --requirement $REQUIREMENTS;               \
    fi

# Display environment (e.g., for tracking down stupid pip problems)
RUN printenv | sort

# Add local version of mezcla
# ex: DEBUG_LEVEL=4 GIT_BRANCH=aviyan-dev local-workflows.sh
RUN if [ "$GIT_BRANCH" != "" ]; then echo "Installing mezcla@$GIT_BRANCH"; pip3 install --verbose --no-cache-dir git+https://github.com/tomasohara/mezcla@$GIT_BRANCH; fi

# Clean up unnecessary files
RUN apt-get autoremove -y && \
    apt-get clean && \
    true
    ## TODO4: rm -rf /var/lib/apt/lists/*

# Show disk usage when debugging
RUN if [ "$DEBUG_LEVEL" -ge 5 ]; then                           \
    echo "Top directories by disk usage:";                      \
    du --block-size=1K / 2>&1 | sort -rn | head -20;         	\
fi

# Run tests as the non-root runner account.
USER runner

# Enable github access
# Note: This is not secure, but scrappycito only has access to
# to dummy repo's like https://github.com/tomasohara/git-bash-test.

# Run the test, normally pytest over ./tests/*.py and batspp over ./tests/*.ipynb
# Note: the status code (i.e., $?) determines whether docker run succeeds (e.h., OK if 0)
## OLD: ENTRYPOINT DEBUG_LEVEL=$DEBUG_LEVEL TEST_REGEX="$TEST_REGEX" './tests/run_tests.bash'
ENTRYPOINT DEBUG_LEVEL=$DEBUG_LEVEL TEST_REGEX="$TEST_REGEX" './tests/run_tests.bash' -
