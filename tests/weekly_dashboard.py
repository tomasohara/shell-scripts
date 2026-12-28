#!/usr/bin/env python3
#
# Generate a compact weekly test-dashboard record from the existing test output.
# The record is designed for GitHub Actions artifacts, so a later dashboard can
# consume a stable JSON schema without re-running the tests.
#
## NOTE: Initial dashboard reporting facilitated by GitHub Copilot (GPT-5.6 Terra).
## UPDATE 2026-11-15: Guard missing paths and add --dispatch.
## UPDATE 2026-12-28: Count Python tests listed with tests/ prefix (facilitated by Claude Code using Opus 5.6).
## UPDATE 2026-11-30: Flag dependency installation issues (facilitated by Claude Code using Fable 5.2).

"""
Create a weekly summary of Python, alias, and Kcov test results.

The GitHub Actions workflow retains the JSON result as an artifact and uses the
Markdown result for the Actions summary and optional SMTP email.

Sample usage:
   {script} --python-log=test-results/test-run.log \
       --alias-reports=test-results/batspp/txt-reports \
       --kcov-reports=test-results/batspp/kcov-output \
       --install-issues=test-results/installation-issues.txt \
       --output=test-results/weekly-summary.json \
       --markdown=test-results/weekly-summary.md
   {script} --dispatch
"""

import json
import os
import re
from datetime import datetime, timezone
from pathlib import Path

# Local modules
from mezcla import debug
from mezcla import glue_helpers as gh
from mezcla.main import Main


TL = debug.TL
# note: The optional tests/ prefix is not part of the name, so that a file listed both ways is counted once
PYTHON_RESULT = re.compile(
    ## BAD: r"^(?:FYI|Warning|Error): (?P<name>test_[^ ]+\.py) "
    r"^(?:FYI|Warning|Error): (?:tests/)?(?P<name>test_[^ ]+\.py) "
    r"(?P<failed>\d+) of (?P<total>\d+) tests failed:")
ALIAS_RESULT = re.compile(
    r"^Success Score: (?P<passed>\d+) out of (?P<total>\d+) \((?P<rate>[\d.]+)%\)$")
KCOV_RESULT = re.compile(
    r'"instrumented"\s*:\s*(?P<instrumented>\d+).*?"covered"\s*:\s*(?P<covered>\d+)')
VERSION_RESULT = re.compile(r"^(?P<name>[^:]+):\s*(?P<value>.+)$")
ALERT_COVERAGE_DROP = 2.0
MAX_CHANGED_TESTS = 8

PYTHON_LOG_ARG = "python-log"
ALIAS_REPORTS_ARG = "alias-reports"
KCOV_REPORTS_ARG = "kcov-reports"
ENVIRONMENT_ARG = "environment"
INSTALL_ISSUES_ARG = "install-issues"
PREVIOUS_ARG = "previous"
COMPARISON_RUN_ID_ARG = "comparison-run-id"
OUTPUT_ARG = "output"
MARKDOWN_ARG = "markdown"
DISPATCH_ARG = "dispatch"
WORKFLOW_FILE = "weekly-test-dashboard.yml"


def load_json(path):
    """Return JSON from PATH, or None when PATH does not exist."""
    return json.loads(path.read_text(encoding="utf-8")) if path and path.exists() else None


def current_snapshot():
    """Return GitHub Actions snapshot identity when running in Actions."""
    snapshot = {
        "commit": os.environ.get("GITHUB_SHA"),
        "ref": os.environ.get("GITHUB_REF_NAME"),
        "run_id": os.environ.get("GITHUB_RUN_ID"),
    }
    return {name: value for name, value in snapshot.items() if value}


def parse_python_log(path):
    """Return Python test counts indexed by module name from PATH."""
    results = {}
    if not path or not path.exists():
        debug.trace(TL.WARNING, f"Python log not found: {path}")
        return results
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        match = PYTHON_RESULT.match(line)
        if match:
            results[match["name"]] = {
                "failed": int(match["failed"]),
                "total": int(match["total"]),
            }
    return results


def parse_alias_reports(directory):
    """Return BatsPP success counts indexed by notebook-derived report name."""
    results = {}
    if not directory or not directory.exists():
        debug.trace(TL.WARNING, f"Alias reports directory not found: {directory}")
        return results
    for path in sorted(directory.glob("*.summary.txt")):
        for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
            match = ALIAS_RESULT.match(line)
            if match:
                results[path.name.removesuffix(".summary.txt")] = {
                    "passed": int(match["passed"]),
                    "total": int(match["total"]),
                }
                break
    return results


def parse_kcov_reports(directory):
    """Return the aggregate Kcov covered and instrumented line counts."""
    ## TODO2: rework to address issues noted by Claude 5.2 Fable
    ##    "Alias coverage" is not usable as reported. parse_kcov_reports sums every notebook's Kcov report, including copies of unrelated test scripts, so it shows 9–12% when about 58% of alias-file lines actually run.
    ##
    covered = instrumented = 0
    if not directory or not directory.exists():
        debug.trace(TL.WARNING, f"Kcov reports directory not found: {directory}")
        return {"covered": covered, "instrumented": instrumented}
    for path in directory.rglob("*.js"):
        match = KCOV_RESULT.search(path.read_text(encoding="utf-8", errors="replace"))
        if match:
            instrumented += int(match["instrumented"])
            covered += int(match["covered"])
    return {"covered": covered, "instrumented": instrumented}


