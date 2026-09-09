"""Optional BiRefNet sticker backend for Kida's Mac server.

Image/model dependencies remain lazy so base server stays dependency-light. Install
``requirements-sticker.txt`` for rembg/ONNX CPU or
``requirements-sticker-gpu.txt`` for torch/BiRefNet acceleration.

Backends auto-select, with ``KIDA_STICKER_BACKEND=torch|rembg`` override:

* torch: full BiRefNet on MPS/CUDA/CPU, best cutout quality;
* rembg: ``birefnet-general-lite`` through ONNX runtime.
"""

from __future__ import annotations

import hashlib
import io
import os
import threading

from kida_server.adapters.sticker_cache import StickerResultCache
from kida_server.observability import stderr_diagnostics


_SESSION = None
_TORCH_MODEL = None
_BACKEND = None
_MODEL_LOCK = threading.RLock()
_DIAGNOSTICS = stderr_diagnostics()
_CACHE = StickerResultCache(max_entries=64)


def _torch_ok() -> bool:
    try:
        import torch  # noqa: F401
        import transformers  # noqa: F401
        return True
    except Exception:
        return False


def _rembg_ok() -> bool:
    try:
        import rembg  # noqa: F401
        return True
    except Exception:
        return False


def available() -> bool:
    """Return whether a torch or rembg backend can run."""
    return _torch_ok() or _rembg_ok()


def _backend() -> str:
    """Pick and retain forced backend or prefer torch when available."""
    global _BACKEND
    with _MODEL_LOCK:
        if _BACKEND is None:
            forced = os.environ.get("KIDA_STICKER_BACKEND")
            _BACKEND = forced if forced in ("torch", "rembg") else (
                "torch" if _torch_ok() else "rembg"
            )
            _DIAGNOSTICS.backend_selected(component="sticker", backend=_BACKEND)
        return _BACKEND


def _session():
    """Load and retain rembg session, with provider fallback.

    CPU remains default. CoreML execution is opt-in because prior measurement found
    high first-run graph compilation cost for limited steady-state gain.
    """
    global _SESSION
    with _MODEL_LOCK:
        if _SESSION is None:
            from rembg import new_session
            model = os.environ.get("KIDA_STICKER_MODEL", "birefnet-general-lite")
            providers = [
                provider.strip()
                for provider in os.environ.get(
                    "KIDA_STICKER_PROVIDERS", "CPUExecutionProvider"
                ).split(",")
                if provider.strip()
            ]
            try:
                _SESSION = new_session(model, providers=providers)
            except Exception as error:
                _DIAGNOSTICS.provider_fallback(
                    provider="sticker.providers",
                    fallback="default",
                    error=error,
                )
                _SESSION = new_session(model)
        return _SESSION


def _torch_model():
    """Load and retain full BiRefNet on MPS, CUDA, or CPU."""
    global _TORCH_MODEL
    with _MODEL_LOCK:
        if _TORCH_MODEL is None:
            import torch
            from transformers import AutoModelForImageSegmentation
            repo = os.environ.get("KIDA_STICKER_TORCH_MODEL", "ZhengPeng7/BiRefNet")
            # Published checkpoint uses fp16; convert to fp32 to match input tensors.
            model = (
                AutoModelForImageSegmentation.from_pretrained(
                    repo,
                    trust_remote_code=True,
                )
                .eval()
                .float()
            )
            device = "mps" if torch.backends.mps.is_available() else (
                "cuda" if torch.cuda.is_available() else "cpu"
            )
            _TORCH_MODEL = (model.to(device), device)
        return _TORCH_MODEL


