"""Thread-safe QQuickImageProvider for GRUB previews, preset thumbnails, and wallpapers."""

from __future__ import annotations

import os
import re
import threading
from typing import TYPE_CHECKING

from PySide6.QtCore import QSize, Qt
from PySide6.QtGui import QImage
from PySide6.QtQuick import QQuickImageProvider

from backend.config import DEFAULT_WALLPAPER
from backend.distro import detect_grub_env
from backend.grub_builder import BUNDLED_ICONS_DIR, grub_preview_png, grub_staged_theme_dir, grub_video_cache_dir
from backend.media import resolve_config_media_path

if TYPE_CHECKING:
    from .main import StudioBackend

SAFE_PNG_RE = re.compile(r"^[a-zA-Z0-9_.-]+\.png$")


def _is_dynamic_grub_key(key: str) -> bool:
    return key in ("grub-preview", "grub-staged-bg") or key.startswith(("grub-select/", "grub-builtin-bg/"))


class StudioImageProvider(QQuickImageProvider):
    """Cache-busting QImage provider for rendered GRUB previews, preset thumbs, and wallpapers."""

    def __init__(self, backend: StudioBackend):
        super().__init__(QQuickImageProvider.Image)
        self._backend = backend
        self._lock = threading.Lock()
        self._cache: dict[tuple[str, str, int], QImage] = {}

    def invalidate_cache(self) -> None:
        with self._lock:
            self._cache.clear()

    def _resolve_path(self, key: str) -> tuple[str, bool]:
        if key == "grub-preview":
            return grub_preview_png(), False
        if key == "grub-staged-bg":
            return os.path.join(grub_staged_theme_dir(), "background.jpg"), False
        if key.startswith("grub-select/"):
            part = key.split("/", 1)[1]
            if part in ("select_w.png", "select_c.png", "select_e.png"):
                return os.path.join(grub_staged_theme_dir(), part), False
            return "", False
        if key.startswith("grub-icon/"):
            icon_name = key.split("/", 1)[1]
            if SAFE_PNG_RE.fullmatch(icon_name):
                staged_icon = os.path.join(grub_staged_theme_dir(), "icons", icon_name)
                if os.path.isfile(staged_icon):
                    return staged_icon, False
                bundled_icon = os.path.join(BUNDLED_ICONS_DIR, icon_name)
                if os.path.isfile(bundled_icon):
                    return bundled_icon, False
            return "", False
        if key.startswith("grub-builtin-bg/"):
            preset_name = key.split("/", 1)[1].lower()
            theme_dir = detect_grub_env().builtin_themes.get(preset_name, "")
            if theme_dir:
                for cand in ("background.jpg", "background.png"):
                    p = os.path.join(theme_dir, cand)
                    if os.path.isfile(p):
                        return p, False
            return "", False
        if key.startswith("grub-builtin-icon/"):
            rest = key.split("/", 1)[1]
            if "/" in rest:
                preset_name, icon_name = rest.split("/", 1)
                theme_dir = detect_grub_env().builtin_themes.get(preset_name.lower(), "")
                if theme_dir and SAFE_PNG_RE.fullmatch(icon_name):
                    p = os.path.join(theme_dir, "icons", icon_name)
                    if os.path.isfile(p):
                        return p, False
            return "", False
        if key.startswith("preset-thumb/"):
            pid = key.split("/", 1)[1]
            presets = self._backend.presets_snapshot()
            match = next((p for p in presets if p.get("id") == pid), None)
            return (match.get("thumbPath", "") if match else DEFAULT_WALLPAPER), True

        cfg = self._backend.cfg_snapshot()
        vcache = grub_video_cache_dir()
        if key == "sddm-wallpaper":
            return resolve_config_media_path(cfg, "sddm-wallpaper-still", video_cache_dir=vcache), False
        if key == "grub-wallpaper":
            return resolve_config_media_path(cfg, "grub-wallpaper-still", video_cache_dir=vcache), False
        if key == "avatar":
            return resolve_config_media_path(cfg, "avatar"), False
        return "", False

    def requestImage(self, img_id: str, size: QSize, requested_size: QSize) -> QImage:
        base_id, _, qs = img_id.partition("?")
        key = base_id.strip("/")
        blur_px = 0
        for part in qs.split("&"):
            if part.startswith("blur="):
                try:
                    blur_px = max(0, min(40, int(round(float(part.split("=", 1)[1])))))
                except ValueError:
                    blur_px = 0

        path, thumb_mode = self._resolve_path(key)
        cache_key = (key, path, blur_px)
        bypass_cache = _is_dynamic_grub_key(key)

        if not bypass_cache:
            with self._lock:
                cached = self._cache.get(cache_key)
                if cached is not None:
                    img = cached
                    if requested_size.isValid() and requested_size.width() > 0 and requested_size.height() > 0:
                        return img.scaled(requested_size, Qt.KeepAspectRatioByExpanding, Qt.SmoothTransformation)
                    return img

        if path and os.path.isfile(path):
            if thumb_mode or (blur_px > 0 and key in ("sddm-wallpaper", "grub-wallpaper")):
                from PIL import Image as PilImage, ImageFilter, ImageOps

                with PilImage.open(path) as pil_im:
                    thumb = ImageOps.fit(pil_im.convert("RGB"), (480, 300), method=PilImage.Resampling.BILINEAR)
                    if blur_px > 0:
                        thumb = thumb.filter(ImageFilter.GaussianBlur(radius=blur_px))
                    raw = thumb.tobytes("raw", "RGB")
                    img = QImage(raw, thumb.width, thumb.height, thumb.width * 3, QImage.Format_RGB888).copy()
            else:
                img = QImage(path)
            if not bypass_cache and not img.isNull():
                with self._lock:
                    if len(self._cache) > 64:
                        self._cache.clear()
                    self._cache[cache_key] = img
        else:
            img = QImage()

        if img.isNull():
            img = QImage(640, 400, QImage.Format_RGB32)
            img.fill(0xFF0D1119)
        if requested_size.isValid() and requested_size.width() > 0 and requested_size.height() > 0:
            img = img.scaled(requested_size, Qt.KeepAspectRatioByExpanding, Qt.SmoothTransformation)
        return img
