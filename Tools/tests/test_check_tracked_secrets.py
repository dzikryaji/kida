from __future__ import annotations

from pathlib import Path
import subprocess
import tempfile
import unittest

from Tools.check_tracked_secrets import finding_lines, git_candidate_paths


class FindingLinesTests(unittest.TestCase):
    def test_detects_provider_and_cloud_secret_shapes(self) -> None:
        samples = [
            "AIza" + "A" * 35,
            "tvly-" + "b" * 24,
            "sk_" + "c" * 32,
            "AKIA" + "D" * 16,
            "-----BEGIN " + "PRIVATE KEY-----",
        ]

        for sample in samples:
            with self.subTest(sample=sample[:5]):
                self.assertEqual(finding_lines("source.txt", sample), [1])

    def test_allows_templates_and_local_test_values(self) -> None:
        text = "\n".join(
            [
                "GEMINI_API_KEY =",
                "TAVILY_API_KEY=tvly-YOUR_KEY",
                "VLM_SERVER_TOKEN = local-dev-token",
                "API_KEY = PASTE_VALUE_HERE",
                "token = $(KIDA_TOKEN)",
            ]
        )

        self.assertEqual(finding_lines("Secrets.example.xcconfig", text), [])

    def test_reports_each_matching_line_once(self) -> None:
        text = ("tvly-" + "x" * 20) + " " + ("sk_" + "y" * 28)

        self.assertEqual(finding_lines("source.txt", text), [1])


class GitCandidatePathsTests(unittest.TestCase):
    def test_includes_tracked_and_untracked_nonignored_files_only(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            subprocess.run(["git", "init", "-q"], cwd=root, check=True)
            (root / ".gitignore").write_text("ignored.env\n", encoding="utf-8")
            (root / "tracked.txt").write_text("safe\n", encoding="utf-8")
            (root / "new.txt").write_text("safe\n", encoding="utf-8")
            (root / "ignored.env").write_text("private\n", encoding="utf-8")
            subprocess.run(
                ["git", "add", ".gitignore", "tracked.txt"],
                cwd=root,
                check=True,
            )

            paths = git_candidate_paths(root)

            self.assertEqual(paths, [Path(".gitignore"), Path("new.txt"), Path("tracked.txt")])


if __name__ == "__main__":
    unittest.main()
