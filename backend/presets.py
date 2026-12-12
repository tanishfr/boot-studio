"""Declarative built-in and user preset loader for Boot Studio."""

from __future__ import annotations

import copy
import json
import logging
import os
import re
from typing import Any

from .config import (
    DEFAULT_CONFIG,
    DEFAULT_WALLPAPER,
    REPO_ROOT,
    atomic_write_json,
    deep_merge,
    is_video_path,
    normalize_preset_id,
    resolve_image_path,
    state_dir,
    user_presets_path,
    validate_config,
)
from .media import cached_video_frame

log = logging.getLogger("boot_studio.presets")

BUILTIN_PRESETS_JSON = os.path.join(REPO_ROOT, "assets/presets.json")


def _preset_thumbs_dir() -> str:
    return os.path.join(state_dir(), "preset-thumbs")


def _normalize_preset_entry(raw: dict[str, Any], builtin: bool) -> dict[str, Any] | None:
    if not isinstance(raw, dict):
        return None
    pid = str(raw.get("id") or "").strip()
    if not pid:
        return None

    merged_cfg = validate_config(
        {
            "activePreset": pid,
            "sddm": raw.get("sddm") if isinstance(raw.get("sddm"), dict) else {},
            "grub": raw.get("grub") if isinstance(raw.get("grub"), dict) else {},
        }
    )
    entry: dict[str, Any] = {
        "id": pid,
        "name": str(raw.get("name") or pid).strip()[:48] or pid,
        "category": str(raw.get("category") or ("Classic" if builtin else "Custom")).strip()[:28] or "Custom",
        "tagline": str(raw.get("tagline") or "").strip()[:120],
        "builtin": builtin,
        "previewWallpaper": str(raw.get("previewWallpaper") or "").strip(),
        "sddm": merged_cfg["sddm"],
        "grub": merged_cfg["grub"],
    }
    return entry


def load_builtin_presets() -> list[dict[str, Any]]:
    if not os.path.isfile(BUILTIN_PRESETS_JSON):
        log.warning("Built-in presets file not found: %s", BUILTIN_PRESETS_JSON)
        return []
    try:
        with open(BUILTIN_PRESETS_JSON, "r", encoding="utf-8") as f:
            data = json.load(f)
    except Exception as exc:
        log.warning("Failed to parse %s: %s", BUILTIN_PRESETS_JSON, exc)
        return []

    raw_list = data.get("presets", []) if isinstance(data, dict) else (data if isinstance(data, list) else [])
    out: list[dict[str, Any]] = []
    for item in raw_list:
        norm = _normalize_preset_entry(item, builtin=True)
        if norm:
            out.append(norm)
    return out


BUILTIN_PRESETS: list[dict[str, Any]] = load_builtin_presets()


def load_user_presets(path: str | None = None) -> list[dict[str, Any]]:
    target = path or user_presets_path()
    if not os.path.isfile(target):
        return []
    try:
        with open(target, "r", encoding="utf-8") as f:
            data = json.load(f)
        items = data.get("presets") if isinstance(data, dict) else data
        if not isinstance(items, list):
            return []
        out: list[dict[str, Any]] = []
        for raw in items:
            norm = _normalize_preset_entry(raw, builtin=False)
            if norm:
                out.append(norm)
        return out
    except Exception as exc:
        log.warning("Failed to load user presets from %s: %s", target, exc)
        return []


def save_user_presets_list(presets: list[dict[str, Any]], path: str | None = None) -> None:
    target = path or user_presets_path()
    atomic_write_json(target, {"presets": presets})


def ensure_preset_thumb(preset: dict[str, Any]) -> str:
    wp_raw = (preset.get("sddm") or {}).get("wallpaperPath") or preset.get("previewWallpaper") or ""
    resolved = resolve_image_path(wp_raw, DEFAULT_WALLPAPER, allow_video=True)
    if not resolved:
        return DEFAULT_WALLPAPER
    if not is_video_path(resolved):
        return resolved
    return cached_video_frame(resolved, _preset_thumbs_dir(), scale_width=640, quality=3, fallback=DEFAULT_WALLPAPER)