def parse_environment(path):
    """Return the recorded test environment versions from PATH."""
    results = {}
    if not path or not path.exists():
        return results
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        match = VERSION_RESULT.match(line)
        if match:
            results[match["name"]] = match["value"]
    return results


def parse_install_issues(path):
    """Return the dependency installation issues recorded in PATH, one per line."""
    # note: The file is only created by the workflow when something went wrong
    results = []
    if path and path.exists():
        results = [line.strip()
                   for line in path.read_text(encoding="utf-8", errors="replace").splitlines()
                   if line.strip()]
        debug.trace(TL.WARNING, f"Installation issues noted in {path}: {results}")
    return results


def summarize_results(results, success_key):
    """Return aggregate passed, failed, and total counts for RESULTS."""
    total = sum(result["total"] for result in results.values())
    passed = sum(result.get(success_key, result["total"] - result.get("failed", 0))
                 for result in results.values())
    return {"passed": passed, "failed": total - passed, "total": total, "by_test": results}


def coverage_percent(coverage):
    """Return coverage percentage, or None when no lines were instrumented."""
    return (round(coverage["covered"] / coverage["instrumented"] * 100, 2)
            if coverage["instrumented"] else None)


def find_changes(current, previous, comparison_run_id=None):
    """Return actionable aggregate, environment, and test-level changes."""
    if not previous:
        return {"baseline": True, "alerts": [], "tests": [], "environment": []}

    changes = {"baseline": False, "alerts": [], "tests": [], "environment": []}
    if previous.get("snapshot") or comparison_run_id:
        changes["compared_to"] = dict(previous.get("snapshot", {}))
        if comparison_run_id:
            changes["compared_to"].setdefault("run_id", comparison_run_id)
    for suite in ("python", "aliases"):
        failed_delta = current["tests"][suite]["failed"] - previous["tests"][suite]["failed"]
        if failed_delta:
            changes["tests"].append({"suite": suite, "failed_delta": failed_delta})
            if failed_delta > 0:
                changes["alerts"].append(
                    f"{suite.title()} failures increased by {failed_delta}.")

    current_coverage = current["coverage"]["percent"]
    previous_coverage = previous.get("coverage", {}).get("percent")
    if current_coverage is not None and previous_coverage is not None:
        coverage_delta = round(current_coverage - previous_coverage, 2)
        if coverage_delta:
            changes["coverage_delta"] = coverage_delta
        if coverage_delta <= -ALERT_COVERAGE_DROP:
            changes["alerts"].append(
                f"Alias coverage dropped {abs(coverage_delta):.2f} percentage points.")

    previous_environment = previous.get("environment", {})
    for name, value in current["environment"].items():
        if name in previous_environment and value != previous_environment[name]:
            changes["environment"].append(
                {"name": name, "before": previous_environment[name], "after": value})
    if changes["environment"]:
        changes["alerts"].append("Supporting software versions changed.")
    return changes


## OLD: def make_summary(python_log, alias_reports, kcov_reports, environment, previous):
def make_summary(python_log, alias_reports, kcov_reports, environment, previous,
                 install_issues=None, comparison_run_id=None):
    """Build a versioned dashboard record from the collected result files."""
    python_results = parse_python_log(python_log)
    alias_results = parse_alias_reports(alias_reports)
    coverage = parse_kcov_reports(kcov_reports)
    coverage["percent"] = coverage_percent(coverage)
    summary = {
        "schema_version": 1,
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "snapshot": current_snapshot(),
        "environment": parse_environment(environment),
        "tests": {
            "python": summarize_results(python_results, "passed"),
            "aliases": summarize_results(alias_results, "passed"),
        },
        "coverage": coverage,
        "installation_issues": parse_install_issues(install_issues),
    }
    summary["changes"] = find_changes(summary, previous, comparison_run_id)
    return summary


