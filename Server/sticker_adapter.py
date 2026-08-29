"""Lazy adapter for Kida's optional sticker backend module."""

from __future__ import annotations

import importlib
from typing import Any, Callable


ModuleLoader = Callable[[str], Any]
StickerResult = tuple[bytes, tuple[int, int]]


class StickerModuleUnavailable(RuntimeError):
    """The optional sticker module itself could not be imported."""


class StickerBackendNotInstalled(RuntimeError):
    """The sticker module loaded but no supported model backend is installed."""


class StickerAdapter:
    """Keeps optional package loading outside HTTP and startup composition."""

    def __init__(
        self,
        module_loader: ModuleLoader = importlib.import_module,
    ) -> None:
        self._module_loader = module_loader
        self._module: Any = None

    def _load(self) -> Any:
        if self._module is not None:
            return self._module
        try:
            self._module = self._module_loader("sticker_service")
        except Exception as error:
            raise StickerModuleUnavailable(str(error)) from error
        return self._module

    @property
    def is_available(self) -> bool:
        try:
            return bool(self._load().available())
        except Exception:
            return False

    def require_available(self) -> Any:
        module = self._load()
        if not module.available():
            raise StickerBackendNotInstalled(
                "sticker backend not installed "
                "(pip install -r Server/requirements-sticker.txt)"
            )
        return module

    def warm_up(self, run_inference: bool = True) -> bool:
        module = self._load()
        if not module.available():
            return False
        return bool(module.warm_up(run_inference=run_inference))

    def generate(self, image_bytes: bytes) -> StickerResult:
        module = self.require_available()
        return module.make_sticker(image_bytes)
