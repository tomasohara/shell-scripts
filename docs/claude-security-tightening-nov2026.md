## Tightening test credentials

via https://github.com/tomasohara/shell-scripts/pull/89 `[Tighten test credentials: SSH key via repo secret, CodeQL advanced setup, TEST_REPO_USER]`

## Summary

Tightens up how credentials are used during testing, so that nothing sensitive needs to be checked in.

- **SSH key via repo secret:** `github.yml` has a new step that writes the `TEST_SSH_KEY` secret to a file outside the repo and exports only its path (`TEST_SSH_KEY_FILE`), so the key itself is not in the environment of the tests. `tests/summary_stats.bash` reads the key from that path instead of `tests/scrappycito.pem`, and disables `USE_SSH_AUTH` with a warning when no key is available (e.g., pull requests from forks or Dependabot).
- **CodeQL advanced setup:** adds `.github/workflows/codeql.yml` (Python and Actions) with `.github/codeql/codeql-config.yml` excluding `tests/resources` and `tests/bash2py-data`. Other suggested exclusions are listed there as TODO's.
- **TEST_REPO_USER:** the git alias tests take the Github user for the test repo from `TEST_REPO_USER` (default `scrappycito`), set in the global setup of each notebook, so major test overhauls can be tried against a separate copy of `git-bash-test`. The corresponding `output-files/*.batspp` were regenerated.
- **Cleanup:** removes the checked-in token from `tests/wip/summary_stats_old.bash` and fixes the key path used with `scp`.

## Notes

- Requires the `TEST_SSH_KEY` repo secret (private key); without it the tests run with SSH off, so the alias tests that push will fail.
- `TEST_REPO_USER` can optionally be set as a repo variable.
- `weekly-test-dashboard.yml` was not given the credentials step, so it runs without SSH.
- The previously exposed tokens and key remain in the history of other branches, so they should be treated as compromised regardless of this change.
- The `TEST_REPO_USER` default is duplicated in `summary_stats.bash` and the three notebooks (see TODO.txt note on source of truth).

## Testing

- New key-setup logic exercised in isolation (key given; no key with SSH requested; no key without SSH).
- Workflows checked with actionlint; regenerated `.batspp` files match `jupyter_to_batspp.py` output.
- The full test suite was not run locally, as the git alias tests push to the live test repo.

Change facilitated by Claude Code using model Claude Fable 5.2.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
