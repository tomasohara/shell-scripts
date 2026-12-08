#! /usr/bin/env python3
#
# Report the status of Git repositories below a directory.
#
# note: via a braindead copilot/GPT-5.6-Luna combination
#

"""Find Git repositories below a directory and report their local state.

Sample usage:
   git_repo_report.py ~/src
"""

# Standard modules
from dataclasses import dataclass
from pathlib import Path
import os
import subprocess
from typing import List, Optional, Sequence

# Local modules
from mezcla import debug
from mezcla import glue_helpers as gh
from mezcla.main import Main
from mezcla import system

TL = debug.TL
ROOT_ARG = "root"


@dataclass
class RepositoryReport:
    """Collected information for one working-tree repository."""

    path: Path
    status: str
    last_update: str
    branches: str
    error: Optional[str] = None


class Helper:
    """Repository discovery, Git commands, and report generation helper."""

    def __init__(self) -> None:
        """Initialize the repository report helper."""
        self._seen = set()
        debug.trace_object(TL.VERBOSE, self, label=f"{self.__class__.__name__} instance")

    def _add_repository(self, path: Path, repositories: List[Path]) -> None:
        """Add PATH once, preserving the first discovered spelling."""
        resolved = path.resolve()
        if resolved not in self._seen:
            self._seen.add(resolved)
            repositories.append(resolved)

    def discover_repositories(self, root: Path) -> List[Path]:
        """Return unique working-tree Git repositories below ROOT."""
        root = root.expanduser().resolve()
        self._seen.clear()
        repositories = []
        if root.is_dir() and (root / ".git").exists():
            self._add_repository(root, repositories)

        for current, directories, _files in os.walk(root, followlinks=False):
            current_path = Path(current)
            if (current_path / ".git").exists():
                self._add_repository(current_path, repositories)
            directories[:] = [directory for directory in directories
                              if directory != ".git"]
        return sorted(repositories)

    def _run_git(self, repository: Path,
                 arguments: Sequence[str]) -> subprocess.CompletedProcess:
        """Run Git for REPOSITORY and capture its output."""
        return subprocess.run(
            ["git", "-C", str(repository), *arguments],
            capture_output=True,
            text=True,
            check=False,
        )

    def report_repository(self, repository: Path) -> RepositoryReport:
        """Collect status, last commit, and local branch information."""
        status_result = self._run_git(repository, ["status", "--short", "--branch"])
        update_result = self._run_git(
            repository,
            ["log", "-1", "--format=%cI%x09%h%x09%s"],
        )
        branches_result = self._run_git(repository, ["branch", "-vv"])

        errors = []
        for label, result in (("status", status_result),
                              ("last update", update_result),
                              ("branches", branches_result)):
            if result.returncode != 0:
                detail = result.stderr.strip() or f"exit status {result.returncode}"
                errors.append(f"{label}: {detail}")

        return RepositoryReport(
            path=repository,
            status=status_result.stdout.rstrip(),
            last_update=update_result.stdout.rstrip(),
            branches=branches_result.stdout.rstrip(),
            error="; ".join(errors) or None,
        )

    def format_report(self, report: RepositoryReport) -> str:
        """Format one repository report for terminal output."""
        sections = [f"=== {report.path} ===",
                    report.status or "(no status output)",
                    f"Last update: {report.last_update or '(no commits)'}",
                    "Local branches:",
                    report.branches or "(none)"]
        if report.error:
            sections.append(f"ERROR: {report.error}")
        return "\n".join(sections)

    def process(self, root: Path) -> List[RepositoryReport]:
        """Collect reports for all repositories below ROOT."""
        debug.trace(TL.DETAILED, f"Helper.process(): root={root}")
        reports = [self.report_repository(repository)
                   for repository in self.discover_repositories(root)]
        for report in reports:
            print(self.format_report(report))
        return reports


def discover_repositories(root: Path) -> List[Path]:
    """Return unique working-tree Git repositories below ROOT."""
    return Helper().discover_repositories(root)


def _run_git(repository: Path, arguments: Sequence[str]) -> subprocess.CompletedProcess:
    """Run Git for REPOSITORY and capture its output."""
    return Helper()._run_git(repository, arguments)


def report_repository(repository: Path) -> RepositoryReport:
    """Collect status, last commit, and local branch information."""
    return Helper().report_repository(repository)


def format_report(report: RepositoryReport) -> str:
    """Format one repository report for terminal output."""
    return Helper().format_report(report)


class Script(Main):
    """Command-line interface for the repository report."""

    def setup(self) -> None:
        """Read and normalize the root directory argument."""
        debug.trace(TL.VERBOSE, f"Script.setup(): self={self}")
        self.root = Path(self.get_parsed_argument(ROOT_ARG) or ".").expanduser()
        self.helper = Helper()

    def run_main_step(self) -> None:
        """Discover repositories and print their reports."""
        debug.trace(TL.DETAILED, f"Script.run_main_step(): root={self.root}")
        if not self.root.is_dir():
            raise ValueError(f"Not a directory: {self.root}")
        self.helper.process(self.root)


def main() -> None:
    """Entry point."""
    debug.trace(TL.DETAILED, f"main(): script={system.real_path(__file__)}")
    app = Script(
        description=__doc__.format(script=gh.basename(__file__)),
        skip_input=True,
        manual_input=True,
        positional_arguments=[ROOT_ARG],
    )
    app.run()


if __name__ == "__main__":
    main()