def format_markdown(summary):
    """Format SUMMARY for the Actions step summary and optional email body."""
    lines = ["# Weekly test dashboard", ""]
    for suite in ("python", "aliases"):
        result = summary["tests"][suite]
        lines.append(
            f"- **{suite.title()} tests:** {result['passed']}/{result['total']} passed "
            f"({result['failed']} failed)")
    coverage = summary["coverage"]
    coverage_display = (f"{coverage['percent']:.2f}%" if coverage["percent"] is not None
                        else "not available")
    lines.append(
        f"- **Alias coverage:** {coverage_display} "
        f"({coverage['covered']}/{coverage['instrumented']} lines)")

    # Flag setup problems up front, as they can account for the failures above
    installation_issues = summary.get("installation_issues", [])
    if installation_issues:
        lines.extend([
            "",
            "## Installation issues",
            "> **Warning:** dependency setup was incomplete, so the results might include"
            " spurious failures (e.g., command not found).",
            ""])
        lines.extend(f"- {issue}" for issue in installation_issues)

    changes = summary["changes"]
    if changes["baseline"]:
        lines.extend(["", "> This is the baseline report; no prior weekly artifact was available."])
    elif changes["alerts"]:
        lines.extend(["", "## Changes requiring attention"])
        lines.extend(f"- {alert}" for alert in changes["alerts"])
    else:
        lines.extend(["", "## Changes", "- No aggregate regressions from the prior weekly run."])
    compared_to = changes.get("compared_to")
    if compared_to:
        comparison = compared_to.get("commit", compared_to.get("run_id", "unknown snapshot"))
        lines.extend(["", f"Compared with snapshot `{comparison}`."])

    if changes["environment"]:
        lines.extend(["", "## Environment changes"])
        lines.extend(
            f"- **{change['name']}:** `{change['before']}` -> `{change['after']}`"
            for change in changes["environment"])
    lines.extend([
        "",
        "Detailed per-test results and Kcov HTML are attached to this workflow run.",
    ])
    return "\n".join(lines) + "\n"


class WeeklyDashboard(Main):
    """Process dashboard input files into JSON and Markdown summaries."""

    python_log = None
    alias_reports = None
    kcov_reports = None
    environment = None
    install_issues = None
    previous = None
    comparison_run_id = None
    output = None
    markdown = None

    def setup(self):
        """Read paths supplied through dashboard command-line options."""
        self.python_log = self.get_parsed_option(PYTHON_LOG_ARG)
        self.alias_reports = self.get_parsed_option(ALIAS_REPORTS_ARG)
        self.kcov_reports = self.get_parsed_option(KCOV_REPORTS_ARG)
        self.environment = self.get_parsed_option(ENVIRONMENT_ARG)
        self.install_issues = self.get_parsed_option(INSTALL_ISSUES_ARG)
        self.previous = self.get_parsed_option(PREVIOUS_ARG)
        self.comparison_run_id = self.get_parsed_option(COMPARISON_RUN_ID_ARG)
        self.output = self.get_parsed_option(OUTPUT_ARG)
        self.markdown = self.get_parsed_option(MARKDOWN_ARG)
        required_options = (self.python_log, self.alias_reports, self.kcov_reports,
                            self.output, self.markdown)
        ## OLD: debug.assertion(all(required_options), "Required dashboard option missing")
        debug.assertion(self.get_parsed_option(DISPATCH_ARG) or all(required_options),
                        "Required dashboard option missing")
        debug.trace_object(TL.VERBOSE, self,
                           label=f"{self.__class__.__name__} instance")

    def run_main_step(self):
        """Write the dashboard summary using the supplied result directories."""
        if self.get_parsed_option(DISPATCH_ARG):
            output = gh.run(f"gh workflow run {WORKFLOW_FILE}")
            print(output)
            return
        summary = make_summary(
            Path(self.python_log), Path(self.alias_reports), Path(self.kcov_reports),
            Path(self.environment) if self.environment else None,
            ## OLD: load_json(Path(self.previous)) if self.previous else None)
            load_json(Path(self.previous)) if self.previous else None,
            install_issues=(Path(self.install_issues) if self.install_issues else None),
            comparison_run_id=self.comparison_run_id)
        Path(self.output).parent.mkdir(parents=True, exist_ok=True)
        Path(self.output).write_text(
            json.dumps(summary, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        Path(self.markdown).parent.mkdir(parents=True, exist_ok=True)
        Path(self.markdown).write_text(format_markdown(summary), encoding="utf-8")


def main():
    """Run the weekly dashboard command-line application."""
    app = WeeklyDashboard(
        description=__doc__.format(script=gh.basename(__file__)),
        skip_input=True,
        manual_input=True,
        auto_help=True,
        boolean_options=[
            (DISPATCH_ARG, "Trigger the GitHub Actions weekly dashboard workflow on demand"),
        ],
        text_options=[
            (PYTHON_LOG_ARG, "Path to the Python and BatsPP test output log"),
            (ALIAS_REPORTS_ARG, "Directory with BatsPP text summary files"),
            (KCOV_REPORTS_ARG, "Directory with Kcov report data"),
            (ENVIRONMENT_ARG, "Path to the tested software version record"),
            (INSTALL_ISSUES_ARG, "Path to the dependency installation issues, one per line"),
            (PREVIOUS_ARG, "Path to the previous weekly dashboard JSON"),
            (COMPARISON_RUN_ID_ARG, "Completed dashboard run ID used as the comparison baseline"),
            (OUTPUT_ARG, "Output path for the dashboard JSON"),
            (MARKDOWN_ARG, "Output path for the dashboard Markdown"),
        ])
    app.run()


if __name__ == "__main__":
    debug.trace_current_context(level=TL.QUITE_VERBOSE)
    main()
