#! /usr/bin/env bash
#
# domainname.sh: wrapper around domainname
#
# note:
# - Uses "unknown" for "(none)" for use in file extensions (e.g., bashrc files).
# - This originally was added for cygwin.
#
## UPDATE 2026-12-14: clarifies output normalization
## UPDATE: uses file-extension compatible token (n/a to unknown)

# Uncomment the following line to trace the script
## set -o xtrace

# Parse command-line arguments

# Uncomment (or comment) the following for enabling (or disabling) tracing
set echo=1

# Initialize
name=""

# If under CygWin extract domain name from ipconfig output
#
# TODO: use better detection method for CygWin
## if [[ ((("$OSTYPE" = "cygwin") || ("$TERM" = "cygwin")) && ("$OSTYPE" != "linux"))  ]]; then
#
if [ "$OSTYPE" = "cygwin" ]; then
    name=`command ipconfig | perl -ne 'print "$1\n" if /DNS Suffix.*:\s*(\S+)/;'`
else
    ## OLD: name=`domainname`
    name=$(domainname 2> /dev/null)
fi

## OLD: if [ "$name" = "" ]; then name="n/a"; fi
## NOTE: uses file-extension compatible token
## OLD: if [ "$name" = "" ]; then name="unknown"; fi
if [[ ("$name" == "") || ("$name" == "(none)") ]]; then name="unknown"; fi
echo $name
