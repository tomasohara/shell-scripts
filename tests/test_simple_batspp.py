#! /usr/bin/env python
#
# Test(s) for ../simple_batspp.py
#
# Notes:
# - For debugging the tested script, the ALLOW_SUBCOMMAND_TRACING environment
#   option shows tracing output normally suppressed by unittest_wrapper.py.
# - This can be run as follows:
#   $ PYTHONPATH=".:$PYTHONPATH" python ./mezcla/tests/test_simple_batspp.py
# - Ignores class-internals warning:
#   pylint: disable=protected-access
#

"""Tests for simple_batspp module"""

# Standard packages
## TODO: from collections import defaultdict

# Installed packages
import pytest

# Local packages
from mezcla.unittest_wrapper import TestWrapper
from mezcla.unittest_wrapper import trap_exception
from mezcla import debug
## TODO: from mezcla import glue_helpers as gh
from mezcla.my_regex import my_re
from mezcla import system
## OLD: from mezcla import glue_helpers as gh

# Note: Two references are used for the module to be tested:
#    THE_MODULE:                  global module object
#    TestTemplate.script_module:  path to file
import simple_batspp as THE_MODULE
#
# Note: sanity test for customization (TODO: remove if desired)
if not my_re.search(__file__, r"\btemplate.py$"):
    debug.assertion("mezcla.template" not in str(THE_MODULE))

## TODO:
## # Environment options
## # Note: These are just intended for internal options, not for end users.
## # It also allows for enabling options in one place.
## #
## FUBAR = system.getenv_bool("FUBAR", False,
##                            description="Fouled Up Beyond All Recognition processing")

FUBAR_TEST = r"""
    # Global setup
    $ num_fu=0
    $ alias fubar='let num_fu++; echo num_fu=$num_fu'

    # Test fu
    $ fubar
    num_fu=1
    
    # Test fu again
    $ fubar
    num_fu=2
""".replace("    ", "")

#------------------------------------------------------------------------

