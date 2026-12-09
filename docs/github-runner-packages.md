# GitHub Actions Runner Package Correspondence

<!-- via Gemini 4 Carbon -->

This document records the correspondence between the packages installed by [github.yml](../.github/workflows/github.yml) across **Linux** (`ubuntu-24.04`), **macOS** (`macos-26`), and **Windows** (`windows-latest` under Git Bash) and the repository's dependency files:

- [required-packages.txt](../required-packages.txt) — system/OS packages (using Ubuntu/Debian `apt` names)
- [requirements.txt](../requirements.txt) — Python `pip` packages

## 80-20 Strategy Across Platforms

- **Linux (`ubuntu-24.04`)**: Installs the full main package lists directly from `requirements.txt` and `required-packages.txt` (plus `libegl1` for headless `PyQt6`), matching the primary Ubuntu development environment.
- **macOS (`macos-26`) and Windows (`windows-latest`)**: Use an **80-20 test-focused subset** so that nearly all Python unit tests (`tests/test_*.py` via `tests/master_test.py`) and BatsPP alias notebooks (`tests/*.ipynb` via `tests/batspp_report.py`) run cleanly without:
  - Failing on Debian-specific package names (`enchant-2`, `ncurses-bin`, `openssh-client`, `python-is-python3`, `libxml2-utils`, `libegl1`).
  - Downloading ~600+ MB of heavy ML/data-science wheels (`numba`, `gensim`, `scikit-learn`, `pandas`, `matplotlib`, full `jupyter` notebook server) that are not imported by any active test.

---

## 1. System Packages (`required-packages.txt` and Runner Extras)

### Main Packages in `required-packages.txt`

| `required-packages.txt` (Ubuntu) | Linux (`ubuntu-24.04`) | macOS (`macos-26`) | Windows (`windows-latest` + Git Bash) | Test Usage / Notes |
| :--- | :--- | :--- | :--- | :--- |
| `ansifilter` | `apt-get install ansifilter` | `brew install ansifilter` | *Omitted (80-20)* | Referenced in 1 notebook (`trace-extensionless-shortcut-V2.ipynb`) |
| `bats` | `apt-get install bats` | `brew install bats-core` | `npm install --global bats` | Core Bats runner (`simple_batspp.py` / `batspp_report.py` when `BASH_EVAL=0`) |
| `bc` | `apt-get install bc` | Pre-installed (`/usr/bin/bc`) | *Omitted (80-20)* | Used in `alias-calculator-commands.ipynb` and `old-calc` alias |
| `diffutils` | `apt-get install diffutils` (pre-installed) | Pre-installed (`/usr/bin/diff`, `cmp`) | Pre-installed in Git Bash (`/usr/bin/diff`, `cmp`) | Used in `tests/run_tests.bash` and 5+ notebooks |
| `enchant-2` | `apt-get install enchant-2` | `brew install enchant` | Bundled in `pyenchant` wheel (unused in tests) | C spellcheck library for optional `pyenchant` |
| `git` | `apt-get install git` (pre-installed) | Pre-installed (`/usr/bin/git`) | Pre-installed (Git for Windows) | `git-aliases-tests-{1,2,3}.ipynb`, `test_git_repo_report.py`, `summary_stats.bash` |
| `jupyter-core` | `apt-get install jupyter-core` + `pip` | *Omitted* (`.ipynb` parsed via `json` in `jupyter_to_batspp.py`) | *Omitted* (`.ipynb` parsed via `json` in `jupyter_to_batspp.py`) | Not invoked at test runtime (`ipython` is installed directly) |
| `less` | `apt-get install less` (pre-installed) | Pre-installed (`/usr/bin/less`) | Pre-installed in Git Bash (`/usr/bin/less`) | Pager aliases and 10 notebooks |
| `lynx` | `apt-get install lynx` | `brew install lynx` | `choco install lynx` | `lynx-dump-stdout` (`trace-extensionless-shortcut-V2.ipynb`) |
| `ncurses-bin` | `apt-get install ncurses-bin` (pre-installed) | Pre-installed (`/usr/bin/tput`) | Pre-installed in Git Bash (`/usr/bin/tput`) | `tput` terminal helpers across 13 notebooks |
| `openssh-client` | `apt-get install openssh-client` (pre-installed) | Pre-installed (`/usr/bin/ssh`, `scp`) | Pre-installed in Git Bash (`/usr/bin/ssh`, `scp`) | `ssh-agent` / `scp` support in `tests/summary_stats.bash` |
| `perl` | `apt-get install perl` (pre-installed) | Pre-installed (`/usr/bin/perl`) | Pre-installed (Git Bash `/usr/bin/perl` & Strawberry Perl) | **Critical**: `check_errors.perl` (every notebook), `perlgrep.perl`, startup aliases, `test_count_it.py` |
| `python3-pip` | `actions/setup-python@v7` + `apt-get` | `actions/setup-python@v7` | `actions/setup-python@v7` | Installs Python test dependencies |
| `python3` | `actions/setup-python@v7` + `apt-get` | `actions/setup-python@v7` | `actions/setup-python@v7` (`python3.exe`) | **Critical**: all Python tests, `master_test.py`, `batspp_report.py`, `eval_condition.py` |
| `python-is-python3` | `apt-get install python-is-python3` | `actions/setup-python@v7` provides `python` | `actions/setup-python@v7` provides `python.exe` | Plain `python` shebangs/calls in `count_it.py` and 9 notebooks |
| `tar` | `apt-get install tar` (pre-installed) | `brew install gnu-tar` (`gnubin` on `PATH`) | Pre-installed in Git Bash (`/usr/bin/tar` GNU) | `tar-aliases-tests.ipynb` (80% threshold) and `summary_stats.bash` |
| `tcsh` | `apt-get install tcsh` | `brew install tcsh` (also `/bin/csh`) | *Omitted (80-20)* | `csh` checks in `trace-unix-alias.ipynb` and `trace-unix-general.ipynb` |
| `time` | `apt-get install time` | `brew install gnu-time` (`gnubin` on `PATH`) | Bash builtin `time` (no `/usr/bin/time` binary) | `time` / `gtime` in 6 notebooks |
| `wget` | `apt-get install wget` (pre-installed) | `brew install wget` | `choco install wget` | Web download aliases |
| `libxml2-utils` | `apt-get install libxml2-utils` | Pre-installed (`/usr/bin/xmllint`) | Pre-installed (`/c/Strawberry/c/bin/xmllint.exe`) | `xmllint` in `check-html` (`alias-html-test.ipynb`) |
| `zip` | `apt-get install zip` (pre-installed) | Pre-installed (`/usr/bin/zip`, `unzip`) | `choco install zip` (`unzip` pre-installed in Git Bash) | `create-zip` in `test-tomohara-proper-aliases-part2.ipynb` |

