"""Compatibility facade for packaged sticker adapter."""

from kida_server.adapters.sticker import (
    STICKER_BACKEND_MODULE,
    ModuleLoader,
    StickerAdapter,
    StickerResult,
)
from kida_server.services.sticker_generation import (
    StickerBackendNotInstalled,
    StickerModuleUnavailable,
)

__all__ = [
    "STICKER_BACKEND_MODULE",
    "ModuleLoader",
    "StickerAdapter",
    "StickerBackendNotInstalled",
    "StickerModuleUnavailable",
    "StickerResult",
]
