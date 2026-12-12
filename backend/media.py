"""Shared media resolution and video-frame extraction helpers for Boot Studio."""

from __future__ import annotations

import hashlib
import logging
import os
import shutil
import subprocess
from typing import Any

from .config import DEFAULT_AVATAR, DEFAULT_WALLPAPER, is_video_path, resolve_image_path

log = logging.getLogger("boot_studio.media")


def extract_video_frame(
    video_path: str,
    dst_path: str,
    scale_width: int | None = None,
    quality: int = 2,
    timeout: int = 15,
) -> bool:
    """Extracts a representative frame from a video wallpaper using ffmpeg."""
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg or not os.path.isfile(video_path):
        return False

    cmd = [ffmpeg, "-y", "-ss", "1.5", "-i", video_path, "-frames:v", "1"]
    if scale_width is not None and scale_width > 0:
        cmd.extend(["-vf", f"scale={scale_width}:-2"])
    cmd.extend(["-q:v", str(max(1, min(10, quality))), dst_path])

    os.makedirs(os.path.dirname(dst_path), mode=0o755, exist_ok=True)
    try:
        proc = subprocess.run(cmd, capture_output=True, timeout=timeout, check=False)
        return proc.returncode == 0 and os.path.isfile(dst_path)
    except (OSError, subprocess.TimeoutExpired) as exc:
        log.warning("ffmpeg frame extraction failed for %s: %s", video_path, exc)
        return False


def cached_video_frame(
    video_path: str,
    cache_dir: str,
    scale_width: int | None = None,
    quality: int = 2,
    fallback: str = DEFAULT_WALLPAPER,
) -> str:
    """Returns a cached still frame for a video file, extracting on cache miss."""
    if not video_path or not os.path.isfile(video_path):
        return fallback
    if not is_video_path(video_path):
        return video_path

    os.makedirs(cache_dir, mode=0o755, exist_ok=True)
    sig_input = f"{os.path.abspath(video_path)}:{os.path.getmtime(video_path)}:{scale_width or 0}"
    sig = hashlib.sha256(sig_input.encode("utf-8")).hexdigest()[:16]
    frame_jpg = os.path.join(cache_dir, f"{sig}.jpg")
    if os.path.isfile(frame_jpg):
        return frame_jpg
    if extract_video_frame(video_path, frame_jpg, scale_width=scale_width, quality=quality):
        return frame_jpg
    return fallback


def resolve_grub_wallpaper(cfg: dict[str, Any], allow_video: bool = True) -> str:
    """Resolves GRUB wallpaper path respecting wallpaperMode ('same' | 'default' | 'custom')."""
    g = cfg.get("grub") or {}
    s = cfg.get("sddm") or {}
    mode = str(g.get("wallpaperMode", "same"))
    if mode == "custom":
        return resolve_image_path(g.get("customWallpaperPath"), DEFAULT_WALLPAPER, allow_video=allow_video)
    if mode == "default":
        return DEFAULT_WALLPAPER
    return resolve_image_path(s.get("wallpaperPath"), DEFAULT_WALLPAPER, allow_video=allow_video)


def resolve_config_media_path(
    cfg: dict[str, Any],
    kind: str,
    video_cache_dir: str | None = None,
) -> str:
    """Single source of truth for SDDM, GRUB, and avatar media paths in GUI and builders."""
    if kind == "sddm-wallpaper":
        return resolve_image_path((cfg.get("sddm") or {}).get("wallpaperPath"), DEFAULT_WALLPAPER, allow_video=True)
    if kind == "sddm-wallpaper-still":
        raw = resolve_image_path((cfg.get("sddm") or {}).get("wallpaperPath"), DEFAULT_WALLPAPER, allow_video=True)
        if is_video_path(raw) and video_cache_dir:
            return cached_video_frame(raw, video_cache_dir, fallback=DEFAULT_WALLPAPER)
        return raw
    if kind == "grub-wallpaper":
        return resolve_grub_wallpaper(cfg, allow_video=True)
    if kind == "grub-wallpaper-still":
        raw = resolve_grub_wallpaper(cfg, allow_video=True)
        if is_video_path(raw) and video_cache_dir:
            return cached_video_frame(raw, video_cache_dir, fallback=DEFAULT_WALLPAPER)
        return raw
    if kind == "avatar":
        return resolve_image_path((cfg.get("sddm") or {}).get("avatarPath"), DEFAULT_AVATAR)
    return ""