def list_all_presets() -> list[dict[str, Any]]:
    merged: list[dict[str, Any]] = []
    seen_ids: set[str] = set()
    builtins = load_builtin_presets()
    raw_all = copy.deepcopy(builtins) + copy.deepcopy(load_user_presets())
    for p in raw_all:
        pid = str(p.get("id", "")).strip()
        if not pid or pid in seen_ids:
            continue
        seen_ids.add(pid)
        s = p.get("sddm") or {}
        g = p.get("grub") or {}
        wp_raw = s.get("wallpaperPath") or p.get("previewWallpaper") or ""
        wp_resolved = resolve_image_path(wp_raw, "", allow_video=True)
        has_video = is_video_path(wp_resolved)
        p["builtin"] = bool(p.get("builtin", False))
        p["hasVideo"] = has_video
        p["layoutMode"] = str(s.get("layoutMode", "macos_center"))
        p["clockStyle"] = str(s.get("clockStyle", "stacked_sans"))
        p["inputStyle"] = str(s.get("inputStyle", "capsule"))
        p["glassMode"] = str(s.get("glassMode", "dark"))
        p["accentColor"] = str(s.get("accentColor", g.get("accentColor", "#98c4ff")))
        p["cardTint"] = str(s.get("cardTint", "#141820"))
        p["thumbPath"] = ensure_preset_thumb(p)
        p["mediaFound"] = bool(wp_resolved) or (not wp_raw)
        merged.append(p)
    return merged


def apply_preset_to_config(preset_id: str, current_cfg: dict[str, Any]) -> dict[str, Any] | None:
    norm_id = normalize_preset_id(preset_id)
    presets = list_all_presets()
    target = next((p for p in presets if p.get("id") == preset_id or p.get("id") == norm_id), None)
    if not target:
        return None

    out = copy.deepcopy(current_cfg)
    resolved_id = str(target["id"])
    out["activePreset"] = resolved_id

    cur_sddm = out.get("sddm") or {}
    preserve_sddm = {
        "cursorTheme": cur_sddm.get("cursorTheme", DEFAULT_CONFIG["sddm"]["cursorTheme"]),
        "enableHiDPI": cur_sddm.get("enableHiDPI", DEFAULT_CONFIG["sddm"]["enableHiDPI"]),
        "numlock": cur_sddm.get("numlock", DEFAULT_CONFIG["sddm"]["numlock"]),
        "avatarPath": cur_sddm.get("avatarPath", ""),
        "useCustomAvatar": cur_sddm.get("useCustomAvatar", True),
    }
    out["sddm"] = deep_merge(copy.deepcopy(DEFAULT_CONFIG["sddm"]), target.get("sddm") or {})
    out["sddm"].update(preserve_sddm)

    cur_grub = out.get("grub") or {}
    preserve_grub = {
        "timeout": cur_grub.get("timeout", DEFAULT_CONFIG["grub"]["timeout"]),
        "timeoutStyle": cur_grub.get("timeoutStyle", DEFAULT_CONFIG["grub"]["timeoutStyle"]),
        "gfxMode": cur_grub.get("gfxMode", DEFAULT_CONFIG["grub"]["gfxMode"]),
        "osProber": cur_grub.get("osProber", DEFAULT_CONFIG["grub"]["osProber"]),
        "rememberLastEntry": cur_grub.get("rememberLastEntry", DEFAULT_CONFIG["grub"]["rememberLastEntry"]),
        "menuAutoHide": cur_grub.get("menuAutoHide", DEFAULT_CONFIG["grub"]["menuAutoHide"]),
    }
    out["grub"] = deep_merge(copy.deepcopy(DEFAULT_CONFIG["grub"]), target.get("grub") or {})
    out["grub"].update(preserve_grub)
    return validate_config(out)


def save_user_preset(
    name: str,
    category: str,
    tagline: str,
    cfg: dict[str, Any],
    preset_id: str | None = None,
) -> dict[str, Any]:
    clean_name = name.strip()[:48] or "Custom Preset"
    slug = preset_id or re.sub(r"[^a-z0-9]+", "-", clean_name.lower()).strip("-") or "custom-preset"
    builtin_ids = {p["id"] for p in load_builtin_presets()}
    if slug in builtin_ids or slug == "macos-frosted":
        slug = f"{slug}-custom"

    existing = [p for p in load_user_presets() if p.get("id") != slug]
    validated = validate_config(cfg)
    entry = {
        "id": slug,
        "name": clean_name,
        "category": category.strip()[:28] or "Custom",
        "tagline": tagline.strip()[:120] or "Saved Boot Studio snapshot",
        "builtin": False,
        "sddm": copy.deepcopy(validated["sddm"]),
        "grub": copy.deepcopy(validated["grub"]),
    }
    existing.append(entry)
    save_user_presets_list(existing)
    return entry


def delete_user_preset(preset_id: str) -> bool:
    current = load_user_presets()
    filtered = [p for p in current if p.get("id") != preset_id]
    if len(filtered) == len(current):
        return False
    save_user_presets_list(filtered)
    return True
