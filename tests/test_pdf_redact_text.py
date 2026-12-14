"""Tests for pdf_redact_text."""

# Standard modules
import importlib.util
from pathlib import Path
import sys
import tempfile

# Installed modules
## OLD:
## import pymupdf
## import pytest
import pytest

if sys.platform == "cygwin" and importlib.util.find_spec("pymupdf") is None:
    pytest.skip("PyMuPDF unavailable on Cygwin", allow_module_level=True)

import pymupdf

# Local modules
from mezcla import debug
from mezcla import system
from mezcla.unittest_wrapper import TestWrapper, invoke_tests

THE_MODULE = None
try:
    import pdf_redact_text as THE_MODULE
except:
    system.print_exception_info("pdf_redact_text import")


class TestIt(TestWrapper):
    """Tests for PDF redaction helper."""

    script_module = TestWrapper.get_testing_module_name(__file__, THE_MODULE)

    @staticmethod
    def _create_pdf(path: Path) -> None:
        """Create a small text PDF for testing."""
        doc = pymupdf.open()
        page = doc.new_page()
        page.insert_text((72, 72), "Name: Example Person")
        page.insert_text((72, 100), "Email: example@example.com")
        page.insert_text((72, 128), "Keep this line")
        doc.save(str(path))
        doc.close()

    def test_01_redacts_matching_line(self):
        """Matching line is gone; unrelated text remains."""
        debug.trace(4, f"TestIt.test_01_redacts_matching_line(); self={self}")

        with tempfile.TemporaryDirectory() as temp_dir:
            input_pdf = Path(temp_dir) / "input.pdf"
            output_pdf = Path(temp_dir) / "output.pdf"
            self._create_pdf(input_pdf)

            count = THE_MODULE.Helper().redact(
                str(input_pdf), str(output_pdf), r"example@example\.com"
            )

            self.do_assert(count == 1, f"Expected 1 redacted line, got {count}")
            doc = pymupdf.open(str(output_pdf))
            text = "\n".join(page.get_text() for page in doc)
            doc.close()

            self.do_assert("example@example.com" not in text, "Email remains")
            self.do_assert("Name: Example Person" in text, "Name was changed")
            self.do_assert("Keep this line" in text, "Unrelated line was changed")

    def test_02_no_match_does_not_write_output(self):
        """No match raises an error and does not create the output PDF."""
        debug.trace(4, f"TestIt.test_02_no_match_does_not_write_output(); self={self}")

        with tempfile.TemporaryDirectory() as temp_dir:
            input_pdf = Path(temp_dir) / "input.pdf"
            output_pdf = Path(temp_dir) / "output.pdf"
            self._create_pdf(input_pdf)

            with pytest.raises(ValueError, match="No matching text lines"):
                THE_MODULE.Helper().redact(
                    str(input_pdf), str(output_pdf), r"not-present"
                )

            self.do_assert(not output_pdf.exists(), "Output unexpectedly exists")

    def test_03_rejects_same_input_and_output(self):
        """Input and output must be different files."""
        debug.trace(4, f"TestIt.test_03_rejects_same_input_and_output(); self={self}")

        with tempfile.TemporaryDirectory() as temp_dir:
            input_pdf = Path(temp_dir) / "input.pdf"
            self._create_pdf(input_pdf)

            with pytest.raises(ValueError, match="must be different"):
                THE_MODULE.Helper().redact(
                    str(input_pdf), str(input_pdf), r"example"
                )

    def test_04_redacts_matching_span(self):
        """Span scope removes the matching span but preserves nearby text."""
        debug.trace(4, f"TestIt.test_04_redacts_matching_span(); self={self}")

        with tempfile.TemporaryDirectory() as temp_dir:
            input_pdf = Path(temp_dir) / "input.pdf"
            output_pdf = Path(temp_dir) / "output.pdf"

            doc = pymupdf.open()
            page = doc.new_page()
            page.insert_text((72, 72), "Keep: ", fontsize=11)
            email_x = 72 + pymupdf.get_text_length(
                "Keep: ", fontname="helv", fontsize=11
            )
            page.insert_text(
                (email_x, 72),
                "example@example.com",
                fontsize=11,
                color=(1, 0, 0),
            )
            doc.save(str(input_pdf))
            doc.close()

            count = THE_MODULE.Helper().redact(
                str(input_pdf),
                str(output_pdf),
                r"example@example\.com",
                scope="span",
            )

            self.do_assert(count == 1, f"Expected 1 redacted span, got {count}")
            output_doc = pymupdf.open(str(output_pdf))
            text = "\n".join(page.get_text() for page in output_doc)
            output_doc.close()

            self.do_assert(
                "example@example.com" not in text,
                "Matching email remains",
            )
            self.do_assert("Keep:" in text, "Neighboring text was removed")               

if __name__ == "__main__":
    debug.trace_current_context()
    invoke_tests(__file__)