### Additional Platform-Specific Packages Installed by the Runner (Not in `required-packages.txt`)

| Runner Package | Platform | Reason |
| :--- | :--- | :--- |
| `libegl1` | Linux (`apt-get`) | Required by `PyQt6` on headless Ubuntu (`test_clipboard_button.py`); macOS and Windows bundle native Cocoa/Win32 backends inside the `PyQt6` wheel. |
| `bash` | macOS (`brew`) | Replaces Apple's legacy `/bin/bash` (3.2) with modern Bash 5.x for `#!/usr/bin/env bash` scripts (Git Bash on Windows and Ubuntu 24.04 already provide Bash 5.2). |
| `coreutils`, `findutils`, `gnu-sed`, `grep` (+ `libexec/gnubin` on `PATH`) | macOS (`brew`) | Linux base packages assumed implicitly by `required-packages.txt` and Windows Git Bash, but BSD by default on macOS. Needed across all 44 notebooks for GNU flags (`grep --perl-regexp` in `egrep`, `sed -r` in `testnum`/`testuser`, `date --date` in `todays-date`, `chmod --changes`, `mkdir --parents`, `head --verbose`). |

### Optional Packages (`#opt#`) in `required-packages.txt`

None of the `#opt#` lines in `required-packages.txt` (`ImageMagick`, `acl`, `awscli`, `colout`, `curl`, `cvs`, `ghostscript`, `gimp`, `gv`, `gwenview`, `kazam`, `kcov`, `kdiff3`, `libreoffice`, `lsb-release`, `mercurial`, `nautilus`, `nmap`, `nvidia-utils-common`, `nvtop`, `p7zip-full`, `poppler-utils`, `pv`, `rcs`, `screen`, `shellcheck`, `tesseract-ocr`) are installed by `github.yml`. Several CLI tools among them (`curl`, `ImageMagick`, `p7zip-full`/`7z`, `shellcheck`, `awscli`) are already pre-installed on GitHub-hosted runner images; `kcov` is built from source only in [weekly-test-dashboard.yml](../.github/workflows/weekly-test-dashboard.yml).

