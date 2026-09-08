#!/usr/bin/env python3
"""Compatibility CLI and import alias for :mod:`kida_server.app`."""

from __future__ import annotations

import sys

from kida_server import app as _app


if __name__ == "__main__":
    _app.main()
else:
    # Preserve mutable module-level test/integration seams while package owns behavior.
    sys.modules[__name__] = _app
