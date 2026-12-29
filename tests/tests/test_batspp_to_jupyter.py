#! /usr/bin/env python3
"""Tests for converting BatsPP test files to Jupyter notebooks."""

import nbformat

from tests import batspp_to_jupyter as THE_MODULE


def test_batspp_notebook_kernel(tmp_path, monkeypatch):
    """Jupyter should select Bash without an explicit kernel override."""
    monkeypatch.chdir(tmp_path)
    test_file = tmp_path / "example.batspp"
    test_file.write_text("$ echo first\nfirst\n# Example\n$ echo hello\nhello\n",
                         encoding="utf-8")
    converter = THE_MODULE.BatsppToJupyter(str(test_file), "", False, False, False)
    converter.process_nb()

    notebook = nbformat.read(tmp_path / "example.ipynb", as_version=4)
    nbformat.validate(notebook)
    assert notebook.metadata["kernelspec"] == {
        "name": "bash", "display_name": "Bash", "language": "bash",
    }
    assert [cell.source for cell in notebook.cells] == [
        "echo first", "# Example\necho hello",
    ]
