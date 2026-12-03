"""Checks quick_validate's error, warning, and recommendation levels:
uv run --no-project --with pyyaml python scripts/test_quick_validate.py"""
import tempfile
import unittest
from pathlib import Path

from quick_validate import validate_skill

# The spec's good example. A skill built from it must produce no finding.
DESCRIPTION = (
    "Extracts text and tables from PDF files, fills PDF forms, and merges multiple PDFs. "
    "Use when working with PDF documents or when the user mentions PDFs, forms, or document extraction."
)


def skill_md(extra="", name="pdf-processing", description=DESCRIPTION, body="Run the extraction script.\n"):
    return f"---\nname: {name}\ndescription: {description}\n{extra}---\n\n# PDF processing\n\n{body}"


def validate(content, dir_name="pdf-processing", files=None):
    with tempfile.TemporaryDirectory() as tmp:
        skill = Path(tmp) / dir_name
        skill.mkdir()
        (skill / "SKILL.md").write_text(content, encoding="utf-8")
        for relative, text in (files or {}).items():
            (skill / relative).parent.mkdir(parents=True, exist_ok=True)
            (skill / relative).write_text(text, encoding="utf-8")
        return validate_skill(skill)


class QuickValidateTest(unittest.TestCase):
    def test_clean_skill_prints_only_the_valid_line(self):
        extra = 'license: Apache-2.0\ncompatibility: Requires Python 3.14+ and uv\nmetadata:\n  version: "1.0"\n'
        self.assertEqual(validate(skill_md(extra)), (True, "Skill is valid!"))

    def test_upload_rejections_warn_without_failing(self):
        extra = f"when_to_use: Use for PDFs.\nversion: 1.2.0\ncompatibility: {'x' * 501}\n"
        files = {"sub/SKILL.md": "---\nname: sub\n---\n", "node_modules/pkg/SKILL.md": ""}
        valid, report = validate(skill_md(extra), files=files)
        self.assertTrue(valid)
        self.assertRegex(report, r"WARNING .*\[claude-code-field\] `when_to_use` .*Codex")
        self.assertRegex(report, r"WARNING .*\[unknown-field\] `version` .*metadata")
        self.assertIn("[compatibility-length]", report)
        self.assertIn("more SKILL.md files: sub/SKILL.md.", report)
        self.assertTrue(report.splitlines()[-1].startswith("Skill is valid! (4 warnings"))

    def test_misspelled_key_suggests_the_field(self):
        valid, report = validate(skill_md("when_tu_use: Use for PDFs.\n"))
        self.assertTrue(valid)
        self.assertIn("Did you mean `when_to_use`?", report)

    def test_spec_violations_still_fail(self):
        cases = {
            "missing description": "---\nname: pdf-processing\n---\n\nBody\n",
            "uppercase name": skill_md(name="PDF-Processing"),
            "long description": skill_md(description="x" * 1025),
        }
        for label, content in cases.items():
            with self.subTest(label):
                valid, report = validate(content)
                self.assertFalse(valid)
                self.assertTrue(report.splitlines()[-1].startswith("Skill is invalid"))

    def test_name_directory_mismatch_warns(self):
        valid, report = validate(skill_md(), dir_name="pdf")
        self.assertTrue(valid)
        self.assertIn("[name-directory]", report)

    def test_reference_checks(self):
        body = "Read [the guide](guides/a.md) and [the form](guides/missing.md).\n"
        files = {"guides/a.md": "See `guides/b.md`.\n", "guides/b.md": "Details.\n"}
        valid, report = validate(skill_md(body=body), files=files)
        self.assertTrue(valid)
        self.assertIn("SKILL.md links to `guides/missing.md`", report)
        self.assertIn("guides/b.md (via guides/a.md)", report)


if __name__ == "__main__":
    unittest.main()
