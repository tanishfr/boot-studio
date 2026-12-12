"""Portable XDG configuration storage, schema validation, and defaults for Boot Studio."""

from __future__ import annotations

import copy
import json
import logging
import os
import re
import shutil
import tempfile
from pathlib import Path
from typing import Any

log = logging.getLogger("boot_studio.config")

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WALLPAPERS_DIR = os.path.join(REPO_ROOT, "assets/wallpapers")
DEFAULT_WALLPAPER = os.path.join(WALLPAPERS_DIR, "frosted-aurora.jpg")
DEFAULT_AVATAR = os.path.join(REPO_ROOT, "assets/avatars/default-avatar.png")

LEGACY_CONFIG_DIRNAME = "frosted-boot-studio"
CONFIG_DIRNAME = "boot-studio"

IMAGE_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp"}
VIDEO_EXTS = {".mp4", ".webm", ".mov", ".mkv", ".m4v"}
MEDIA_EXTS = IMAGE_EXTS | VIDEO_EXTS

VALID_LAYOUT_MODES = {
    "macos_center",
    "split_left",
    "split_right",
    "qylock_corner",
    "minimal_zen",
    "cyber_hud",
    "pixel_retro",
    "brutalist_card",
    "material_bento",
    "manga_editorial",
    "corners_quad",
    "terminal_osc",
    "ephemeris_band",
}
VALID_CLOCK_STYLES = {
    "stacked_sans",
    "vertical_hero",
    "editorial_giant",
    "cyber_telemetry",
    "retro_crt",
    "minimal_line",
    "pixel_stacked_duo",
    "orbital_ring",
    "tape_reel",
    "terminal_prompt",
    "ephemeris_chart",
}
VALID_INPUT_STYLES = {
    "capsule",
    "underline",
    "cyber_bracket",
    "retro_bevel",
    "stacked_astronaut",
    "minimal_bar",
    "brutalist_keycap",
    "terminal_line",
}
VALID_AVATAR_STYLES = {"circle", "square_badge", "inline_chip", "hidden"}
VALID_POWER_STYLES = {"macos_pills", "minimal_text", "cyber_tabs", "retro_keys"}
VALID_GLASS_MODES = {"dark", "light"}
VALID_NUMLOCK = {"on", "off", "none"}

VALID_GRUB_LAYOUTS = {
    "frosted_glass",
    "split_left",
    "split_right",
    "cyber_hud",
    "pixel_crt",
    "minimal_floating",
    "ephemeris_band",
}
VALID_GRUB_SELECTIONS = {"glass_accent", "solid_accent", "glass_neutral", "outline_glow"}
VALID_TIMEOUT_STYLES = {"menu", "countdown", "hidden"}
VALID_WALLPAPER_MODES = {"same", "custom", "default"}
VALID_STUDIO_APPEARANCES = {"oled", "slate", "daylight", "editorial", "terminal"}

CURSOR_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}$")
GFXMODE_RE = re.compile(r"^[0-9a-zA-Z,x_]{1,64}$")


def config_dir() -> str:
    base = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    return os.path.join(base, CONFIG_DIRNAME)


def legacy_config_dir() -> str:
    base = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    return os.path.join(base, LEGACY_CONFIG_DIRNAME)


def state_dir() -> str:
    base = os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state")
    return os.path.join(base, CONFIG_DIRNAME)


def legacy_state_dir() -> str:
    base = os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state")
    return os.path.join(base, LEGACY_CONFIG_DIRNAME)


def config_path() -> str:
    return os.path.join(config_dir(), "settings.json")


def user_presets_path() -> str:
    return os.path.join(config_dir(), "presets.json")


def applied_state_path() -> str:
    return os.path.join(state_dir(), "applied_state.json")


# Module-level path snapshots retained for convenience callers
CONFIG_DIR = config_dir()
LEGACY_CONFIG_DIR = legacy_config_dir()
CONFIG_PATH = config_path()
USER_PRESETS_PATH = user_presets_path()
STATE_DIR = state_dir()
LEGACY_STATE_DIR = legacy_state_dir()


