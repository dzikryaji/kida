"""Thread-safe in-memory LRU cache for generated sticker results."""

from __future__ import annotations

import threading
from collections import OrderedDict
from typing import Optional


StickerResult = tuple[bytes, tuple[int, int]]


class StickerResultCache:
    """Small observable LRU cache with no image/model dependencies."""

    def __init__(self, max_entries: int = 64) -> None:
        if max_entries <= 0:
            raise ValueError("max_entries must be positive")
        self._max_entries = max_entries
        self._values: "OrderedDict[str, StickerResult]" = OrderedDict()
        self._lock = threading.Lock()
        self._hits = 0
        self._misses = 0

    def get(self, key: str) -> Optional[StickerResult]:
        with self._lock:
            value = self._values.get(key)
            if value is None:
                self._misses += 1
                return None
            self._values.move_to_end(key)
            self._hits += 1
            return value

    def put(self, key: str, value: StickerResult) -> None:
        with self._lock:
            self._values[key] = value
            self._values.move_to_end(key)
            if len(self._values) > self._max_entries:
                self._values.popitem(last=False)

    def clear(self) -> None:
        with self._lock:
            self._values.clear()
            self._hits = 0
            self._misses = 0

    @property
    def count(self) -> int:
        with self._lock:
            return len(self._values)

    @property
    def hits(self) -> int:
        with self._lock:
            return self._hits

    @property
    def misses(self) -> int:
        with self._lock:
            return self._misses
