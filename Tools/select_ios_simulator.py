#!/usr/bin/env python3
"""Select an available iPhone simulator at or above an iOS version."""

from __future__ import annotations

import argparse
import json
import re
import sys
from typing import Any


RUNTIME_VERSION = re.compile(r"\.iOS-(\d+)(?:-(\d+))?")


def select_simulator(
    payload: dict[str, Any], minimum_version: tuple[int, int]
) -> str | None:
    """Return an iPhone UDID from the newest eligible installed runtime."""
    candidates: list[tuple[tuple[int, int], str]] = []
    for runtime, devices in payload.get("devices", {}).items():
        match = RUNTIME_VERSION.search(runtime)
        if not match:
            continue
        version = (int(match.group(1)), int(match.group(2) or 0))
        if version < minimum_version:
            continue
        for device in devices:
            if (
                device.get("isAvailable", True)
                and str(device.get("name", "")).startswith("iPhone")
                and device.get("udid")
            ):
                candidates.append((version, str(device["udid"])))

    if not candidates:
        return None
    return max(candidates, key=lambda candidate: candidate[0])[1]


def parse_version(value: str) -> tuple[int, int]:
    parts = value.split(".", maxsplit=1)
    try:
        return (int(parts[0]), int(parts[1]) if len(parts) == 2 else 0)
    except ValueError as error:
        raise argparse.ArgumentTypeError("version must look like 26.5") from error


def main(arguments: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--minimum-version", type=parse_version, required=True)
    options = parser.parse_args(arguments)
    simulator = select_simulator(json.load(sys.stdin), options.minimum_version)
    if simulator is None:
        print("No eligible available iPhone simulator found.", file=sys.stderr)
        return 1
    print(simulator)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