def is_video_path(path_str: str | None) -> bool:
    if not path_str:
        return False
    return os.path.splitext(str(path_str).strip())[1].lower() in VIDEO_EXTS


DEFAULT_CONFIG: dict[str, Any] = {
    "activePreset": "frosted-dark",
    "sddm": {
        "activeTheme": "boot-studio",
        "layoutMode": "macos_center",
        "clockStyle": "stacked_sans",
        "inputStyle": "capsule",
        "avatarStyle": "circle",
        "powerStyle": "macos_pills",
        "glassMode": "dark",
        "wallpaperPath": "",
        "videoSpeed": 1.0,
        "backgroundBlur": 0.28,
        "backgroundDim": 0.35,
        "useCustomAvatar": True,
        "avatarPath": "",
        "showAvatar": True,
        "showUserName": True,
        "greetingText": "",
        "headerTagText": "",
        "fontFamily": "Readex Pro",
        "clockFontFamily": "Space Grotesk",
        "clockSize": 84,
        "clock24h": False,
        "showClock": True,
        "showDate": True,
        "showSeconds": False,
        "accentColor": "#98c4ff",
        "cardTint": "#141820",
        "textColor": "#f4f7fc",
        "borderColor": "#ffffff",
        "borderOpacity": 0.14,
        "borderWidth": 1,
        "cardWidth": 350,
        "cardRadius": 28,
        "cardBlur": 0.95,
        "cardOpacity": 0.56,
        "showCard": True,
        "hudBrackets": False,
        "scanlines": False,
        "matrixRain": False,
        "oscilloscope": False,
        "hardShadow": False,
        "useShapePasswordChars": True,
        "showSessionSelector": True,
        "showPowerButtons": True,
        "showKeyboardLayout": True,
        "showCapsLock": True,
        "cursorTheme": "default",
        "enableHiDPI": True,
        "numlock": "on",
    },
    "grub": {
        "presetTheme": "boot-studio",
        "layoutStyle": "frosted_glass",
        "glassMode": "dark",
        "showTitle": True,
        "titleText": "Boot Manager",
        "titleFont": "Space Grotesk",
        "titleSize": 40,
        "titleColor": "#eef3fb",
        "showTimeoutLabel": True,
        "timeoutText": "Starting selected system in %d s",
        "showHintBar": True,
        "hintText": "↑↓  Select    •    Enter  Boot    •    E  Edit    •    C  Console",
        "wallpaperMode": "same",
        "customWallpaperPath": "",
        "backgroundBlur": 4,
        "backgroundDim": 0.34,
        "showCard": True,
        "cardBlur": 34,
        "cardOpacity": 0.60,
        "cardTint": "#121720",
        "cardRadius": 28,
        "cardWidthPct": 50,
        "cardHeightPct": 35,
        "cardTopPct": 31,
        "cardShadow": True,
        "borderColor": "#ffffff",
        "borderOpacity": 0.22,
        "hudBrackets": False,
        "scanlines": False,
        "accentColor": "#98c4ff",
        "selectionStyle": "glass_accent",
        "showAccentBar": True,
        "itemColor": "#b8c4d8",
        "selectedItemColor": "#ffffff",
        "itemFont": "Readex Pro",
        "itemFontSize": 26,
        "itemHeight": 64,
        "itemSpacing": 10,
        "iconSize": 40,
        "showIcons": True,
        "showScrollbar": True,
        "timeout": 5,
        "timeoutStyle": "menu",
        "gfxMode": "auto",
        "rememberLastEntry": False,
        "osProber": True,
        "menuAutoHide": False,
    },
    "hardware": {
        "installBrightnessDaemon": True,
        "enforceWaylandNumLock": True,
    },
    "studio": {
        "appearance": "oled",
        "accent": "#cfd6e3",
        "uiScale": 1.0,
    },
}