class TestIt(TestWrapper):
    """Class for command-line based testcase definition"""
    script_module = TestWrapper.get_testing_module_name(__file__, THE_MODULE)
    #
    # TODO: use_temp_base_dir = True            # treat TEMP_BASE as directory
    # note: temp_file defined by parent (along with script_module, temp_base, and test_num)

    @trap_exception
    def test_data_file_subprocess(self):
        """Makes sure alias-based tests run correctly via BASH_EVAL.
        note: This uses a subprocess: see test_data_file_direct for the class-based invocation."""
        debug.trace(4, f"TestIt.test_data_file_subprocess(); self={self}")

        system.write_file(self.temp_file, FUBAR_TEST)
        output = self.run_script(
            options=f"--output {self.temp_file}.batspp",
            env_options=("TEST_FILE=1 MATCH_SENTINELS=1 PARA_BLOCKS=1 BASH_EVAL=1"
                         " GLOBAL_TEST_DIR=1 IGNORE_SETUP_OUTPUT=1"
                         " IGNORE_ALL_COMMENTS=1 FORCE_RUN=1"),
            data_file=self.temp_file)
        # note: The global setup block is emitted as raw code (not a numbered test),
        # so only 2 actual tests are counted ("Test fu" and "Test fu again").
        self.do_assert("2 tests, 0 failure(s), 0 ignored" in output)
        return

    def _run_data_file_direct(self):
        """Helper for test_data_file_direct that returns the app"""
        self.monkeypatch.setattr(THE_MODULE, "TEST_FILE", True)
        self.monkeypatch.setattr(THE_MODULE, "MATCH_SENTINELS", True)
        self.monkeypatch.setattr(THE_MODULE, "GLOBAL_TEST_DIR", True)
        self.monkeypatch.setattr(THE_MODULE, "PARA_BLOCKS", True)
        self.monkeypatch.setattr(THE_MODULE, "BASH_EVAL", True)
        self.monkeypatch.setattr(THE_MODULE, "IGNORE_SETUP_OUTPUT", True)
        self.monkeypatch.setattr(THE_MODULE, "IGNORE_ALL_COMMENTS", True)
        temp_file = self.create_temp_file(FUBAR_TEST)
        runtime_args = ["--force", temp_file]
        app = THE_MODULE.get_app(runtime_args=runtime_args)
        app.run()
        out = self.get_stdout()
        self.do_assert("2 tests, 0 failure(s), 0 ignored" in out)
        return app

    def test_data_file_direct(self):
        """Version of test_data_file using API (i.e., not subprocess)"""
        self._run_data_file_direct()

    def test_reentry_app(self):
        """Verifies that Batspp can be run multiple times (re-entry) without state corruption by resetting the app"""
        debug.trace(4, f"TestIt.test_reentry_app(); self={self}")
        
        # 1. First run via app.run()
        app = self._run_data_file_direct()
        
        # 2. Re-run via setup() and run_main_step()
        self.clear_stdout_stderr()
        app.setup()
        app.run_main_step()
        
        out2 = self.get_stdout_stderr()[0]
        self.do_assert("2 tests, 0 failure(s), 0 ignored" in out2, f"Second run failed: {out2}")
        return

    ## OLD: @pytest.mark.xfail                   # TODO: remove xfail
    @trap_exception
    def test_preprocess_batspp(self):
        """TODO: flesh out test for preprocess_batspp"""
        debug.trace(4, f"TestIt.test_preprocess_batspp(); self={self}")
        contents = ("$ echo hey \\\n" +
                    "you\n")
        self.do_assert("\\" not in THE_MODULE.preprocess_batspp(contents))
        return

    @trap_exception
    def test_convert_to_bats_preserves_single_quotes(self):
        """Make sure debug trace keeps single quotes in expected text"""
        debug.trace(4, f"TestIt.test_convert_to_bats_preserves_single_quotes(); self={self}")
        test_obj = THE_MODULE.CommandTests()
        old_omit_trace = THE_MODULE.OMIT_TRACE
        try:
            THE_MODULE.OMIT_TRACE = False
            test_case = THE_MODULE.TestFieldTypes(
                entire="# Test quote check\n",
                title="quote-check",
                setup="",
                actual="$ echo ok\n",
                # note: Changed to FYI to avoid false positive with check_errors.perl when debugging
                expected="FYI: Use 'git-update-force' to update with changed files",
            )
            bats_text, _ = test_obj._convert_to_bats(test_case)
            self.do_assert("Use 'git-update-force'" in bats_text)
            self.do_assert('Use "git-update-force"' not in bats_text)
        finally:
            THE_MODULE.OMIT_TRACE = old_omit_trace
        return

    @trap_exception
    def test_convert_to_bats_escapes_double_quote_and_dollar(self):
        """Make sure debug trace escapes shell-sensitive chars in header text"""
        debug.trace(4, f"TestIt.test_convert_to_bats_escapes_double_quote_and_dollar(); self={self}")
        test_obj = THE_MODULE.CommandTests()
        old_omit_trace = THE_MODULE.OMIT_TRACE
        try:
            THE_MODULE.OMIT_TRACE = False
            test_case = THE_MODULE.TestFieldTypes(
                entire="# Test shell escape check\n",
                title="shell-escape-check",
                setup="",
                actual="$ echo ok\n",
                expected='value: "double" $HOME',
            )
            bats_text, _ = test_obj._convert_to_bats(test_case)
            self.do_assert('\\"double\\"' in bats_text)
            self.do_assert('\\$HOME' in bats_text)
        finally:
            THE_MODULE.OMIT_TRACE = old_omit_trace
        return

    @trap_exception
    def test_convert_to_bats_no_elision_for_long_expected(self):
        """Make sure long expected text is preserved (not elided) in debug header"""
        debug.trace(4, f"TestIt.test_convert_to_bats_no_elision_for_long_expected(); self={self}")
        test_obj = THE_MODULE.CommandTests()
        old_omit_trace = THE_MODULE.OMIT_TRACE
        old_max_len = THE_MODULE.MAX_ESCAPED_LEN
        try:
            THE_MODULE.OMIT_TRACE = False
            THE_MODULE.MAX_ESCAPED_LEN = 24
            test_case = THE_MODULE.TestFieldTypes(
                entire="# Test long expected\n",
                title="long-expected",
                setup="",
                actual="$ echo ok\n",
                expected="0123456789-abcdefghijklmnopqrstuvwxyz-tail",
            )
            bats_text, _ = test_obj._convert_to_bats(test_case)
            self.do_assert("abcdefghijklmnopqrstuvwxyz-tail" in bats_text)
        finally:
            THE_MODULE.OMIT_TRACE = old_omit_trace
            THE_MODULE.MAX_ESCAPED_LEN = old_max_len
        return

    @trap_exception
    def test_bats_eval_dir_setup(self):
        """Make sure BATS mode (BASH_EVAL=False) guards global-test-dir copy and uses TEMP_DIR"""
        debug.trace(4, f"TestIt.test_bats_eval_dir_setup(); self={self}")
        self.monkeypatch.setattr(THE_MODULE, "BASH_EVAL", False)
        self.monkeypatch.setattr(THE_MODULE, "COPY_DIR", True)
        # note: STRICT_BASH_EVAL controls errexit
        self.monkeypatch.setattr(THE_MODULE, "STRICT_BASH_EVAL", False)
        # 1. GLOBAL_TEST_DIR=True: global copy guarded against re-sourcing in same dir
        self.monkeypatch.setattr(THE_MODULE, "GLOBAL_TEST_DIR", True)
        test_obj = THE_MODULE.CommandTests()
        bats_tests, _ = test_obj.get_bats_tests(FUBAR_TEST)
        self.do_assert('if [ "$(realpath .)" != "$(realpath "$test_folder")" ]; then' in bats_tests)
        self.do_assert("set +o errexit" in bats_tests)
        # 2. GLOBAL_TEST_DIR=False: per-test folder placed under TEMP_DIR (not '.')
        self.monkeypatch.setattr(THE_MODULE, "GLOBAL_TEST_DIR", False)
        test_case = THE_MODULE.TestFieldTypes(
            entire="# Setup\n$ echo setup\n",
            title="local-dir",
            setup="",
            actual="$ echo ok\n",
            expected="",
        )
        bats_text, _ = test_obj._convert_to_bats(test_case)
        self.do_assert(f'test_folder="{THE_MODULE.TEMP_DIR}/' in bats_text)
        self.do_assert("|| true" in bats_text)
        return

    @trap_exception
    def test_strict_bash_eval_error_status(self):
        """Make sure STRICT_BASH_EVAL emits ERR diagnostics at DEBUG_LEVEL=3 with real status"""
        debug.trace(4, f"TestIt.test_strict_bash_eval_error_status(); self={self}")
        bad_cmd_test = (
            "# Test missing command\n"
            "$ nonexistent_cmd_for_strict_test_xyz\n"
            "ok\n"
        )
        system.write_file(self.temp_file, bad_cmd_test)
        eval_log = f"{self.temp_file}.eval.log"
        self.run_script(
            options=f"--output {self.temp_file}.batspp",
            env_options=(
                f"DEBUG_LEVEL=3 TEST_FILE=1 MATCH_SENTINELS=1 PARA_BLOCKS=1"
                f" BASH_EVAL=1 STRICT_BASH_EVAL=1 EVAL_LOG={eval_log}"
                f" IGNORE_ALL_COMMENTS=1 FORCE_RUN=1"
            ),
            data_file=self.temp_file,
        )
        eval_log_text = system.read_file(eval_log)
        self.do_assert("ERROR status=127" in eval_log_text,
                       f"expected real status=127 in eval log: {eval_log_text!r}")
        return


#------------------------------------------------------------------------

if __name__ == '__main__':
    debug.trace_current_context()
    pytest.main([__file__])
