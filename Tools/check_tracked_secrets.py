#!/usr/bin/env python3
"""Reject common credential shapes in tracked and non-ignored repository files."""

from __future__ import annotations

import argparse
from pathlib import Path
import re
import subprocess
import sys
from typing import Iterable


SECRET_PATTERNS = (
    re.compile(r"AIza[0-9A-Za-z_-]{35}"),
    re.compile(r"tvly-[0-9A-Za-z_-]{16,}"),
    re.compile(r"sk-[0-9A-Za-z_-]{20,}"),
    re.compile(r"sk_[0-9A-Za-z]{20,}"),
    re.compile(r"AKIA[0-9A-Z]{16}"),
    re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
)

SAFE_MARKERS = (
    "YOUR_",
    "YOUR-",
    "PASTE_",
    "PASTE-",
    "EXAMPLE",
    "local-dev-token",
    "$(",
)


def finding_lines(path: str, text: str) -> list[int]:
    """Return one-based lines containing a likely credential."""
    findings: list[int] = []
    for number, line in enumerate(text.splitlines(), start=1):
        upper_line = line.upper()
        if any(marker.upper() in upper_line for marker in SAFE_MARKERS):
            continue
        if any(pattern.search(line) for pattern in SECRET_PATTERNS):
            findings.append(number)
    return findings


def git_candidate_paths(root: Path) -> list[Path]:
    """Return tracked and untracked non-ignored files reported by Git."""
    result = subprocess.run(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        cwd=root,
        check=True,
        capture_output=True,
    )
    return sorted(
        Path(value.decode("utf-8", errors="surrogateescape"))
        for value in result.stdout.split(b"\0")
        if value
    )


def scan(root: Path, paths: Iterable[Path]) -> list[tuple[Path, int]]:
    findings: list[tuple[Path, int]] = []
    for relative_path in paths:
        path = root / relative_path
        if not path.is_file():
            continue
        data = path.read_bytes()
        if b"\0" in data:
            continue
        text = data.decode("utf-8", errors="replace")
        findings.extend(
            (relative_path, line) for line in finding_lines(str(relative_path), text)
        )
    return findings


def main(arguments: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Scan tracked and untracked non-ignored files for common secrets."
    )
    parser.add_argument("--root", type=Path, default=Path.cwd())
    options = parser.parse_args(arguments)
    root = options.root.resolve()

    try:
        findings = scan(root, git_candidate_paths(root))
    except (OSError, subprocess.CalledProcessError) as error:
        print(f"secret scan failed: {error}", file=sys.stderr)
        return 2

    if findings:
        for path, line in findings:
            print(f"{path}:{line}: possible committed secret", file=sys.stderr)
        return 1

    print("Tracked-secret scan passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
