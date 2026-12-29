#! /usr/bin/env python3
#
# Test(s) for ./weekly_dashboard.py
#
# Notes:
# - This can be run as follows (e.g., from root of repo):
#   $ PYTHONPATH="$PWD:$PWD/tests:$PYTHONPATH" pytest tests/test_weekly_dashboard.py
# - The tests work over synthetic result files (i.e., not actual workflow output).
#
## NOTE: Initial version facilitated by Claude Code using model Fable 5.2 (based on tests/template.py).
## TODO2: add tests for the result parsing proper (e.g., parse_python_log and parse_alias_reports)
#
## TODO1: merge with alternative under tests/tests

"""Tests for weekly_dashboard module"""

# Standard modules
from pathlib import Path

# Installed modules
import pytest

# Local modules
from mezcla import debug
from mezcla import system
from mezcla.unittest_wrapper import TestWrapper, invoke_tests

# Note: Two references are used for the module to be tested:
#    THE_MODULE:               module object (e.g., <module 'mezcla.main' ...>)
#    TestIt.script_module:     dotted module path (e.g., "mezcla.main")
THE_MODULE = None
try:
    import weekly_dashboard as THE_MODULE
except:
    system.print_exception_info("weekly_dashboard import")

## TODO:
## # Environment options
## # Note: These are just intended for internal options, not for end users.
## # It also allows for enabling options in one place.
## #
## FUBAR = system.getenv_bool(
##     "FUBAR", False,
##     description="Fouled Up Beyond All Recognition processing")

#------------------------------------------------------------------------

class TestIt(TestWrapper):
    """Class for testcase definition"""
    # note: script_module used in argument parsing sanity check (e.g., --help)
    script_module = TestWrapper.get_testing_module_name(__file__, THE_MODULE)
    #
    # TODO: use_temp_base_dir = True    # treat TEMP_BASE as dir (e.g., for simpler organization with many tests)
    # note: temp_file defined by parent (along with script_module, temp_base, and test_num)

    def make_summary_for_issues(self, issues_text=None):
        """Return dashboard summary without test results, using ISSUES_TEXT for installation issues file
        Note: the file is omitted when ISSUES_TEXT is None (i.e., as with a clean installation)"""
        missing_path = Path(self.temp_file + ".missing")
        issues_path = Path(self.temp_file + ".issues.txt")
        if issues_text is not None:
            issues_path.write_text(issues_text, encoding="utf-8")
        summary = THE_MODULE.make_summary(
            missing_path, missing_path, missing_path, None, None,
            install_issues=issues_path)
        debug.trace_expr(5, summary)
        return summary

    @pytest.mark.xfail                   # TODO: remove xfail
    def test_01_installation_issues_flagged(self):
        """Make sure recorded installation issues are shown in report"""
        debug.trace(4, f"TestIt.test_01_installation_issues_flagged(); self={self}")
        summary = self.make_summary_for_issues(
            "Package installation failed for required-packages.txt\n"
            "\n"
            "Package not installed: lynx\n")
        assert summary["installation_issues"] == [
            "Package installation failed for required-packages.txt",
            "Package not installed: lynx"]
        markdown = THE_MODULE.format_markdown(summary)
        assert "## Installation issues" in markdown
        assert "- Package not installed: lynx" in markdown
        return

    @pytest.mark.xfail                   # TODO: remove xfail
    def test_02_clean_installation(self):
        """Make sure no installation section shown unless issues recorded"""
        debug.trace(4, f"TestIt.test_02_clean_installation(); self={self}")
        summary = self.make_summary_for_issues(None)
        assert summary["installation_issues"] == []
        assert "Installation issues" not in THE_MODULE.format_markdown(summary)
        summary = self.make_summary_for_issues("\n")
        assert summary["installation_issues"] == []
        return

    @pytest.mark.xfail                   # TODO: remove xfail
    def test_03_whatever(self):
        """TODO: flesh out test for whatever (e.g., result parsing)"""
        debug.trace(4, f"TestIt.test_03_whatever(); self={self}")
        assert False, "TODO: Implement"
        return

    @pytest.mark.xfail                   # TODO: remove xfail
    def test_04_python_log_counts(self):
        """Make sure Python results counted with or without tests/ prefix, but just once per file"""
        ## NOTE: Test facilitated by Claude Code using Opus 5.6.
        debug.trace(4, f"TestIt.test_04_python_log_counts(); self={self}")
        log_path = Path(self.temp_file + ".log")
        log_path.write_text(
            "Warning: tests/test_count_it.py 18 of 23 tests failed: 78.26%; success (21.74%); threshold=50.0%.\n"
            "Warning: tests/test_check_errors.py 1 of 7 tests failed: 14.29%; success (85.71%); threshold=50.0%.\n"
            "Warning: test_check_errors.py 1 of 7 tests failed: 14.29%; success (85.71%); threshold=40%.\n",
            encoding="utf-8")
        assert THE_MODULE.parse_python_log(log_path) == {
            "test_count_it.py": {"failed": 18, "total": 23},
            "test_check_errors.py": {"failed": 1, "total": 7}}
        return

#------------------------------------------------------------------------

if __name__ == '__main__':
    debug.trace_current_context()
    invoke_tests(__file__)