def sanitize_hex(val: Any, default: str) -> str:
    if not val:
        return default
    s = str(val).strip()
    if not s.startswith("#"):
        s = "#" + s
    return s.lower() if re.fullmatch(r"#[0-9a-fA-F]{6}", s) else default


def sanitize_single_line(val: Any, default: str, max_len: int = 120) -> str:
    if val is None:
        return default
    return str(val).replace("\r", " ").replace("\n", " ").strip()[:max_len]


def clamp_int(val: Any, lo: int, hi: int, default: int) -> int:
    try:
        if isinstance(val, bool):
            return default
        return max(lo, min(hi, int(round(float(val)))))
    except (TypeError, ValueError):
        return default


def clamp_float(val: Any, lo: float, hi: float, default: float) -> float:
    try:
        if isinstance(val, bool):
            return default
        num = float(val)
        if num != num:  # NaN guard
            return default
        return max(lo, min(hi, num))
    except (TypeError, ValueError):
        return default


def normalize_choice(val: Any, valid: set[str], default: str) -> str:
    s = str(val or "").strip()
    return s if s in valid else default


def normalize_preset_id(preset_id: Any) -> str:
    pid = str(preset_id or "").strip()
    if pid in ("", "macos-frosted"):
        return "frosted-dark"
    return pid


def sanitize_cursor_theme(val: Any, default: str = "default") -> str:
    s = str(val or "").strip()
    if not s or s.lower() == "default":
        return "default" if s.lower() == "default" else ""
    return s if CURSOR_RE.fullmatch(s) else default


def deep_merge(base: dict[str, Any], override: Any) -> dict[str, Any]:
    out = copy.deepcopy(base)
    if not isinstance(override, dict):
        return out
    for k, v in override.items():
        if k not in out:
            continue
        if isinstance(out[k], dict):
            if isinstance(v, dict):
                out[k] = deep_merge(out[k], v)
        elif not isinstance(v, dict):
            out[k] = v
    return out


