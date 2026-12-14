#! /usr/bin/env python3
## Alternative template for testing mezcla scripts based on external examples.
## This version gets mirrored in shell-scripts, reflecting external nature.
## (TODO: delete this comment during customization)
##..............................................................................
# TODO: # -*- coding: utf-8 -*-
#
# Tests for rename-with-file-date and copy-with-file-date in ../../tomohara-aliases.bash
#
# Notes:
# - Fill out TODO's below. Use numbered tests to order (e.g., test_1_usage).
# - * See test_python_ast.py for simple example of customization.
# - TODO: If any of the setup/cleanup methods defined, make sure to invoke base
#   (see examples below for setUp and tearDown).
# - For debugging the tested script, the ALLOW_SUBCOMMAND_TRACING environment
#   option shows tracing output normally suppressed by unittest_wrapper.py.
# - This can be run as follows (e.g., from root of repo):
#   $ pytest tests/work-in-progress/test_rename_with_file_date.py
#
# Warning:
# - The use of run_script as in test_01_data_file is an older style of testing.
#   It is better to directly invoke a helper class in the script that is independent
#   of the Script class based on Main. (See an example of this, see python_ast.py
#   and tests/tests_python_ast.py.)
# - Moreover, debugging tests with run_script is complicated because a separate
#   process is involved (e.g., with separate environment variables.)
# - See discussion of SUB_DEBUG_LEVEL in unittest_wrapper.py for more info.
# - TODO: Feel free to delete this warning as well as the related one below.
#
# Tip:
# - Make sure the tests differ from any EX-based comments in the source file:
#   they tend to be simple for sake of illustration. Moreover, they get tested
#   via evaluate_example_tests.py, leading to redundancy.
#
# Change facilitated by Antigravity (Gemini 4 Hydrogen).
#

## UPDATE:06/19/26: reconciled with ../template
## TODO1: [Warning] Make sure this template adhered to as much as possible. For,
## example, only delete todo comments not regular code, unless suggested in tip.
## In particular, it is critical that script_module gets initialized properly.

"""Tests for rename-with-file-date handling of special characters in filenames"""

# Standard modules
import os
from pathlib import Path
import subprocess
## TODO: from typing import Optional

# Installed modules
import pytest

# Local modules
from mezcla import debug
## TODO: from mezcla import glue_helpers as gh
from mezcla.my_regex import my_re
from mezcla import system
from mezcla.unittest_wrapper import TestWrapper, invoke_tests
## TODO: import mezcla.tests.common_module as cm ... @skipif(cm.SKIP_SLOW_TESTS, cm.SKIP_SLOW_REASON)

# Note: Two references are used for the module to be tested:
#    THE_MODULE:               module object (e.g., <module 'mezcla.main' ...>)
#    TestIt.script_module:     dotted module path (e.g., "mezcla.main")
THE_MODULE = None
try:
    ## TODO: import mezcla.<module> as THE_MODULE
    ## -or-: import <module> as THE_MODULE
    pass                                ## TODO: delete
except Exception:  # pylint: disable=broad-except
    system.print_exception_info("tomohara-aliases.bash import")

# Note: sanity test for customization (TODO: remove if desired)
if not my_re.search(r"\btemplate.py$", __file__):
    debug.assertion("mezcla.*template" not in str(THE_MODULE))

## TODO:
## # Environment options
## # Note: These are just intended for internal options, not for end users.
## # It also allows for enabling options in one place.
## #
## FUBAR = system.getenv_bool(
##     "FUBAR", False,
##     description="Fouled Up Beyond All Recognition processing")

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
ALIASES_SCRIPT = REPO_ROOT / "tomohara-aliases.bash"

def _run_alias_func(work_dir: Path, snippet: str, args: list[str],
                    expand_aliases: bool = True,
                    env_overrides: dict[str, str] | None = None) -> subprocess.CompletedProcess:
    """Run a bash snippet after sourcing tomohara-aliases.bash with positional args."""
    shopt_line = "shopt -s expand_aliases\n" if expand_aliases else ""
    script = (
        f"{shopt_line}"
        f"source {str(ALIASES_SCRIPT)!r} > /dev/null 2>&1 || true\n"
        f"{snippet}\n"
    )
    env = os.environ.copy()
    if env_overrides:
        env.update(env_overrides)
    return subprocess.run(
        ["bash", "-c", script, "bash_test", *args],
        cwd=work_dir,
        env=env,
        text=True,
        capture_output=True,
        check=False,
    )

#------------------------------------------------------------------------

