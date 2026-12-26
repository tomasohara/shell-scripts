#! /usr/bin/env python
#
# Jupyter to Batspp tests module
#
# This converts Jupyter to Batspp tests
#
#-------------------------------------------------------------------------------
# Sample input:
#
#    {
#     "cells": [
#      {
#       "cell_type": "code",
#       "execution_count": 3,
#       "id": "9bddc194",
#       "metadata": {},
#       "outputs": [],
#       "source": [
#        "# Dummy test file for debugging purposes\n",
#        "# For use with BatsPP."
#       ]
#      },
#      {
#       "cell_type": "code",
#       "execution_count": 4,
#       "id": "abb31f9a",
#       "metadata": {},
#       "outputs": [
#        {
#         "name": "stdout",
#         "output_type": "stream",
#         "text": [
#          "dummy\n"
#         ]
#        }
#       ],
#       "source": [
#        "# This test will pass\n",
#        "echo dummy"
#       ]
#      },
#       ...
#     ],
#     "metadata": {
#      "kernelspec": {
#       "display_name": "Bash",
#       "language": "bash",
#       "name": "bash"
#      },
#      "language_info": {
#       "codemirror_mode": "shell",
#       "file_extension": ".sh",
#       "mimetype": "text/x-sh",
#       "name": "bash"
#      }
#     },
#     "nbformat": 4,
#     "nbformat_minor": 5
#    }
#
#--------------------------------------------------------------------------------
# Sample output:
#
#    # Dummy test file for debugging purposes
#    # For use with BatsPP.
#    
#    # This test will pass
#    $ echo dummy
#    dummy
#    
#    # This test will fail: the time will be different when tested
#    $ date
#    Wed Jun 21 06:30:51 CDT 2023
#--------------------------------------------------------------------------------
# note:
# - Used when testing aliases: see tests/batspp_report.py.
# - Keep trace level 6 or higher for non-error output.
#
## UPDATE 2026-12-25: normalizes the output
## UPDATE 2026-12-19: ensure --just-code omits cell output even when RETAIN_SETUP_OUTPUT is True (facilitated by Antigravity using Gemini 4 Hydrogen)
## UPDATE 13 Sep 26: Adds OMIT_PROMPT (for .sh output).
## Note: Multiple stdout warning facilitated by Antigravity AI Assistant using model Gemini 4 Argon (High)

"""
Jupyter to Batspp: This converts Jupyter to Batspp tests,

Usage examples:
  python3 {script} tests/hello-world.ipynb

  {script} --output test.batspp test.ipynb
"""


# Standard packages
import json
## OLD: import re


# Local packages
from mezcla import debug
from mezcla import glue_helpers as gh
from mezcla.main import Main
from mezcla.my_regex import my_re
from mezcla import system


# Command-line labels constants
JUPYTER_FILE = 'jupyter-file'
OUTPUT       = 'output'
VERBOSE      = 'verbose'
ADD_ANNOTS   = 'add-annots'
STDOUT       = 'stdout'
JUST_CODE    = 'just-code'
REGULAR_OPT  = 'regular'
AUTO_OUTPUT  = 'auto-output'

# Other constants
JUPYTER_EXTENSION = 'ipynb'
BATSPP_EXTENSION  = 'batspp'
SH_EXTENSION  = 'sh'
TL = debug.TL
OMIT_PROMPT = system.getenv_bool(
    ## TODO2: make OMIT_PROMPT default with --just-code
    "OMIT_PROMPT", False,
    desc="Omit $ prompt before commands when just outputting code (i.e., .sh)")
PRUNE_SETUP_OUTPUT = system.getenv_bool(
    "PRUNE_SETUP_OUTPUT", False,
    desc="Omit output for setup blocks (n.b., now handled via simple_batspp.py)")
RETAIN_SETUP_OUTPUT = not PRUNE_SETUP_OUTPUT