def validate_config(raw: Any) -> dict[str, Any]:
    """Merges arbitrary parsed config data with defaults and enforces bounds/types."""
    data = deep_merge(DEFAULT_CONFIG, raw if isinstance(raw, dict) else {})
    data["activePreset"] = normalize_preset_id(data.get("activePreset"))

    ds = DEFAULT_CONFIG["sddm"]
    s = data["sddm"]
    s["activeTheme"] = "boot-studio"
    s["layoutMode"] = normalize_choice(s.get("layoutMode"), VALID_LAYOUT_MODES, ds["layoutMode"])
    s["clockStyle"] = normalize_choice(s.get("clockStyle"), VALID_CLOCK_STYLES, ds["clockStyle"])
    s["inputStyle"] = normalize_choice(s.get("inputStyle"), VALID_INPUT_STYLES, ds["inputStyle"])
    s["avatarStyle"] = normalize_choice(s.get("avatarStyle"), VALID_AVATAR_STYLES, ds["avatarStyle"])
    s["powerStyle"] = normalize_choice(s.get("powerStyle"), VALID_POWER_STYLES, ds["powerStyle"])
    s["glassMode"] = normalize_choice(s.get("glassMode"), VALID_GLASS_MODES, ds["glassMode"])
    s["wallpaperPath"] = sanitize_single_line(s.get("wallpaperPath"), "", 512)
    s["videoSpeed"] = clamp_float(s.get("videoSpeed"), 0.25, 2.5, ds["videoSpeed"])
    s["backgroundBlur"] = clamp_float(s.get("backgroundBlur"), 0.0, 1.0, ds["backgroundBlur"])
    s["backgroundDim"] = clamp_float(s.get("backgroundDim"), 0.0, 0.85, ds["backgroundDim"])
    s["useCustomAvatar"] = bool(s.get("useCustomAvatar", True))
    s["avatarPath"] = sanitize_single_line(s.get("avatarPath"), "", 512)
    s["showAvatar"] = bool(s.get("showAvatar", True))
    s["showUserName"] = bool(s.get("showUserName", True))
    s["greetingText"] = sanitize_single_line(s.get("greetingText"), "", 80)
    s["headerTagText"] = sanitize_single_line(s.get("headerTagText"), "", 80)
    s["fontFamily"] = sanitize_single_line(s.get("fontFamily"), ds["fontFamily"], 64) or ds["fontFamily"]
    s["clockFontFamily"] = sanitize_single_line(s.get("clockFontFamily"), ds["clockFontFamily"], 64) or ds["clockFontFamily"]
    s["clockSize"] = clamp_int(s.get("clockSize"), 42, 128, ds["clockSize"])
    s["clock24h"] = bool(s.get("clock24h", False))
    s["showClock"] = bool(s.get("showClock", True))
    s["showDate"] = bool(s.get("showDate", True))
    s["showSeconds"] = bool(s.get("showSeconds", False))
    s["accentColor"] = sanitize_hex(s.get("accentColor"), ds["accentColor"])
    s["cardTint"] = sanitize_hex(s.get("cardTint"), ds["cardTint"])
    s["textColor"] = sanitize_hex(s.get("textColor"), ds["textColor"])
    s["borderColor"] = sanitize_hex(s.get("borderColor"), ds["borderColor"])
    s["borderOpacity"] = clamp_float(s.get("borderOpacity"), 0.0, 1.0, ds["borderOpacity"])
    s["borderWidth"] = clamp_int(s.get("borderWidth"), 0, 4, ds["borderWidth"])
    s["cardWidth"] = clamp_int(s.get("cardWidth"), 270, 500, ds["cardWidth"])
    s["cardRadius"] = clamp_int(s.get("cardRadius"), 0, 48, ds["cardRadius"])
    s["cardBlur"] = clamp_float(s.get("cardBlur"), 0.0, 1.0, ds["cardBlur"])
    s["cardOpacity"] = clamp_float(s.get("cardOpacity"), 0.10, 0.95, ds["cardOpacity"])
    for bk in (
        "showCard", "hudBrackets", "scanlines", "matrixRain", "oscilloscope",
        "hardShadow", "useShapePasswordChars", "showSessionSelector",
        "showPowerButtons", "showKeyboardLayout", "showCapsLock", "enableHiDPI",
    ):
        s[bk] = bool(s.get(bk, ds[bk]))
    s["cursorTheme"] = sanitize_cursor_theme(s.get("cursorTheme"), ds["cursorTheme"])
    s["numlock"] = normalize_choice(s.get("numlock"), VALID_NUMLOCK, ds["numlock"])

    dg = DEFAULT_CONFIG["grub"]
    g = data["grub"]
    raw_pt = sanitize_single_line(g.get("presetTheme"), "boot-studio", 64)
    g["presetTheme"] = "boot-studio" if raw_pt in ("", "macos-frosted") else raw_pt
    g["layoutStyle"] = normalize_choice(g.get("layoutStyle"), VALID_GRUB_LAYOUTS, dg["layoutStyle"])
    g["glassMode"] = normalize_choice(g.get("glassMode"), VALID_GLASS_MODES, dg["glassMode"])
    g["showTitle"] = bool(g.get("showTitle", True))
    g["titleText"] = sanitize_single_line(g.get("titleText"), dg["titleText"], 64)
    g["titleFont"] = sanitize_single_line(g.get("titleFont"), dg["titleFont"], 64) or dg["titleFont"]
    g["titleSize"] = clamp_int(g.get("titleSize"), 20, 72, dg["titleSize"])
    g["titleColor"] = sanitize_hex(g.get("titleColor"), dg["titleColor"])
    g["showTimeoutLabel"] = bool(g.get("showTimeoutLabel", True))
    g["timeoutText"] = sanitize_single_line(g.get("timeoutText"), dg["timeoutText"], 90) or dg["timeoutText"]
    g["showHintBar"] = bool(g.get("showHintBar", True))
    g["hintText"] = sanitize_single_line(g.get("hintText"), dg["hintText"], 110)
    g["wallpaperMode"] = normalize_choice(g.get("wallpaperMode"), VALID_WALLPAPER_MODES, dg["wallpaperMode"])
    g["customWallpaperPath"] = sanitize_single_line(g.get("customWallpaperPath"), "", 512)
    g["backgroundBlur"] = clamp_int(g.get("backgroundBlur"), 0, 32, dg["backgroundBlur"])
    g["backgroundDim"] = clamp_float(g.get("backgroundDim"), 0.0, 0.85, dg["backgroundDim"])
    g["showCard"] = bool(g.get("showCard", True))
    g["cardBlur"] = clamp_int(g.get("cardBlur"), 0, 80, dg["cardBlur"])
    g["cardOpacity"] = clamp_float(g.get("cardOpacity"), 0.05, 0.95, dg["cardOpacity"])
    g["cardTint"] = sanitize_hex(g.get("cardTint"), dg["cardTint"])
    g["cardRadius"] = clamp_int(g.get("cardRadius"), 0, 48, dg["cardRadius"])
    g["cardWidthPct"] = clamp_int(g.get("cardWidthPct"), 34, 78, dg["cardWidthPct"])
    g["cardHeightPct"] = clamp_int(g.get("cardHeightPct"), 18, 62, dg["cardHeightPct"])
    g["cardTopPct"] = clamp_int(g.get("cardTopPct"), 6, 68, dg["cardTopPct"])
    g["cardShadow"] = bool(g.get("cardShadow", True))
    g["borderColor"] = sanitize_hex(g.get("borderColor"), dg["borderColor"])
    g["borderOpacity"] = clamp_float(g.get("borderOpacity"), 0.0, 0.90, dg["borderOpacity"])
    g["hudBrackets"] = bool(g.get("hudBrackets", False))
    g["scanlines"] = bool(g.get("scanlines", False))
    g["accentColor"] = sanitize_hex(g.get("accentColor"), dg["accentColor"])
    g["selectionStyle"] = normalize_choice(g.get("selectionStyle"), VALID_GRUB_SELECTIONS, dg["selectionStyle"])
    g["showAccentBar"] = bool(g.get("showAccentBar", True))
    g["itemColor"] = sanitize_hex(g.get("itemColor"), dg["itemColor"])
    g["selectedItemColor"] = sanitize_hex(g.get("selectedItemColor"), dg["selectedItemColor"])
    g["itemFont"] = sanitize_single_line(g.get("itemFont"), dg["itemFont"], 64) or dg["itemFont"]
    g["itemFontSize"] = clamp_int(g.get("itemFontSize"), 16, 40, dg["itemFontSize"])
    g["itemHeight"] = clamp_int(g.get("itemHeight"), 40, 96, dg["itemHeight"])
    g["itemSpacing"] = clamp_int(g.get("itemSpacing"), 2, 28, dg["itemSpacing"])
    g["iconSize"] = clamp_int(g.get("iconSize"), 24, 64, dg["iconSize"])
    g["showIcons"] = bool(g.get("showIcons", True))
    g["showScrollbar"] = bool(g.get("showScrollbar", True))
    g["timeout"] = clamp_int(g.get("timeout"), 0, 60, dg["timeout"])
    g["timeoutStyle"] = normalize_choice(g.get("timeoutStyle"), VALID_TIMEOUT_STYLES, dg["timeoutStyle"])
    raw_gfx = sanitize_single_line(g.get("gfxMode"), "auto", 64) or "auto"
    g["gfxMode"] = raw_gfx if GFXMODE_RE.fullmatch(raw_gfx) else "auto"
    g["rememberLastEntry"] = bool(g.get("rememberLastEntry", False))
    g["osProber"] = bool(g.get("osProber", True))
    g["menuAutoHide"] = bool(g.get("menuAutoHide", False))

    dhw = DEFAULT_CONFIG["hardware"]
    hw = data["hardware"]
    hw["installBrightnessDaemon"] = bool(hw.get("installBrightnessDaemon", dhw["installBrightnessDaemon"]))
    hw["enforceWaylandNumLock"] = bool(hw.get("enforceWaylandNumLock", dhw["enforceWaylandNumLock"]))

    dst = DEFAULT_CONFIG["studio"]
    st = data["studio"]
    st["appearance"] = normalize_choice(st.get("appearance"), VALID_STUDIO_APPEARANCES, dst["appearance"])
    st["accent"] = sanitize_hex(st.get("accent"), dst["accent"])
    st["uiScale"] = clamp_float(st.get("uiScale"), 0.85, 1.30, dst["uiScale"])

    return data


