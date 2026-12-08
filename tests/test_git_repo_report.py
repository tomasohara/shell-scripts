#! /usr/bin/env python3
#
# Tests for ../git_repo_report.py
#
# note: via a braindead copilot/GPT-5.6-Luna combination
#

"""Tests for git_repo_report module."""

# TODO: Use numbered tests to order additional cases.
# TODO: Review tests/template.py before adding subprocess-based tests.
# TODO: Prefer direct helper tests over run_script tests when possible.
# TODO: Add environment-option tests if the command gains internal options.

# Standard modules
from pathlib import Path
import subprocess

# Installed modules
import pytest

# Local modules
## TODO: from mezcla import debug
## TODO: from mezcla.my_regex import my_re
## TODO: from mezcla import system
## TODO: from mezcla.unittest_wrapper import TestWrapper
import git_repo_report as THE_MODULE

# Note: THE_MODULE is the module object under test; a future TestWrapper-based
# suite should also define TestIt.script_module from this file.
# TODO: Use TestWrapper helpers for subprocess and temporary-file diagnostics.
# TODO: Add command-line tests after the report format is stabilized.


def _initialize_repository(path: Path) -> None:
    """Create a repository with one committed file."""
    path.mkdir(parents=True)
    subprocess.run(["git", "init", "-q", str(path)], check=True)
    subprocess.run(["git", "-C", str(path), "config", "user.name", "Test User"],
                   check=True)
    subprocess.run(["git", "-C", str(path), "config", "user.email",
                    "test@example.com"], check=True)
    (path / "tracked.txt").write_text("tracked\n")
    subprocess.run(["git", "-C", str(path), "add", "tracked.txt"], check=True)
    subprocess.run(["git", "-C", str(path), "commit", "-q", "-m", "initial"],
                   check=True)


def test_discover_repositories_finds_nested_repositories(tmp_path):
    """Discovery finds repositories and ignores ordinary directories."""
    first = tmp_path / "first"
    nested = tmp_path / "group" / "nested"
    _initialize_repository(first)
    _initialize_repository(nested)
    (tmp_path / "ordinary").mkdir()

    assert THE_MODULE.discover_repositories(tmp_path) == sorted([first, nested])


def test_report_repository_includes_status_commit_and_branches(tmp_path):
    """A report includes clean status, the last commit, and local branches."""
    repository = tmp_path / "repo"
    _initialize_repository(repository)

    report = THE_MODULE.report_repository(repository)
    formatted = THE_MODULE.format_report(report)

    assert "##" in report.status
    assert "initial" in report.last_update
    assert "* master" in report.branches or "* main" in report.branches
    assert str(repository) in formatted
    assert report.error is None


def test_report_repository_shows_untracked_files(tmp_path):
    """A report preserves Git's short status for untracked files."""
    repository = tmp_path / "repo"
    _initialize_repository(repository)
    (repository / "untracked.txt").write_text("untracked\n")

    report = THE_MODULE.report_repository(repository)

    assert "?? untracked.txt" in report.status


def test_helper_processes_and_prints_reports(tmp_path, capsys):
    """The template-style helper prints reports and returns their data."""
    repository = tmp_path / "repo"
    _initialize_repository(repository)

    reports = THE_MODULE.Helper().process(tmp_path)

    assert [report.path for report in reports] == [repository]
    assert f"=== {repository} ===" in capsys.readouterr().out


@pytest.mark.xfail(reason="TODO: add coverage for inaccessible directories")
def test_inaccessible_directory_is_reported():
    """TODO: Verify discovery diagnostics for inaccessible directories."""
    assert False