---

## 2. Python Packages (`requirements.txt`)

### Test-Active Packages (Installed on Linux, macOS, and Windows)

These **13 packages** cover all imports and CLI calls across the 13 `tests/test_*.py` suites, `tests/master_test.py`, `tests/batspp_report.py`, `tests/eval_condition.py`, `simple_batspp.py`, `jupyter_to_batspp.py`, and the 44 active BatsPP `.ipynb` notebooks:

| Package in `requirements.txt` | Linux (`-r requirements.txt`) | macOS & Windows (80-20 `pip install`) | Test Consumers |
| :--- | :--- | :--- | :--- |
| `batspp` | Installed | Installed | `batspp_report.py` (`batspp --version`, `--batspp` mode), `test-tomohara-proper-aliases-part2.ipynb` |
| `bashlex` | Installed | Installed | `mezcla.bash_ast` -> `bash2python.py` -> `test_bash2python.py` (104 tests), `test_bash2python_diff.py` |
| `click` | Installed | Installed | `bash2python.py`, `bash2python_diff.py`, `test_bash2python_diff.py` |
| `diskcache` | Installed | Installed | `bash2python.py` -> `test_bash2python.py`, `test_bash2python_diff.py` |
| `ipython` | Installed | Installed | `trace-python-commands.ipynb` (`ipython --version`) |
| `mezcla>=1.4.1.1` | Installed | Installed | Core library imported by all 13 Python test suites, `master_test.py`, `batspp_report.py`, and tested scripts |
| `openai` | Installed | Installed | `bash2python.py` -> `test_bash2python.py`, `test_bash2python_diff.py` |
| `pylint` | Installed | Installed | `python-lint` aliases in `trace-python-commands.ipynb` |
| `PyMuPDF` | Installed | Installed | `pdf_redact_text.py` -> `test_pdf_redact_text.py` |
| `PyQt6` | Installed | Installed | `clipboard_button.py` -> `test_clipboard_button.py` (uses `QT_QPA_PLATFORM=offscreen`) |
| `pytest` | Installed | Installed | `tests/master_test.py` test collection and execution for all `tests/test_*.py` modules |
| `pyyaml` | Installed | Installed | `tests/master_test.py` and `tests/batspp_report.py` (`tests/thresholds.yaml` loader) |
| `unidecode` | Installed | Installed | `count_it.py` -> `test_count_it.py` |

### Transitive, Non-Test, and Optional Packages in `requirements.txt`

| Package(s) in `requirements.txt` | Linux | macOS & Windows | Status / Rationale |
| :--- | :--- | :--- | :--- |
| `requests`, `six` | Installed | Installed transitively via `mezcla>=1.4.1.1` | Declared in `mezcla`'s `pyproject.toml` `dependencies` (along with `asttokens`, `bs4`, `executing`, `typing_extensions`). |
| `bash_kernel`, `jupyter` | Installed | Omitted (80-20) | Only needed for interactive notebook authoring; `jupyter_to_batspp.py` parses `.ipynb` directly with Python's `json` stdlib module. |
| `gensim`, `matplotlib`, `nltk`, `numba`, `numpy`, `pandas`, `Pillow`, `pyenchant`, `scikit-learn`, `selenium` | Installed | Omitted (80-20) | Heavy ML/scientific/browser packages (~600+ MB) or native C-library bindings not used by active tests (`numpy` is only in uninvoked `tests/kcov_result.py`; `selenium` is only in manual `tests/automate_notebook.py`). |
| `absl-py`, `cachetools`, `cherrypy`, `extcolors`, `flask`, `importlib_metadata`, `psutil`, `stop-words`, `tqdm`, `webcolors`, `xmltodict`, `youtube-transcript-api` | Installed | Omitted (80-20) | Used only by standalone utility scripts without active CI tests (e.g., `tqdm` in `backup_dir.py`, `xmltodict` in `tests/cobertura_to_json.py`) or optional `mezcla` modules. |
| `#opt#`: `black`, `spacy`, `tesseract`, `torch`, `transformers` | Commented out | Commented out | Optional packages excluded on all runners unless manually uncommented. |