def _torch_matte(image):
    """Return L-mode alpha mask through BiRefNet."""
    import numpy as np
    import torch
    from PIL import Image
    model, device = _torch_model()
    mean, std = (0.485, 0.456, 0.406), (0.229, 0.224, 0.225)
    arr = (
        np.asarray(
            image.convert("RGB").resize((1024, 1024), Image.BILINEAR),
            dtype=np.float32,
        )
        / 255.0
    )
    for channel in range(3):
        arr[:, :, channel] = (arr[:, :, channel] - mean[channel]) / std[channel]
    value = torch.from_numpy(arr.transpose(2, 0, 1)[None]).to(device)
    with torch.no_grad():
        output = model(value)
        if hasattr(output, "logits"):
            output = output.logits
        if isinstance(output, (list, tuple)):
            output = output[-1]
        probability = output.sigmoid()[0, 0].float().cpu().numpy()
    probability = (
        (probability - probability.min())
        / (probability.max() - probability.min() + 1e-8)
    )
    return Image.fromarray((probability * 255).astype("uint8"), "L").resize(
        image.size,
        Image.LANCZOS,
    )


def _cutout_rgba(image):
    """Return torch BiRefNet cutout, falling back to rembg."""
    if _backend() == "torch":
        try:
            rgba = image.convert("RGBA")
            rgba.putalpha(_torch_matte(image))
            return rgba
        except Exception as error:
            _DIAGNOSTICS.provider_fallback(
                provider="sticker.torch",
                fallback="rembg",
                error=error,
            )
    from rembg import remove
    return remove(image, session=_session(), post_process_mask=True).convert("RGBA")


def warm_up(run_inference: bool = True) -> bool:
    """Preload selected backend and optionally run tiny inference."""
    if not available():
        return False
    _torch_model() if _backend() == "torch" else _session()
    if run_inference:
        from PIL import Image, ImageDraw

        image = Image.new("RGB", (96, 96), (250, 248, 241))
        draw = ImageDraw.Draw(image)
        draw.rounded_rectangle((22, 20, 74, 76), radius=14, fill=(70, 126, 220))
        buffer = io.BytesIO()
        image.save(buffer, format="JPEG", quality=90)
        make_sticker(buffer.getvalue(), max_side=128, outline=True, outline_px=3)
    return True


def cache_key(
    image_bytes: bytes,
    max_side: int,
    outline: bool,
    outline_px: int | None,
) -> str:
    return (
        f"{hashlib.sha256(image_bytes).hexdigest()}:"
        f"{max_side}:{outline}:{outline_px}"
    )


def make_sticker(
    image_bytes: bytes,
    max_side: int = 1024,
    outline: bool = True,
    outline_px: int | None = None,
) -> tuple[bytes, tuple[int, int]]:
    """Return PNG bytes and dimensions for die-cut sticker."""
    key = cache_key(image_bytes, max_side, outline, outline_px)
    cached = _CACHE.get(key)
    if cached is not None:
        return cached

    from PIL import Image

    image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
    if max(image.size) > max_side:
        image.thumbnail((max_side, max_side), Image.LANCZOS)

    cutout = _cutout_rgba(image)
    if outline:
        cutout = _add_white_outline(cutout, outline_px)

    box = cutout.getbbox()
    if box:
        cutout = cutout.crop(box)

    buffer = io.BytesIO()
    cutout.save(buffer, format="PNG")

    result = (buffer.getvalue(), cutout.size)
    _CACHE.put(key, result)
    return result


def _add_white_outline(cutout, outline_px: int | None):
    """Dilate alpha into white silhouette behind object."""
    from PIL import Image, ImageFilter

    alpha = cutout.split()[-1]
    width, height = cutout.size
    radius = outline_px or max(3, min(width, height) // 90)
    kernel = radius * 2 + 1
    dilated = alpha.filter(ImageFilter.MaxFilter(kernel))

    sticker = Image.new("RGBA", cutout.size, (255, 255, 255, 0))
    solid_white = Image.new("RGBA", cutout.size, (255, 255, 255, 255))
    sticker.paste(solid_white, (0, 0), dilated)
    sticker.alpha_composite(cutout)
    return sticker