def atomic_write_text(path: str | os.PathLike[str], content: str, mode: int = 0o644) -> None:
    target = Path(path)
    target.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(prefix=f".{target.name}.", dir=str(target.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(content)
        os.chmod(tmp_name, mode)
        os.replace(tmp_name, target)
    except Exception:
        if os.path.exists(tmp_name):
            os.unlink(tmp_name)
        raise


def atomic_write_json(path: str | os.PathLike[str], payload: Any, mode: int = 0o644) -> None:
    atomic_write_text(path, json.dumps(payload, indent=2) + "\n", mode=mode)


def _migrate_legacy_xdg() -> None:
    """Migrates settings/presets once from ~/.config/frosted-boot-studio to ~/.config/boot-studio."""
    cur_cfg_dir = config_dir()
    cur_cfg_path = config_path()
    old_cfg_dir = legacy_config_dir()
    if not os.path.isfile(cur_cfg_path) and os.path.isdir(old_cfg_dir):
        os.makedirs(cur_cfg_dir, mode=0o755, exist_ok=True)
        for fn in ("settings.json", "presets.json"):
            src = os.path.join(old_cfg_dir, fn)
            dst = os.path.join(cur_cfg_dir, fn)
            if os.path.isfile(src) and not os.path.isfile(dst):
                try:
                    shutil.copy2(src, dst)
                except OSError as exc:
                    log.warning("Legacy config migration failed for %s: %s", src, exc)

    cur_state_dir = state_dir()
    cur_applied = applied_state_path()
    old_state_dir = legacy_state_dir()
    if not os.path.isfile(cur_applied) and os.path.isdir(old_state_dir):
        src_ap = os.path.join(old_state_dir, "applied_state.json")
        if os.path.isfile(src_ap):
            os.makedirs(cur_state_dir, mode=0o755, exist_ok=True)
            try:
                shutil.copy2(src_ap, cur_applied)
            except OSError as exc:
                log.warning("Legacy state migration failed for %s: %s", src_ap, exc)


def load_config(path: str | None = None) -> dict[str, Any]:
    target = path or config_path()
    if path is None or path == config_path():
        _migrate_legacy_xdg()
    if os.path.isfile(target):
        try:
            with open(target, "r", encoding="utf-8") as f:
                loaded = json.load(f)
            return validate_config(loaded)
        except Exception as exc:
            log.warning("Failed to load config %s (%s); using validated defaults.", target, exc)
    return validate_config({})


def save_config(cfg: dict[str, Any], path: str | None = None) -> dict[str, Any]:
    target = path or config_path()
    validated = validate_config(cfg)
    atomic_write_json(target, validated)
    return validated


def resolve_image_path(path_str: str | None, fallback: str, allow_video: bool = False) -> str:
    exts = MEDIA_EXTS if allow_video else IMAGE_EXTS
    if path_str:
        raw = str(path_str).strip().removeprefix("file://")
        candidates = [os.path.expanduser(raw)]
        if not os.path.isabs(candidates[0]):
            candidates.append(os.path.join(REPO_ROOT, raw))
        for p in candidates:
            if os.path.isfile(p) and os.path.splitext(p)[1].lower() in exts:
                return os.path.abspath(p)
    return fallback if (fallback and os.path.isfile(fallback)) else ""
