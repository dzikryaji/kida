"""Compatibility facade for packaged optional sticker backend."""

from kida_server.adapters.sticker_backend import (
    available,
    cache_key,
    make_sticker,
    warm_up,
)

__all__ = ["available", "cache_key", "make_sticker", "warm_up"]