class JupyterToBatspp(Main):
    """This convert Jupyter tests into Batspp tests"""

    # Class-level member variables for arguments (avoids need for class constructor)
    jupyter_file = ''
    output       = ''
    verbose      = None
    add_annots   = None
    stdout       = None
    just_code    = None
    auto_output  = None


    def setup(self):
        """Process arguments"""

        # Check the command-line options
        # TODO2: make the defaults more intuitive (e.g., for auto_output and verbose)
        self.jupyter_file = self.get_parsed_argument(JUPYTER_FILE, self.jupyter_file)
        self.just_code    = self.get_parsed_option(JUST_CODE, self.just_code)
        regular = self.get_parsed_option(REGULAR_OPT, not self.just_code)
        debug.assertion(not (regular and self.just_code))
        self.add_annots   = self.get_parsed_option(ADD_ANNOTS, self.add_annots)
        self.auto_output  = self.get_parsed_option(AUTO_OUTPUT, False)
        if self.auto_output:
            # note: allows for affix (not just extension proper)
            extension = (SH_EXTENSION if self.just_code else BATSPP_EXTENSION)
            self.output = my_re.sub(fr'\.{JUPYTER_EXTENSION}', f'.{extension}',
                                    self.jupyter_file)
        self.output       = self.get_parsed_option(OUTPUT, self.output)
        self.stdout       = self.get_parsed_option(STDOUT, not self.output)        
        ## OLD: self.verbose      = self.get_parsed_option(VERBOSE, not self.stdout)
        self.verbose      = self.get_parsed_option(VERBOSE, self.verbose)
        ## OLD: debug.trace_object(5, self, label=f"{self.__class__.__name__} instance")
        debug.trace_object(6, self, label=f"{self.__class__.__name__} instance")


    def run_main_step(self):
        """Process main script"""

        # Get Jupyter content
        # TODO: add explicit error handling
        jupyter_content = system.read_file(self.jupyter_file)
        ## OLD: debug.trace_expr(5, jupyter_content)
        debug.trace_expr(6, jupyter_content)
        debug.assertion(jupyter_content,
                        f'Error: {self.jupyter_file!r} not found or is empty')
        is_jupyter_notebook = (self.jupyter_file.endswith(JUPYTER_EXTENSION) or
                               '"cells":' in jupyter_content)
        debug.assertion(is_jupyter_notebook,
                        f'the file {self.jupyter_file} must be an Jupyter notebook')

        # Format Jupyter string into JSON
        try:
            jupyter_json = json.loads(jupyter_content)
        except:
            system.print_exception_info("loading json")
            system.exit("Error: unable to load jupter notebook")
        debug.trace(7, f'jupyter content found: {jupyter_json!r}')

        # Process cells
        batspp_content  = ''
        # Check if code cell execution counts are non-sequential (e.g., partial re-run)
        exec_counts = [
            cell.get("execution_count") for cell in jupyter_json['cells']
            if isinstance(cell, dict)
            and (cell.get("cell_type") == "code")
            and "".join(cell.get("source", [])).strip()
        ]
        non_sequential = (
            any(count is not None for count in exec_counts)
            and (exec_counts != list(range(1, len(exec_counts) + 1)))
        )
        for c, cell in enumerate(jupyter_json['cells']):
            if self.add_annots:
                batspp_content += ensure_new_line(f"# Cell [{c + 1}]")

            # Process code cells
            if cell['cell_type'] == 'code':
                is_setup = False

                # Append source lines
                for l, line in enumerate(cell['source']):
                    line_spec = f"cell {c + 1} line {l + 1}"
                    if not line or line.isspace():
                        debug.trace(6, f"Ignoring empty line at {line_spec}")
                        continue

                    if line.lower() == '# setup\n':
                        is_setup = True
                    elif line.lower() in ['# continuation\n', '# continue\n', '# test']:
                        ## Lorenzo: Is there any use for this comments or just for setup?
                        is_setup = False

                    # Check if line is a comment or command
                    if not line.startswith('#'):
                        if self.just_code and OMIT_PROMPT:
                            debug.trace(5, f"FYI: not adding shell prompt '$' to {line_spec}")
                        else:
                            debug.trace(6, f"Adding shell prompt '$' to {line_spec}")
                            batspp_content += '$ '

                    batspp_content += ensure_new_line(line)

                # Append output lines
                try:
                    # Warn if cell contains multiple stdout stream entries from partial re-evaluation
                    ## OLD:
                    ## num_stdout = sum(
                    ##     1 for output in cell['outputs']
                    ##     if (output.get("output_type") == "stream")
                    ##     and (output.get("name") == "stdout"))
                    ## if num_stdout > 1:
                    stdout_outputs = [
                        output for output in cell['outputs']
                        if (output.get("output_type") == "stream")
                        and (output.get("name") == "stdout")
                    ]
                    num_stdout = len(stdout_outputs)
                    has_multiline_stdout = any(
                        len(output.get("text", [])) > 1 for output in stdout_outputs
                    )
                    ## OLD: if (num_stdout > 1) and (non_sequential or has_multiline_stdout):
                    ## NOTE: nbconvert produces multi-line output, so just checking partial evaluation
                    ## TODO3: add test for overlapping output
                    if (num_stdout > 1) and non_sequential:
                        cell_id = cell.get("id", f"#{c + 1}")
                        system.print_stderr(
                            ## OLD:
                            ## f"Warning: cell {c + 1} ({cell_id}) has multiple ({num_stdout}) stdout entries; "
                            ## "tip: use [Restart Kernel and Run All Cells] to avoid duplicate stream outputs")
                            f"Warning: cell {c + 1} ({cell_id}) has multiple ({num_stdout}) stdout entries " +
                            "and non-sequential order;\n" +
                            "Tip: use [Restart Kernel and Run All Cells] to avoid duplicate stream outputs; " +
                            "or use nbconvert (see README).")
                    if (num_stdout > 1) and has_multiline_stdout:
                        ## TODO3: see if this can be tightened to exclude output from nbconvert (i.e., just
                        ## whether this occurs for Jupyter-saved output for which partial evaluation possible)
                        ## BAD: missing f-string prefix (and cell_id only set for warning above)
                        ## debug.trace(6, ("FYI: cell {c + 1} ({cell_id}) has multiple ({num_stdout}) stdout entries " +
                        ##                 "with multiline output."))
                        ## NOTE: fix facilitated by Claude Code using Opus 5.5
                        debug.trace(6, (f"FYI: cell {c + 1} ({cell.get('id', f'#{c + 1}')}) has multiple " +
                                        f"({num_stdout}) stdout entries with multiline output"))
                    cell_output = [ensure_new_line(l) for output in cell['outputs']
                                   if (output["output_type"] == "stream") for l in output['text']]
                except:
                    cell_output = ""
                    system.print_exception_info(f"extraction of output for cell {c}: {cell}")
                ## OLD: if (not (is_setup or self.just_code)):
                ## NOTE: RETAIN_SETUP_OUTPUT defaults to True, so OR'ing it first made --just-code a no-op.
                ## BAD: if (RETAIN_SETUP_OUTPUT or not (is_setup or self.just_code)):
                if (not self.just_code) and (RETAIN_SETUP_OUTPUT or not is_setup):
                    batspp_content += "".join(cell_output)
                else:
                    debug.trace(4, f"Ignoring cell output  [cell {c + 1}]:\n\t{cell_output}")

            # Markdown cells are considered as comments or directives
            elif cell['cell_type'] == 'markdown':
                for line in cell['source']:
                    ## BAD: batspp_content += ensure_new_line(f'# {line} markdown')
                    batspp_content += ensure_new_line(f'# [markdown]: {line!r}')

            # Add blank line between cells
            batspp_content += '\n'

        # Normalize the content:
        # replace multiple newlines at end with single one
        batspp_content = my_re.sub(r'\n\n+$', r'\n', batspp_content)
        debug.trace(7, f'derived batspp content: {batspp_content!r}')

        # Set Batspp filename
        if ((not self.output) and (not self.stdout)):
            # note: older support with rename based on strict extensions and always using .batspp
            self.output = my_re.sub(fr'\.{JUPYTER_EXTENSION}$', f'.{BATSPP_EXTENSION}',
                                    self.jupyter_file)
        # Save Batspp file
        if self.output:
            if (self.jupyter_file != self.output):
                system.write_file(self.output, batspp_content)
            else:
                system.print_stderr_fmt("Error: input same as output:\n\t{jup}\n\t{out}",
                                        jup=self.jupyter_file, out=self.output)

        # Print output to stdout
        ## OLD: if self.verbose or self.stdout:
        if self.stdout:
            print(batspp_content)

        # Show status message
        if self.verbose or self.auto_output:
            final_stdout = f'Resulting Batspp tests saved on {self.output}'
            if self.verbose:
                system.print_stderr('=' * len(final_stdout))
            system.print_stderr(final_stdout)


def ensure_new_line(string):
    """Append new line to end if this STRING does not have it"""
    return string if string.endswith('\n') else f'{string}\n'

def main():
    """Entry point"""
    app = JupyterToBatspp(
        description          = __doc__.format(script=gh.basename(__file__)),
        positional_arguments = [(JUPYTER_FILE, 'Test file path')],
        text_options         = [(OUTPUT,      f'Target output .{BATSPP_EXTENSION} file path')],
        boolean_options      = [(VERBOSE,      'Show verbose debug'),
                                (ADD_ANNOTS,   'Add annotations about current cells, etc.'),
                                (JUST_CODE,    'Omit output cells'),
                                (REGULAR_OPT,  'Regular mode--code and output)'),
                                (AUTO_OUTPUT, f'Automatically save with .{BATSPP_EXTENSION}'),
                                (STDOUT,      f'Print to standard output (default unless --{OUTPUT})')],
        manual_input         = True)
    app.run()

#-------------------------------------------------------------------------------

if __name__ == '__main__':
    debug.trace_current_context(level=TL.QUITE_VERBOSE)
    main()
