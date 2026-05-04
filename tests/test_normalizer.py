import sys
import os
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "src"))

from commit_normalizer.normalizer import normalize
from commit_normalizer.rules import (
    capitalize_subject,
    strip_trailing_period,
    warn_long_subject,
    ensure_blank_line_before_body,
    strip_trailing_whitespace,
)


class TestCapitalizeSubject(unittest.TestCase):
    def test_capitalizes_lowercase(self):
        self.assertEqual(capitalize_subject("fix bug"), "Fix bug")

    def test_already_capitalized(self):
        self.assertEqual(capitalize_subject("Fix bug"), "Fix bug")

    def test_empty_string(self):
        self.assertEqual(capitalize_subject(""), "")

    def test_preserves_rest(self):
        self.assertEqual(capitalize_subject("add new Feature"), "Add new Feature")


class TestStripTrailingPeriod(unittest.TestCase):
    def test_removes_period(self):
        self.assertEqual(strip_trailing_period("Fix bug."), "Fix bug")

    def test_no_period(self):
        self.assertEqual(strip_trailing_period("Fix bug"), "Fix bug")

    def test_multiple_periods(self):
        self.assertEqual(strip_trailing_period("Fix bug..."), "Fix bug")

    def test_empty_string(self):
        self.assertEqual(strip_trailing_period(""), "")


class TestWarnLongSubject(unittest.TestCase):
    def test_short_subject_no_warning(self, capsys=None):
        result = warn_long_subject("Short subject")
        self.assertEqual(result, "Short subject")

    def test_exactly_72_chars(self):
        subject = "a" * 72
        result = warn_long_subject(subject)
        self.assertEqual(result, subject)

    def test_warns_on_73_chars(self):
        import io
        from contextlib import redirect_stderr
        subject = "a" * 73
        buf = io.StringIO()
        with redirect_stderr(buf):
            result = warn_long_subject(subject)
        self.assertEqual(result, subject)
        self.assertIn("73", buf.getvalue())

    def test_returns_subject_unchanged(self):
        subject = "x" * 80
        result = warn_long_subject(subject)
        self.assertEqual(result, subject)


class TestEnsureBlankLineBeforeBody(unittest.TestCase):
    def test_inserts_blank_line(self):
        lines = ["Subject", "Body text"]
        result = ensure_blank_line_before_body(lines)
        self.assertEqual(result, ["Subject", "", "Body text"])

    def test_blank_line_already_present(self):
        lines = ["Subject", "", "Body text"]
        result = ensure_blank_line_before_body(lines)
        self.assertEqual(result, ["Subject", "", "Body text"])

    def test_subject_only(self):
        lines = ["Subject"]
        result = ensure_blank_line_before_body(lines)
        self.assertEqual(result, ["Subject"])

    def test_empty_lines(self):
        lines = []
        result = ensure_blank_line_before_body(lines)
        self.assertEqual(result, [])


class TestStripTrailingWhitespace(unittest.TestCase):
    def test_strips_spaces(self):
        self.assertEqual(strip_trailing_whitespace(["hello   "]), ["hello"])

    def test_strips_tabs(self):
        self.assertEqual(strip_trailing_whitespace(["hello\t"]), ["hello"])

    def test_no_whitespace(self):
        self.assertEqual(strip_trailing_whitespace(["hello"]), ["hello"])

    def test_multiple_lines(self):
        self.assertEqual(
            strip_trailing_whitespace(["line1  ", "line2 ", "line3"]),
            ["line1", "line2", "line3"],
        )


class TestNormalize(unittest.TestCase):
    def test_already_valid_message(self):
        msg = "Fix the bug\n\nDetailed description.\n"
        result = normalize(msg)
        self.assertEqual(result, msg)

    def test_capitalizes_subject(self):
        result = normalize("fix the bug\n")
        self.assertEqual(result, "Fix the bug\n")

    def test_strips_trailing_period(self):
        result = normalize("Fix the bug.\n")
        self.assertEqual(result, "Fix the bug\n")

    def test_inserts_blank_line_before_body(self):
        result = normalize("Fix the bug\nSome body text\n")
        self.assertEqual(result, "Fix the bug\n\nSome body text\n")

    def test_strips_trailing_whitespace(self):
        result = normalize("Fix the bug   \n\nBody text  \n")
        self.assertEqual(result, "Fix the bug\n\nBody text\n")

    def test_combined_normalization(self):
        result = normalize("fix the bug.   \nsome body text   \n")
        self.assertEqual(result, "Fix the bug\n\nsome body text\n")

    def test_subject_only_no_blank_line_added(self):
        result = normalize("Fix the bug\n")
        self.assertEqual(result, "Fix the bug\n")

    def test_empty_message(self):
        result = normalize("")
        self.assertEqual(result, "")

    def test_long_subject_warning(self):
        import io
        from contextlib import redirect_stderr
        subject = "a" * 80
        buf = io.StringIO()
        with redirect_stderr(buf):
            result = normalize(subject + "\n")
        self.assertIn("80", buf.getvalue())
        self.assertEqual(result, ("A" + "a" * 79) + "\n")


if __name__ == "__main__":
    unittest.main()