class TestIt(TestWrapper):
    """Class for testcase definition"""
    ## OLD: """Class for command-line based testcase definition"""
    # note: script_module is None because tomohara-aliases.bash is a Bash file, not a Python module
    ## OLD: script_module = TestWrapper.get_testing_module_name(__file__, THE_MODULE)
    script_module = None
    #
    # TODO: use_temp_base_dir = True    # treat TEMP_BASE as dir (e.g., for simpler organization with many tests)
    # note: temp_file defined by parent (along with script_module, temp_base, and test_num)

    ## TODO: optional setup methods
    ##
    ## @classmethod
    ## def setUpClass(cls, filename=None, module=None):
    ##     """One-time initialization (i.e., for entire class)"""
    ##     debug.trace(6, f"TestIt.setUpClass(); cls={cls}")
    ##     # note: should do parent processing first
    ##     super().setUpClass(filename, module)
    ##     ...
    ##     debug.trace_object(5, cls, label=f"{cls.__class__.__name__} instance")
    ##     return
    ##
    ## def setUp(self):
    ##     """Per-test setup"""
    ##     #
    ##     # Warning: *** to minimize capsys contamination due to pre-test tracing,
    ##     # use the following context (TODO: feel free to delete warning):
    ##     #    with self.capsys.disabled():
    ##     #       debug.trace(...)
    ##     #       ...
    ##     # See https://docs.pytest.org/en/7.1.x/how-to/capture-stdout-stderr.html
    ##     #
    ##     debug.trace(6, f"TestIt.setUp(); self={self}")
    ##     # note: must do parent processing first (e.g., for temp file support)
    ##     super().setUp()
    ##     ...
    ##     # TODO: debug.trace_current_context(level=debug.QUITE_DETAILED)
    ##     return

    def test_01_special_characters(self):
        """Tests rename-with-file-date on files with spaces and shell metacharacters"""
        debug.trace(4, f"TestIt.test_01_special_characters(); self={self}")
        special_names = [
            "Scrappy Web Search.html",
            "foo (1).txt",
            "bar [2].txt",
            "baz's file.txt",
            'qux "quote".txt',
            "dollar$var.txt",
            "semi;colon.txt",
            "-dash (1).txt",
        ]
        work_dir = Path(self.get_temp_dir())
        for filename in special_names:
            target = work_dir / filename
            target.write_text("content\n", encoding="utf-8")
            result = _run_alias_func(work_dir, 'rename-with-file-date "$1"', [filename])
            self.do_assert(result.returncode == 0, f"failed on {filename!r}: {result.stderr}")
            self.do_assert(not target.exists(), f"original still exists: {filename!r}")
            matches = [p.name for p in work_dir.iterdir() if p.name.startswith(f"{filename}.")]
            self.do_assert(len(matches) == 1,
                           f"expected 1 renamed file for {filename!r}, got {matches}")
        return

    @pytest.mark.xfail                   # TODO: remove xfail
    def test_02_copy_and_collision(self):
        """Tests copy-with-file-date and collision suffixing with special characters"""
        debug.trace(4, f"TestIt.test_02_copy_and_collision(); self={self}")
        work_dir = Path(self.get_temp_dir())
        filename = "report (final) [v1].txt"
        target = work_dir / filename
        target.write_text("data\n", encoding="utf-8")

        copy_result = _run_alias_func(work_dir, 'copy-with-file-date "$1"', [filename])
        self.do_assert(copy_result.returncode == 0, copy_result.stderr)
        self.do_assert(target.exists(), "source file should remain after copy-with-file-date")

        rename_result = _run_alias_func(work_dir, 'rename-with-file-date "$1"', [filename])
        self.do_assert(rename_result.returncode == 0, rename_result.stderr)
        self.do_assert(not target.exists(),
                       "source file should be moved after rename-with-file-date")

        matches = sorted(p.name for p in work_dir.iterdir() if p.name.startswith(f"{filename}."))
        self.do_assert(len(matches) == 2 and matches[1].endswith(".1"),
                       f"expected collision suffix .1, got {matches}")
        return

    @pytest.mark.xfail                   # TODO: remove xfail
    def test_03_symlinks_and_directories(self):
        """Tests valid symlinks, broken symlinks, and directories with special characters"""
        debug.trace(4, f"TestIt.test_03_symlinks_and_directories(); self={self}")
        work_dir = Path(self.get_temp_dir())
        real_target = work_dir / "real target (1).txt"
        real_target.write_text("ok\n", encoding="utf-8")
        valid_link = work_dir / "valid (link).txt"
        valid_link.symlink_to(real_target.name)

        broken_link = work_dir / "-broken (link).txt"
        broken_link.symlink_to("/nonexistent/missing (target).txt")

        subdir = work_dir / "my dir (1)"
        subdir.mkdir()
        (subdir / "inner file (2).txt").write_text("nested\n", encoding="utf-8")

        result = _run_alias_func(
            work_dir,
            'rename-with-file-date "$1" "$2" "$3"',
            [valid_link.name, broken_link.name, subdir.name],
        )
        self.do_assert(result.returncode == 0, result.stderr)
        self.do_assert(not valid_link.exists() and not valid_link.is_symlink(),
                       "valid symlink not renamed")
        self.do_assert(not broken_link.is_symlink(), "broken symlink not renamed")
        self.do_assert(not subdir.exists(), "directory not renamed")
        self.do_assert(
            any(p.name.startswith(f"{valid_link.name}.") and p.is_symlink()
                for p in work_dir.iterdir()),
            "renamed valid symlink missing",
        )
        self.do_assert(
            any(p.name.startswith(f"{broken_link.name}.") and p.is_symlink()
                for p in work_dir.iterdir()),
            "renamed broken symlink missing",
        )
        renamed_dirs = [p for p in work_dir.iterdir()
                        if p.name.startswith(f"{subdir.name}.") and p.is_dir()]
        self.do_assert(len(renamed_dirs) == 1
                       and (renamed_dirs[0] / "inner file (2).txt").exists(),
                       "renamed directory or inner file missing")
        return

    @pytest.mark.xfail                   # TODO: remove xfail
    def test_04_dry_run_and_no_expand_aliases(self):
        """Tests DRY_RUN=1 and invocation without shopt -s expand_aliases"""
        debug.trace(4, f"TestIt.test_04_dry_run_and_no_expand_aliases(); self={self}")
        work_dir = Path(self.get_temp_dir())
        filename = "notes (draft) $1.txt"
        target = work_dir / filename
        target.write_text("draft\n", encoding="utf-8")

        dry_result = _run_alias_func(
            work_dir,
            'rename-with-file-date "$1"',
            [filename],
            expand_aliases=False,
            env_overrides={"DRY_RUN": "1"},
        )
        self.do_assert(dry_result.returncode == 0, dry_result.stderr)
        self.do_assert(f"todo: move {filename} {filename}." in dry_result.stdout,
                       f"unexpected dry-run output: {dry_result.stdout!r}")
        self.do_assert(target.exists(), "dry run should not rename file")

        run_result = _run_alias_func(
            work_dir,
            'rename-with-file-date "$1"',
            [filename],
            expand_aliases=False,
        )
        self.do_assert(run_result.returncode == 0, run_result.stderr)
        self.do_assert(not target.exists(), "file should be renamed without expand_aliases")
        self.do_assert(any(p.name.startswith(f"{filename}.") for p in work_dir.iterdir()),
                       "dated file missing after rename")
        return

    @pytest.mark.xfail                   # TODO: implement support for --verbose --copy order
    def test_05_todo_verbose_before_copy(self):
        """TODO: flesh out test for flag ordering and broken symlinks containing -h"""
        debug.trace(4, f"TestIt.test_05_todo_verbose_before_copy(); self={self}")
        work_dir = Path(self.get_temp_dir())
        filename = "draft (v1).txt"
        (work_dir / filename).write_text("todo\n", encoding="utf-8")
        result = _run_alias_func(
            work_dir,
            'rename-with-file-date --verbose --copy "$1"',
            [filename],
        )
        self.do_assert(result.returncode == 0 and (work_dir / filename).exists(),
                       "TODO: support --verbose before --copy")
        dated = [p for p in work_dir.iterdir() if p.name.startswith(f"{filename}.")]
        self.do_assert(len(dated) == 1,
                       "TODO: copy-with-file-date when --verbose precedes --copy")
        return

    ## TODO: get pytest.mark.parametrize inside of class
    ## NOTE: See workaround with test_global_01_table below
    ## @pytest.mark.parametrize(
    ##     "TODO_arg1, TODO_arg2",
    ##     [ (2, 1),
    ##       (1, 2) ]
    ##     )
    ## @staticmethod
    ## def test_04_table(TODO_arg1, TODO_arg2):
    ##     """TODO_Tabular test"""
    ##     debug.trace(4, f"TestIt.test_04_table({arg1}, {arg2})")
    ##     assert arg1 < arg2
    ##
    ## TODO2: -or- define helper with use with global (see below)
    ## def check_table_args(TODO_arg1, TODO_arg2):
    ##     """TODO_Tabular test"""
    ##     debug.trace(4, f"TestIt.test_04_table({arg1}, {arg2})")
    ##     assert arg1 < arg2

    ## TODO: optional cleanup methods
    ##
    ## def tearDown(self):
    ##     debug.trace(6, f"TestIt.tearDown(); self={self}")
    ##     super().tearDown()
    ##     ...
    ##     return
    ##
    ## @classmethod
    ## def tearDownClass(cls):
    ##     debug.trace(6, f"TestIt.tearDownClass(); cls={cls}")
    ##     super().tearDownClass()
    ##     ...
    ##     return


## TODO: define optional tests with tabular input
## #................................................................................
## # Global tests
## #
## # Note: @pytest.mark.parametrize doesn't seem to be compatible with classes
## # based on TestWrapper (or classes in general).
## # See https://stackoverflow.com/questions/38729007/parametrize-class-tests-with-pytest
##
## @pytest.mark.parametrize(
##     "TODO_arg1, TODO_arg2",
##     [ (2, 1),
##       (1, 2) ]
## )
## def test_global_01_table(TODO_arg1, TODO_arg2):
##     """TODO_Tabular test"""
##     debug.trace(4, f"TestIt.test_global_01_table({arg1}, {arg2})")
##     assert arg1 < arg2
## TODO2: -or- use helper in test class (see above)
## def test_global_01_table(TODO_arg1, TODO_arg2):
##     """TODO_Tabular test"""
##     debug.trace(4, f"TestIt.test_global_01_table({arg1}, {arg2})")
##     TestIt().check_table_args(TODO_arg1, TODO_arg2))
##

#------------------------------------------------------------------------

if __name__ == '__main__':
    debug.trace_current_context()
    invoke_tests(__file__)
