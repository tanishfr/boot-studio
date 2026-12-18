"""Portable multi-style GRUB2 theme builder and composite preview renderer."""

from __future__ import annotations

import logging
import os
import re
import shutil
import subprocess
from typing import Any

from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

from .config import (
    DEFAULT_CONFIG,
    DEFAULT_WALLPAPER,
    REPO_ROOT,
    VALID_GLASS_MODES,
    VALID_GRUB_LAYOUTS,
    VALID_GRUB_SELECTIONS,
    atomic_write_text,
    clamp_float,
    clamp_int,
    normalize_choice,
    sanitize_hex,
    sanitize_single_line,
    state_dir,
)
from .distro import detect_grub_env, detect_primary_resolution, detect_unicode_pf2, resolve_font_file
from .media import cached_video_frame, resolve_grub_wallpaper

log = logging.getLogger("boot_studio.grub")

BUNDLED_ICONS_DIR = os.path.join(REPO_ROOT, "assets/grub-icons")


def grub_state_dir() -> str:
    return os.path.join(state_dir(), "grub")


def grub_staged_theme_dir() -> str:
    return os.path.join(grub_state_dir(), "boot-studio")


def grub_preview_png() -> str:
    return os.path.join(grub_state_dir(), "preview.png")


def grub_video_cache_dir() -> str:
    return os.path.join(grub_state_dir(), "video-frames")


GRUB_STATE_DIR = grub_state_dir()
GRUB_STAGED_THEME_DIR = grub_staged_theme_dir()
GRUB_PREVIEW_PNG = grub_preview_png()
GRUB_VIDEO_CACHE_DIR = grub_video_cache_dir()


def resolve_grub_render_size(cfg: dict[str, Any]) -> tuple[int, int]:
    """Determines native target WxH from gfxMode config or active DRM output."""
    gfx = str((cfg.get("grub") or {}).get("gfxMode", "auto")).strip()
    if gfx and gfx.lower() != "auto":
        for token in gfx.split(","):
            tok = token.strip().lower()
            m = re.fullmatch(r"(\d{3,4})x(\d{3,4})", tok)
            if m:
                w, h = int(m.group(1)), int(m.group(2))
                if 800 <= w <= 3840 and 600 <= h <= 2400:
                    return w, h
    w, h = detect_primary_resolution()
    return max(800, min(3840, w)), max(600, min(2400, h))


def hex_to_rgb(hex_str: str) -> tuple[int, int, int]:
    h = sanitize_hex(hex_str, "#98c4ff").lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def sanitize_label(val: str | None, default: str, max_len: int = 120) -> str:
    clean = sanitize_single_line(val, default, max_len=max_len)
    return clean.replace("\\", "").replace('"', "'")


def _resolve_grub_still_image(wp_raw: str) -> str:
    return cached_video_frame(wp_raw, grub_video_cache_dir(), scale_width=None, quality=2, fallback=DEFAULT_WALLPAPER)


def normalize_grub_cfg(cfg: dict[str, Any]) -> dict[str, Any]:
    raw = dict(cfg.get("grub") or {})
    dg = DEFAULT_CONFIG["grub"]

    wp = resolve_grub_wallpaper(cfg, allow_video=True)
    wp_still = _resolve_grub_still_image(wp)

    layout_style = normalize_choice(raw.get("layoutStyle"), VALID_GRUB_LAYOUTS, dg["layoutStyle"])
    glass_mode = normalize_choice(raw.get("glassMode"), VALID_GLASS_MODES, dg["glassMode"])
    sel_style = normalize_choice(raw.get("selectionStyle"), VALID_GRUB_SELECTIONS, dg["selectionStyle"])

    default_tint = "#f2f5fb" if glass_mode == "light" else "#121720"
    render_w, render_h = resolve_grub_render_size(cfg)
    scale = min(render_w / 2560.0, render_h / 1600.0)

    raw_title_sz = clamp_int(raw.get("titleSize"), 20, 72, dg["titleSize"])
    raw_item_fsz = clamp_int(raw.get("itemFontSize"), 16, 40, dg["itemFontSize"])
    raw_item_h = clamp_int(raw.get("itemHeight"), 40, 96, dg["itemHeight"])
    raw_item_sp = clamp_int(raw.get("itemSpacing"), 2, 28, dg["itemSpacing"])
    raw_icon_sz = clamp_int(raw.get("iconSize"), 24, 64, dg["iconSize"])
    raw_radius = clamp_int(raw.get("cardRadius"), 0, 48, dg["cardRadius"])

    scaled_icon_sz = clamp_int(round(raw_icon_sz * scale), 18, 64, 40)
    scaled_item_fsz = clamp_int(round(raw_item_fsz * scale), 12, 40, 26)
    scaled_item_h = clamp_int(round(raw_item_h * scale), 28, 96, 64)
    scaled_item_h = max(scaled_item_h, scaled_icon_sz + 6, scaled_item_fsz + 10)

    raw_preset = sanitize_single_line(raw.get("presetTheme"), "boot-studio", 64) or "boot-studio"
    if raw_preset == "macos-frosted":
        raw_preset = "boot-studio"

    return {
        "presetTheme": raw_preset,
        "layoutStyle": layout_style,
        "glassMode": glass_mode,
        "renderW": render_w,
        "renderH": render_h,
        "renderScale": scale,
        "showTitle": bool(raw.get("showTitle", True)),
        "titleText": sanitize_label(raw.get("titleText", dg["titleText"]), dg["titleText"], 64),
        "titleFont": sanitize_single_line(raw.get("titleFont"), dg["titleFont"], 64) or dg["titleFont"],
        "titleSize": clamp_int(round(raw_title_sz * scale), 16, 72, 40),
        "titleColor": sanitize_hex(raw.get("titleColor"), dg["titleColor"]),
        "showTimeoutLabel": bool(raw.get("showTimeoutLabel", True)),
        "timeoutText": sanitize_label(raw.get("timeoutText", dg["timeoutText"]), dg["timeoutText"], 90) or dg["timeoutText"],
        "showHintBar": bool(raw.get("showHintBar", True)),
        "hintText": sanitize_label(raw.get("hintText", dg["hintText"]), dg["hintText"], 110),
        "hintFontSize": clamp_int(round(20 * scale), 12, 24, 20),
        "wallpaperPath": wp_still,
        "backgroundBlur": clamp_int(round(clamp_int(raw.get("backgroundBlur"), 0, 32, 4) * scale), 0, 32, 4),
        "backgroundDim": clamp_float(raw.get("backgroundDim"), 0.0, 0.85, 0.34),
        "showCard": bool(raw.get("showCard", True)),
        "cardBlur": clamp_int(round(clamp_int(raw.get("cardBlur"), 0, 80, 34) * scale), 0, 80, 34),
        "cardOpacity": clamp_float(raw.get("cardOpacity"), 0.05, 0.95, 0.60),
        "cardTint": sanitize_hex(raw.get("cardTint"), default_tint),
        "cardRadius": clamp_int(round(raw_radius * scale), 0, 48, 28),
        "cardWidthPct": clamp_int(raw.get("cardWidthPct"), 34, 78, 50),
        "cardHeightPct": clamp_int(raw.get("cardHeightPct"), 18, 62, 35),
        "cardTopPct": clamp_int(raw.get("cardTopPct"), 6, 68, 31),
        "cardShadow": bool(raw.get("cardShadow", True)),
        "borderColor": sanitize_hex(raw.get("borderColor"), "#ffffff"),
        "borderOpacity": clamp_float(raw.get("borderOpacity"), 0.0, 0.90, 0.22),
        "hudBrackets": bool(raw.get("hudBrackets", False)),
        "scanlines": bool(raw.get("scanlines", False)),
        "accentColor": sanitize_hex(raw.get("accentColor"), "#98c4ff"),
        "selectionStyle": sel_style,
        "showAccentBar": bool(raw.get("showAccentBar", True)),
        "itemColor": sanitize_hex(raw.get("itemColor"), "#b8c4d8"),
        "selectedItemColor": sanitize_hex(raw.get("selectedItemColor"), "#ffffff"),
        "itemFont": sanitize_single_line(raw.get("itemFont"), dg["itemFont"], 64) or dg["itemFont"],
        "itemFontSize": scaled_item_fsz,
        "itemHeight": scaled_item_h,
        "itemSpacing": clamp_int(round(raw_item_sp * scale), 2, 28, 10),
        "iconSize": scaled_icon_sz,
        "itemPadding": clamp_int(round(14 * scale), 6, 18, 14),
        "cardSlice": clamp_int(round(40 * scale), 16, 44, 40),
        "showIcons": bool(raw.get("showIcons", True)),
        "showScrollbar": bool(raw.get("showScrollbar", True)),
        "timeout": clamp_int(raw.get("timeout"), 0, 60, 5),
    }


def geometry_for(g: dict[str, Any]) -> tuple[int, int, int, int, int, int, int, int, int]:
    W, H = g["renderW"], g["renderH"]
    scale = g["renderScale"]
    style = g["layoutStyle"]
    wpct = g["cardWidthPct"]
    if style == "split_left":
        left_pct = 6
    elif style == "split_right":
        left_pct = max(6, 100 - wpct - 6)
    else:
        left_pct = (100 - wpct) // 2

    cx = int(round(W * (left_pct / 100.0)))
    cw = int(round(W * (wpct / 100.0)))
    cy = int(round(H * (g["cardTopPct"] / 100.0)))
    ch = int(round(H * (g["cardHeightPct"] / 100.0)))
    hint_w = min(W - max(40, int(round(80 * scale))), max(420, int(round(900 * (W / 2560.0)))))
    hint_h = max(32, int(round(52 * scale)))
    hint_x = (W - hint_w) // 2
    hint_y = int(round(H * (0.785 if style == "ephemeris_band" else 0.903)))
    return left_pct, cx, cy, cw, ch, hint_x, hint_y, hint_w, hint_h


def _compute_title_top_pct(g: dict[str, Any]) -> int:
    """Compute top percentage for the GRUB title label without overlapping top rails."""
    H = g["renderH"]
    top_pct = g["cardTopPct"]
    if g["layoutStyle"] == "ephemeris_band" or top_pct < 14:
        return max(3, top_pct - max(4, round(g["titleSize"] / H * 100) + 2))
    return max(4, top_pct - max(6, round(g["titleSize"] / H * 100) + 4))


def _draw_l_brackets(
    draw: ImageDraw.ImageDraw,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    arm: int,
    col: tuple[int, int, int, int],
    width: int = 3,
) -> None:
    draw.line([(x0, y0 + arm), (x0, y0), (x0 + arm, y0)], fill=col, width=width)
    draw.line([(x1 - arm, y0), (x1, y0), (x1, y0 + arm)], fill=col, width=width)
    draw.line([(x0, y1 - arm), (x0, y1), (x0 + arm, y1)], fill=col, width=width)
    draw.line([(x1 - arm, y1), (x1, y1), (x1, y1 - arm)], fill=col, width=width)


def _draw_ephemeris_reticle(
    draw: ImageDraw.ImageDraw,
    x: int,
    y: int,
    arm: int,
    col: tuple[int, int, int, int],
    width: int = 2,
) -> None:
    """Draw a thin vernier crosshair reticle at (x, y)."""
    draw.line([(x - arm, y), (x + arm, y)], fill=col, width=width)
    draw.line([(x, y - arm), (x, y + arm)], fill=col, width=width)


def build_background(g: dict[str, Any], out_path: str) -> Image.Image:
    W, H = g["renderW"], g["renderH"]
    scale = g["renderScale"]
    _, cx, cy, cw, ch, hint_x, hint_y, hint_w, hint_h = geometry_for(g)
    style = g["layoutStyle"]
    is_light = g["glassMode"] == "light"
    radius = 2 if style in ("pixel_crt", "cyber_hud", "ephemeris_band") else g["cardRadius"]

    with Image.open(g["wallpaperPath"]) as src_im:
        fitted = ImageOps.fit(src_im.convert("RGB"), (W, H), Image.Resampling.LANCZOS)

    if g["backgroundBlur"] > 0:
        bg = fitted.filter(ImageFilter.GaussianBlur(radius=g["backgroundBlur"])).convert("RGBA")
    else:
        bg = fitted.convert("RGBA")
    dim_alpha = int(round(g["backgroundDim"] * 255))
    if dim_alpha > 0:
        dim_rgb = (242, 246, 252) if is_light else (8, 10, 16)
        bg = Image.alpha_composite(bg, Image.new("RGBA", (W, H), (*dim_rgb, dim_alpha)))

    if g["scanlines"]:
        scan = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        sdraw = ImageDraw.Draw(scan)
        for yy in range(0, H, 4):
            sdraw.line([(0, yy), (W, yy)], fill=(0, 0, 0, 56), width=1)
        bg = Image.alpha_composite(bg, scan)

    tr, tg, tb = hex_to_rgb(g["cardTint"])
    ar, ag, ab = hex_to_rgb(g["accentColor"])

    if g["cardBlur"] > 0:
        blur_src = fitted.filter(ImageFilter.GaussianBlur(radius=g["cardBlur"])).convert("RGBA")
    else:
        blur_src = fitted.convert("RGBA")
    glass_layer = Image.alpha_composite(blur_src, Image.new("RGBA", (W, H), (tr, tg, tb, int(round(g["cardOpacity"] * 255)))))

    if g["showCard"]:
        if style == "pixel_crt":
            off = max(6, int(round(12 * scale)))
            shadow_canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            ImageDraw.Draw(shadow_canvas).rectangle([cx + off, cy + off, cx + cw + off, cy + ch + off], fill=(0, 0, 0, 200))
            bg = Image.alpha_composite(bg, shadow_canvas)
        elif g["cardShadow"]:
            shadow_canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            ImageDraw.Draw(shadow_canvas).rounded_rectangle(
                [cx - 4, cy + 8, cx + cw + 4, cy + ch + 14],
                radius=radius + 4,
                fill=(0, 0, 0, 65 if is_light else 145),
            )
            bg = Image.alpha_composite(bg, shadow_canvas.filter(ImageFilter.GaussianBlur(radius=max(12, int(round(28 * scale))))))

        glass_crop = glass_layer.crop((cx, cy, cx + cw, cy + ch))
        if style != "pixel_crt":
            sheen = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            sh_draw = ImageDraw.Draw(sheen)
            max_sheen = 55 if is_light else 20
            sheen_h = min(max(40, int(round(180 * scale))), ch)
            for y in range(sheen_h):
                alpha = int(max_sheen * (1.0 - y / float(sheen_h)))
                if alpha > 0:
                    sh_draw.line([(0, y), (cw - 1, y)], fill=(255, 255, 255, alpha))
            glass_crop = Image.alpha_composite(glass_crop, sheen)

        card_mask = Image.new("L", (cw, ch), 0)
        ImageDraw.Draw(card_mask).rounded_rectangle([0, 0, cw - 1, ch - 1], radius=radius, fill=255)
        bg.paste(glass_crop, (cx, cy), card_mask)

    if style == "ephemeris_band":
        eph_overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        edraw = ImageDraw.Draw(eph_overlay)
        margin_x = max(24, int(round(56 * scale)))
        top_rule_y = max(14, int(round(H * 0.024)))
        low_rule_y = int(round(H * 0.745))
        line_col = (ar, ag, ab, 90)
        tick_col = (28, 36, 48, 72) if is_light else (232, 237, 245, 72)
        reticle_col = (ar, ag, ab, 210)
        line_w = max(1, int(round(scale)))
        edraw.line([(margin_x, top_rule_y), (W - margin_x, top_rule_y)], fill=line_col, width=line_w)
        edraw.line([(margin_x, low_rule_y), (W - margin_x, low_rule_y)], fill=line_col, width=line_w)
        step = max(24, int(round(48 * scale)))
        for idx, tx in enumerate(range(margin_x, W - margin_x + 1, step)):
            tick_h = max(4, int(round((10 if idx % 4 == 0 else 5) * scale)))
            edraw.line([(tx, top_rule_y), (tx, top_rule_y + tick_h)], fill=tick_col, width=1)
            edraw.line([(tx, low_rule_y - tick_h), (tx, low_rule_y)], fill=tick_col, width=1)
        arm = max(6, int(round(10 * scale)))
        reticle_w = max(1, int(round(2 * scale)))
        if g["showCard"]:
            pts = ((cx, cy), (cx + cw, cy), (cx, cy + ch), (cx + cw, cy + ch))
        else:
            pts = (
                (margin_x, top_rule_y),
                (W - margin_x, top_rule_y),
                (margin_x, low_rule_y),
                (W - margin_x, low_rule_y),
            )
        for rx, ry in pts:
            _draw_ephemeris_reticle(edraw, rx, ry, arm, reticle_col, width=reticle_w)
        bg = Image.alpha_composite(bg, eph_overlay)

    if g["hudBrackets"]:
        hud_overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        hdraw = ImageDraw.Draw(hud_overlay)
        m = max(18, int(round(36 * scale)))
        arm_outer = max(20, int(round(44 * scale)))
        arm_inner = max(14, int(round(28 * scale)))
        _draw_l_brackets(hdraw, m, m, W - m - 1, H - m - 1, arm_outer, (ar, ag, ab, 215), width=max(2, int(round(4 * scale))))
        if g["showCard"]:
            _draw_l_brackets(
                hdraw,
                max(8, cx - 10),
                max(8, cy - 10),
                cx + cw + 10,
                cy + ch + 10,
                arm_inner,
                (ar, ag, ab, 235),
                width=max(2, int(round(3 * scale))),
            )
        bg = Image.alpha_composite(bg, hud_overlay)

    if g["showHintBar"] and g["hintText"]:
        hint_crop = glass_layer.crop((hint_x, hint_y, hint_x + hint_w, hint_y + hint_h))
        hint_border = Image.new("RGBA", (hint_w, hint_h), (0, 0, 0, 0))
        hr = 4 if style in ("pixel_crt", "cyber_hud", "ephemeris_band") else hint_h // 2
        ImageDraw.Draw(hint_border).rounded_rectangle(
            [0, 0, hint_w - 1, hint_h - 1],
            radius=hr,
            fill=(255, 255, 255, 90) if is_light else (10, 14, 22, 46),
            outline=(30, 40, 56, 55) if is_light else (255, 255, 255, 44),
            width=1,
        )
        hint_crop = Image.alpha_composite(hint_crop, hint_border)
        hint_mask = Image.new("L", (hint_w, hint_h), 0)
        ImageDraw.Draw(hint_mask).rounded_rectangle([0, 0, hint_w - 1, hint_h - 1], radius=hr, fill=255)
        bg.paste(hint_crop, (hint_x, hint_y), hint_mask)

    bg.convert("RGB").save(out_path, format="JPEG", quality=95, subsampling=0)
    return bg


def save_9slice(img: Image.Image, slice_px: int, out_dir: str, prefix: str) -> None:
    w, h = img.size
    s = slice_px
    regions = {
        "nw": (0, 0, s, s),
        "n": (s, 0, w - s, s),
        "ne": (w - s, 0, w, s),
        "w": (0, s, s, h - s),
        "c": (s, s, w - s, h - s),
        "e": (w - s, s, w, h - s),
        "sw": (0, h - s, s, h),
        "s": (s, h - s, w - s, h),
        "se": (w - s, h - s, w, h),
    }
    for suffix, box in regions.items():
        img.crop(box).save(os.path.join(out_dir, f"{prefix}_{suffix}.png"), format="PNG")


def save_horizontal_3slice(img: Image.Image, slice_px: int, out_dir: str, prefix: str) -> None:
    """Save 3-slice horizontal box assets (w, c, e) so GRUB2 adds zero top/bottom row pad."""
    w, h = img.size
    s = max(1, min(slice_px, (w - 2) // 2))
    regions = {
        "w": (0, 0, s, h),
        "c": (s, 0, w - s, h),
        "e": (w - s, 0, w, h),
    }
    for suffix, box in regions.items():
        img.crop(box).save(os.path.join(out_dir, f"{prefix}_{suffix}.png"), format="PNG")
    for stale in ("n", "s", "nw", "ne", "sw", "se"):
        p = os.path.join(out_dir, f"{prefix}_{stale}.png")
        if os.path.isfile(p):
            os.remove(p)


def _draw_selection_pill(width: int, height: int, g: dict[str, Any]) -> Image.Image:
    ar, ag, ab = hex_to_rgb(g["accentColor"])
    is_light = g["glassMode"] == "light"
    style_layout = g["layoutStyle"]
    pill = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    pdraw = ImageDraw.Draw(pill)
    style = g["selectionStyle"]

    if style == "solid_accent":
        f_col, o_col = (ar, ag, ab, 200), (ar, ag, ab, 240)
    elif style == "glass_neutral":
        f_col = (0, 0, 0, 26) if is_light else (255, 255, 255, 36)
        o_col = (0, 0, 0, 72) if is_light else (255, 255, 255, 92)
    elif style == "outline_glow":
        f_col, o_col = (ar, ag, ab, 28), (ar, ag, ab, 230)
    else:
        f_col = (ar, ag, ab, 56 if is_light else 48)
        o_col = (ar, ag, ab, 145)

    r = 2 if style_layout in ("pixel_crt", "cyber_hud", "ephemeris_band") else min(18, max(8, height // 4))
    pdraw.rounded_rectangle([0, 0, width - 1, height - 1], radius=r, fill=f_col, outline=o_col, width=2)
    if g["showAccentBar"]:
        bar_pad = max(14, min(18, height // 3))
        if height - 2 * bar_pad >= 10:
            bar_col = (255, 255, 255, 230) if style == "solid_accent" else (ar, ag, ab, 240)
            pdraw.rounded_rectangle([6, bar_pad, 10, height - 1 - bar_pad], radius=2, fill=bar_col)
    return pill


def build_chrome_slices(g: dict[str, Any], out_dir: str) -> None:
    br, bg_c, bb = hex_to_rgb(g["borderColor"])
    tr, tg, tb = hex_to_rgb(g["cardTint"])
    border_a = int(round(g["borderOpacity"] * 255))
    radius = 2 if g["layoutStyle"] in ("pixel_crt", "cyber_hud", "ephemeris_band") else g["cardRadius"]

    card_img = Image.new("RGBA", (180, 180), (0, 0, 0, 0))
    if g["showCard"]:
        ImageDraw.Draw(card_img).rounded_rectangle(
            [0, 0, 179, 179],
            radius=radius,
            fill=(tr, tg, tb, 36),
            outline=(br, bg_c, bb, border_a),
            width=2 if border_a > 0 else 0,
        )
    save_9slice(card_img, g["cardSlice"], out_dir, "menu")

    sel_h = g["itemHeight"]
    sel_img = _draw_selection_pill(220, sel_h, g)
    slice_px = min(18, sel_h // 3)
    save_horizontal_3slice(sel_img, slice_px, out_dir, "select")

    for suffix in ("nw", "n", "ne", "w", "c", "e", "sw", "s", "se"):
        stale_term = os.path.join(out_dir, f"terminal_box_{suffix}.png")
        if os.path.isfile(stale_term):
            os.remove(stale_term)

    sb_w, sb_h = 6, 36
    sb_img = Image.new("RGBA", (sb_w, sb_h), (0, 0, 0, 0))
    sb_col = (30, 40, 56, 110) if g["glassMode"] == "light" else (255, 255, 255, 95)
    ImageDraw.Draw(sb_img).rounded_rectangle([0, 0, sb_w - 1, sb_h - 1], radius=3, fill=sb_col)
    sb_img.crop((0, 0, sb_w, 6)).save(os.path.join(out_dir, "scrollbar_thumb_n.png"))
    sb_img.crop((0, 6, sb_w, sb_h - 6)).save(os.path.join(out_dir, "scrollbar_thumb_c.png"))
    sb_img.crop((0, sb_h - 6, sb_w, sb_h)).save(os.path.join(out_dir, "scrollbar_thumb_s.png"))


def compile_pf2(mkfont_bin: str, font_path: str, size: int, out_pf2: str) -> str:
    res = subprocess.run(
        [mkfont_bin, "-v", "-s", str(size), "-o", out_pf2, font_path],
        check=True,
        capture_output=True,
        text=True,
        timeout=15,
    )
    for line in res.stdout.splitlines():
        if line.startswith("Font name:"):
            return line.split(":", 1)[1].strip()
    return f"Unknown {size}"


def build_fonts(g: dict[str, Any], out_dir: str) -> tuple[dict[str, str], dict[str, str]]:
    env = detect_grub_env()
    title_src = resolve_font_file(g["titleFont"], "Medium")
    item_src = resolve_font_file(g["itemFont"], "Medium")
    hint_src = resolve_font_file("Space Grotesk", "Medium")
    mono_src = resolve_font_file("Adwaita Mono", "Regular", monospace=True)

    fallback_pf2_name = "Unknown Regular 16"
    mkfont_path = shutil.which(env.mkfont_bin)
    if not mkfont_path:
        uni = detect_unicode_pf2()
        if uni:
            shutil.copy2(uni, os.path.join(out_dir, "unicode.pf2"))
        names = {k: fallback_pf2_name for k in ("title", "item", "hint", "mono")}
        return names, {"title": title_src, "item": item_src, "hint": hint_src}

    fallback_font = resolve_font_file("DejaVu Sans", "Regular")
    specs = [
        ("title", title_src, g["titleSize"]),
        ("item", item_src, g["itemFontSize"]),
        ("hint", hint_src, g["hintFontSize"]),
        ("mono", mono_src, g["hintFontSize"]),
    ]
    names: dict[str, str] = {}
    for key, src_path, sz in specs:
        dst_pf2 = os.path.join(out_dir, f"{key}.pf2")
        try:
            names[key] = compile_pf2(mkfont_path, src_path, sz, dst_pf2)
        except (OSError, subprocess.SubprocessError) as exc:
            log.warning("grub-mkfont failed for %s (%s); retrying with %s", key, exc, fallback_font)
            try:
                names[key] = compile_pf2(mkfont_path, fallback_font, sz, dst_pf2)
            except (OSError, subprocess.SubprocessError):
                names[key] = fallback_pf2_name
    return names, {"title": title_src, "item": item_src, "hint": hint_src}


def _adapt_icon_for_light(ic: Image.Image) -> Image.Image:
    """Darkens near-white monochrome icon glyphs so they stay crisp on daylight cards."""
    rgba = ic.convert("RGBA")
    px = rgba.load()
    w, h = rgba.size
    for y in range(h):
        for x in range(w):
            r, g_c, b, a = px[x, y]
            if a == 0:
                continue
            if max(r, g_c, b) - min(r, g_c, b) < 28 and r > 140:
                factor = 1.0 - (r - 140) / 115.0 * 0.78
                px[x, y] = (int(34 + 60 * factor), int(42 + 65 * factor), int(58 + 75 * factor), a)
    return rgba


def copy_icons(out_dir: str, is_light: bool = False) -> None:
    dst = os.path.join(out_dir, "icons")
    shutil.rmtree(dst, ignore_errors=True)
    if not os.path.isdir(BUNDLED_ICONS_DIR):
        return
    if not is_light:
        shutil.copytree(BUNDLED_ICONS_DIR, dst)
        return
    os.makedirs(dst, mode=0o755, exist_ok=True)
    for fn in os.listdir(BUNDLED_ICONS_DIR):
        sp = os.path.join(BUNDLED_ICONS_DIR, fn)
        dp = os.path.join(dst, fn)
        if os.path.isfile(sp) and fn.lower().endswith(".png"):
            with Image.open(sp) as src_ic:
                _adapt_icon_for_light(src_ic).save(dp, format="PNG")
        elif os.path.isfile(sp):
            shutil.copy2(sp, dp)


def build_theme_txt(g: dict[str, Any], fonts: dict[str, str]) -> str:
    left_pct, _, _, _, _, _, _, _, _ = geometry_for(g)
    width_pct = g["cardWidthPct"]
    top_pct = g["cardTopPct"]
    height_pct = g["cardHeightPct"]
    title_top_pct = _compute_title_top_pct(g)
    timeout_max = 74 if g["layoutStyle"] == "ephemeris_band" else 87
    timeout_top_pct = min(timeout_max, top_pct + height_pct + 3)
    icon_w = g["iconSize"] if g["showIcons"] else 0
    icon_space = 22 if g["showIcons"] else 0

    is_light = g["glassMode"] == "light"
    timeout_col = "#2d3748" if is_light else "#b4c3da"
    hint_col = "#1c2432" if is_light else "#d2ddef"

    lines = [
        "# Boot Studio — Multi-Style GRUB2 Theme",
        "",
        'title-text: ""',
        'desktop-image: "background.jpg"',
        f'desktop-color: "{"#eef2f8" if is_light else "#090b0f"}"',
        "",
        f'terminal-font: "{fonts["mono"]}"',
        "",
    ]
    if g["showTitle"] and g["titleText"]:
        lines.extend([
            "+ label {",
            f"  top = {title_top_pct}%",
            f"  left = {left_pct}%",
            f"  width = {width_pct}%",
            '  align = "center"',
            f'  text = "{g["titleText"]}"',
            f'  color = "{g["titleColor"]}"',
            f'  font = "{fonts["title"]}"',
            "}",
            "",
        ])

    lines.extend([
        "+ boot_menu {",
        f"  left = {left_pct}%",
        f"  top = {top_pct}%",
        f"  width = {width_pct}%",
        f"  height = {height_pct}%",
        '  menu_pixmap_style = "menu_*.png"',
        f'  item_font = "{fonts["item"]}"',
        f'  item_color = "{g["itemColor"]}"',
        f'  selected_item_color = "{g["selectedItemColor"]}"',
        f"  icon_width = {icon_w}",
        f"  icon_height = {icon_w}",
        f"  item_icon_space = {icon_space}",
        f"  item_height = {g['itemHeight']}",
        f"  item_padding = {g['itemPadding']}",
        f"  item_spacing = {g['itemSpacing']}",
        '  selected_item_pixmap_style = "select_*.png"',
        f"  scrollbar = {'true' if g['showScrollbar'] else 'false'}",
        "  scrollbar_width = 6",
        '  scrollbar_thumb = "scrollbar_thumb_*.png"',
        "}",
        "",
    ])

    if g["showTimeoutLabel"] and g["timeoutText"]:
        lines.extend([
            "+ label {",
            f"  top = {timeout_top_pct}%",
            f"  left = {left_pct}%",
            f"  width = {width_pct}%",
            '  align = "center"',
            '  id = "__timeout__"',
            f'  text = "{g["timeoutText"]}"',
            f'  color = "{timeout_col}"',
            f'  font = "{fonts["hint"]}"',
            "}",
            "",
        ])

    if g["showHintBar"] and g["hintText"]:
        hint_top_pct = "79%" if g["layoutStyle"] == "ephemeris_band" else "91%"
        lines.extend([
            "+ label {",
            f"  top = {hint_top_pct}",
            "  left = 18%",
            "  width = 64%",
            '  align = "center"',
            f'  text = "{g["hintText"]}"',
            f'  color = "{hint_col}"',
            f'  font = "{fonts["hint"]}"',
            "}",
            "",
        ])

    return "\n".join(lines)


def _load_pil_font(path: str, size: int) -> ImageFont.ImageFont | ImageFont.FreeTypeFont:
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.load_default()


def _detect_os_preview_entry(icons_dir: str | None = None, os_release_path: str = "/etc/os-release") -> tuple[str, str]:
    """Selects a distro-appropriate GRUB preview icon filename and display label."""
    distro_id = ""
    id_like = ""
    try:
        with open(os_release_path, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                line = line.strip()
                if line.startswith("ID="):
                    distro_id = line.split("=", 1)[1].strip().strip('"').lower()
                elif line.startswith("ID_LIKE="):
                    id_like = line.split("=", 1)[1].strip().strip('"').lower()
    except OSError:
        pass

    icon_aliases = {
        "arch": "arch.png",
        "archlinux": "arch.png",
        "pop": "pop-os.png",
        "opensuse-tumbleweed": "opensuse.png",
        "opensuse-leap": "opensuse.png",
        "opensuse": "opensuse.png",
        "manjaro": "manjaro.png",
        "endeavouros": "endeavouros.png",
        "linuxmint": "linuxmint.png",
        "nixos": "nixos.png",
        "fedora": "fedora.png",
        "debian": "debian.png",
        "ubuntu": "ubuntu.png",
        "gentoo": "gentoo.png",
        "void": "void.png",
        "kali": "kali.png",
        "nobara": "nobara.png",
        "elementary": "elementary.png",
        "zorin": "zorin.png",
        "solus": "solus.png",
        "mageia": "mageia.png",
        "artix": "artix.png",
        "alpine": "AlpineLinux.png",
    }
    search_dir = icons_dir if icons_dir and os.path.isdir(icons_dir) else BUNDLED_ICONS_DIR
    candidates: list[str] = []
    for tok in [distro_id, *id_like.split()]:
        if tok in icon_aliases:
            candidates.append(icon_aliases[tok])
        if tok:
            candidates.append(f"{tok}.png")
    candidates.append("linux.png")

    chosen = "linux.png"
    for fn in candidates:
        if os.path.isfile(os.path.join(search_dir, fn)):
            chosen = fn
            break
    return chosen, "Linux (Latest Kernel)"


def render_frosted_preview(bg_rgba: Image.Image, g: dict[str, Any], font_srcs: dict[str, str], out_dir: str, preview_path: str) -> None:
    W, H = g["renderW"], g["renderH"]
    scale = g["renderScale"]
    _, cx, cy, cw, ch, _, hint_y, _, hint_h = geometry_for(g)
    comp = bg_rgba.copy()
    is_light = g["glassMode"] == "light"
    radius = 2 if g["layoutStyle"] in ("pixel_crt", "cyber_hud", "ephemeris_band") else g["cardRadius"]

    if g["showCard"]:
        br, bg_c, bb = hex_to_rgb(g["borderColor"])
        tr, tg, tb = hex_to_rgb(g["cardTint"])
        border_a = int(round(g["borderOpacity"] * 255))
        menu_overlay = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        ImageDraw.Draw(menu_overlay).rounded_rectangle(
            [0, 0, cw - 1, ch - 1],
            radius=radius,
            fill=(tr, tg, tb, 36),
            outline=(br, bg_c, bb, border_a),
            width=2 if border_a > 0 else 0,
        )
        comp.alpha_composite(menu_overlay, (cx, cy))

    draw = ImageDraw.Draw(comp)
    f_title = _load_pil_font(font_srcs["title"], g["titleSize"])
    f_item = _load_pil_font(font_srcs["item"], g["itemFontSize"])
    f_hint = _load_pil_font(font_srcs["hint"], g["hintFontSize"])

    center_x = cx + cw // 2
    title_top_pct = _compute_title_top_pct(g)
    if g["showTitle"] and g["titleText"]:
        tr_c, tg_c, tb_c = hex_to_rgb(g["titleColor"])
        draw.text(
            (center_x, int(H * (title_top_pct / 100.0)) + g["titleSize"] // 2),
            g["titleText"],
            font=f_title,
            fill=(tr_c, tg_c, tb_c, 255),
            anchor="mm",
        )

    primary_icon, primary_label = _detect_os_preview_entry(os.path.join(out_dir, "icons"))
    entries = [
        (primary_icon, primary_label, True),
        ("linux.png", "Linux (Fallback Initramfs)", False),
        ("windows.png", "Windows Boot Manager", False),
        ("efi.png", "UEFI Firmware Settings", False),
    ]
    border_pad, item_pad = g["cardSlice"], g["itemPadding"]
    inner_x = cx + border_pad + item_pad
    inner_w = max(160, cw - 2 * (border_pad + item_pad))
    cur_y = cy + border_pad + item_pad
    ir, ig, ib = hex_to_rgb(g["itemColor"])
    sr, sg, sb = hex_to_rgb(g["selectedItemColor"])
    ih = g["itemHeight"]

    for icon_fn, label, selected in entries:
        if cur_y + ih > cy + ch - border_pad:
            break
        if selected:
            pill = _draw_selection_pill(inner_w, ih, g)
            comp.alpha_composite(pill, (inner_x, cur_y))
            draw = ImageDraw.Draw(comp)

        text_x = inner_x + max(10, int(round(18 * scale)))
        if g["showIcons"]:
            isz = g["iconSize"]
            icon_path = os.path.join(out_dir, "icons", icon_fn)
            if os.path.isfile(icon_path):
                with Image.open(icon_path) as raw_ic:
                    ic = raw_ic.convert("RGBA").resize((isz, isz), Image.Resampling.LANCZOS)
                comp.alpha_composite(ic, (inner_x + max(10, int(round(18 * scale))), cur_y + (ih - isz) // 2))
                draw = ImageDraw.Draw(comp)
            text_x += isz + max(12, int(round(22 * scale)))

        txt_col = (sr, sg, sb, 255) if selected else (ir, ig, ib, 255)
        draw.text((text_x, cur_y + ih // 2), label, font=f_item, fill=txt_col, anchor="lm")
        cur_y += ih + g["itemSpacing"]

    timeout_max = 74 if g["layoutStyle"] == "ephemeris_band" else 87
    timeout_top_pct = min(timeout_max, g["cardTopPct"] + g["cardHeightPct"] + 3)
    timeout_fill = (45, 55, 72, 255) if is_light else (180, 195, 218, 255)
    hint_fill = (28, 36, 50, 255) if is_light else (210, 221, 239, 255)
    if g["showTimeoutLabel"] and g["timeoutText"]:
        txt = g["timeoutText"].replace("%d", str(g["timeout"]))
        draw.text(
            (center_x, int(H * (timeout_top_pct / 100.0)) + max(8, int(round(14 * scale)))),
            txt,
            font=f_hint,
            fill=timeout_fill,
            anchor="mm",
        )

    if g["showHintBar"] and g["hintText"]:
        draw.text((W // 2, hint_y + hint_h // 2), g["hintText"], font=f_hint, fill=hint_fill, anchor="mm")

    os.makedirs(os.path.dirname(preview_path), exist_ok=True)
    if W <= 3840:
        comp.convert("RGB").save(preview_path, format="PNG")
    else:
        prev_h = max(600, int(round(3840 * H / float(W))))
        comp.convert("RGB").resize((3840, prev_h), Image.Resampling.LANCZOS).save(preview_path, format="PNG")


def render_builtin_preview(preset_name: str, cfg: dict[str, Any], preview_path: str) -> bool:
    W, H = resolve_grub_render_size(cfg)
    scale = min(W / 2560.0, H / 1600.0)
    env = detect_grub_env()
    theme_dir = env.builtin_themes.get(preset_name.lower())
    if not theme_dir or not os.path.isdir(theme_dir):
        return False
    bg_file = None
    for cand in ("background.jpg", "background.png"):
        p = os.path.join(theme_dir, cand)
        if os.path.isfile(p):
            bg_file = p
            break
    if not bg_file:
        return False

    with Image.open(bg_file) as raw_bg:
        bg = ImageOps.fit(raw_bg.convert("RGB"), (W, H), Image.Resampling.LANCZOS).convert("RGBA")
    draw = ImageDraw.Draw(bg)
    is_vimix = preset_name.lower() == "vimix"
    left_x = int(W * (0.06 if is_vimix else 0.30))
    top_y = int(H * (0.28 if is_vimix else 0.30))
    menu_w = int(W * 0.40)
    ih = max(24, int(round((80 if is_vimix else 38) * scale)))
    spacing = max(4, int(round((20 if is_vimix else 10) * scale)))
    isz = max(18, int(round((64 if is_vimix else 32) * scale)))
    icon_space = max(10, int(round((32 if is_vimix else 20) * scale)))
    pad = max(4, int(round((12 if is_vimix else 5) * scale)))
    font_path = resolve_font_file("DejaVu Sans", "Regular")
    f_item = _load_pil_font(font_path, max(12, int(round((30 if is_vimix else 20) * scale))))
    f_sub = _load_pil_font(font_path, max(11, int(round((22 if is_vimix else 18) * scale))))
    item_col = (17, 17, 17, 255) if is_vimix else (204, 204, 204, 255)
    sel_col = (0, 0, 0, 255) if is_vimix else (255, 255, 255, 255)

    primary_icon, primary_label = _detect_os_preview_entry(os.path.join(theme_dir, "icons"))
    entries = [
        (primary_icon, primary_label, True),
        ("linux.png", "Linux (Fallback Initramfs)", False),
        ("windows.png", "Windows Boot Manager", False),
        ("efi.png", "UEFI Firmware Settings", False),
    ]
    sel_w_p, sel_c_p, sel_e_p = [os.path.join(theme_dir, n) for n in ("select_w.png", "select_c.png", "select_e.png")]
    cur_y = top_y + pad
    inner_w = menu_w - 2 * pad
    for icon_fn, label, selected in entries:
        if selected and all(os.path.isfile(p) for p in (sel_w_p, sel_c_p, sel_e_p)):
            with Image.open(sel_w_p) as sw, Image.open(sel_c_p) as sc, Image.open(sel_e_p) as se:
                sw_r = sw.convert("RGBA").resize((max(4, int(round(sw.width * scale))), ih), Image.Resampling.LANCZOS)
                se_r = se.convert("RGBA").resize((max(4, int(round(se.width * scale))), ih), Image.Resampling.LANCZOS)
                cw = max(1, inner_w - sw_r.width - se_r.width)
                sc_r = sc.convert("RGBA").resize((cw, ih), Image.Resampling.BILINEAR)
            bg.alpha_composite(sw_r, (left_x + pad, cur_y))
            bg.alpha_composite(sc_r, (left_x + pad + sw_r.width, cur_y))
            bg.alpha_composite(se_r, (left_x + pad + sw_r.width + cw, cur_y))
            draw = ImageDraw.Draw(bg)

        ic_path = os.path.join(theme_dir, "icons", icon_fn)
        if os.path.isfile(ic_path):
            with Image.open(ic_path) as raw_ic:
                ic = raw_ic.convert("RGBA").resize((isz, isz), Image.Resampling.LANCZOS)
            bg.alpha_composite(ic, (left_x + pad + 8, cur_y + (ih - isz) // 2))
            draw = ImageDraw.Draw(bg)

        draw.text(
            (left_x + pad + 8 + isz + icon_space, cur_y + ih // 2),
            label,
            font=f_item,
            fill=sel_col if selected else item_col,
            anchor="lm",
        )
        cur_y += ih + spacing

    info_path = os.path.join(theme_dir, "info.png")
    if not is_vimix and os.path.isfile(info_path):
        with Image.open(info_path) as raw_info:
            info_im = raw_info.convert("RGBA")
        if scale < 0.99:
            info_w = max(40, int(round(info_im.width * scale)))
            info_h = max(14, int(round(info_im.height * scale)))
            info_im = info_im.resize((info_w, info_h), Image.Resampling.LANCZOS)
        bg.alpha_composite(info_im, ((W - info_im.width) // 2, H - max(28, int(round(60 * scale)))))
        draw = ImageDraw.Draw(bg)

    t_sec = clamp_int((cfg.get("grub") or {}).get("timeout", 5), 0, 60, 5)
    t_txt = f"Booting in {t_sec} seconds"
    if is_vimix:
        draw.text((left_x, int(H * 0.90)), t_txt, font=f_sub, fill=(68, 68, 68, 255), anchor="lm")
    else:
        draw.text((W // 2, int(H * 0.82)), t_txt, font=f_sub, fill=(204, 204, 204, 255), anchor="mm")

    os.makedirs(os.path.dirname(preview_path), exist_ok=True)
    if W <= 3840:
        bg.convert("RGB").save(preview_path, format="PNG")
    else:
        prev_h = max(600, int(round(3840 * H / float(W))))
        bg.convert("RGB").resize((3840, prev_h), Image.Resampling.LANCZOS).save(preview_path, format="PNG")
    return True


def _default_preview_entries(icons_dir: str) -> list[dict[str, str]]:
    primary_icon, primary_label = _detect_os_preview_entry(icons_dir)
    return [
        {"label": primary_label, "icon": primary_icon},
        {"label": "Linux (Fallback Initramfs)", "icon": "linux.png"},
        {"label": "Windows Boot Manager", "icon": "windows.png"},
        {"label": "UEFI Firmware Settings", "icon": "efi.png"},
    ]


def build_preview_scene_data(cfg: dict[str, Any]) -> dict[str, Any]:
    """Return layout metrics and entries so the interactive fullscreen preview matches GRUB2 1:1."""
    g = normalize_grub_cfg(cfg)
    W, H = g["renderW"], g["renderH"]
    scale = g["renderScale"]
    preset = g["presetTheme"]

    if preset != "boot-studio":
        env = detect_grub_env()
        theme_dir = env.builtin_themes.get(preset.lower(), "")
        is_vimix = preset.lower() == "vimix"
        left_x = int(W * (0.06 if is_vimix else 0.30))
        top_y = int(H * (0.28 if is_vimix else 0.30))
        menu_w = int(W * 0.40)
        menu_h = int(H * (0.60 if is_vimix else 0.40))
        ih = max(24, int(round((80 if is_vimix else 38) * scale)))
        spacing = max(4, int(round((20 if is_vimix else 10) * scale)))
        isz = max(18, int(round((64 if is_vimix else 32) * scale)))
        pad = max(4, int(round((12 if is_vimix else 5) * scale)))
        icons_dir = os.path.join(theme_dir, "icons") if theme_dir else BUNDLED_ICONS_DIR
        t_sec = clamp_int((cfg.get("grub") or {}).get("timeout", 5), 0, 60, 5)
        return {
            "isBuiltin": True,
            "preset": preset.lower(),
            "isVimix": is_vimix,
            "renderW": W,
            "renderH": H,
            "renderScale": scale,
            "cx": left_x,
            "cy": top_y,
            "cw": menu_w,
            "ch": menu_h,
            "cardRadius": 0,
            "showCard": False,
            "cardTint": "#000000",
            "borderColor": "#ffffff",
            "borderOpacity": 0.0,
            "cardSlice": 0,
            "itemPadding": pad,
            "showTitle": False,
            "titleText": "",
            "titleColor": "#eef3fb",
            "titleFont": "DejaVu Sans",
            "titleSize": 24,
            "titleY": 0,
            "selectionStyle": "glass_neutral",
            "accentColor": "#98c4ff",
            "showAccentBar": False,
            "itemColor": "#111111" if is_vimix else "#cccccc",
            "selectedItemColor": "#000000" if is_vimix else "#ffffff",
            "itemFont": "DejaVu Sans",
            "itemFontSize": max(12, int(round((30 if is_vimix else 20) * scale))),
            "itemHeight": ih,
            "itemSpacing": spacing,
            "iconSize": isz,
            "iconSpace": max(10, int(round((32 if is_vimix else 20) * scale))),
            "showIcons": True,
            "showScrollbar": False,
            "glassMode": "light" if is_vimix else "dark",
            "showTimeoutLabel": True,
            "timeoutText": "Booting in %d seconds",
            "timeout": t_sec,
            "timeoutX": left_x if is_vimix else 0,
            "timeoutW": menu_w if is_vimix else W,
            "timeoutCentered": not is_vimix,
            "timeoutY": int(H * (0.90 if is_vimix else 0.82)),
            "timeoutColor": "#444444" if is_vimix else "#cccccc",
            "hintFontSize": max(11, int(round((22 if is_vimix else 18) * scale))),
            "showHintBar": False,
            "hintText": "",
            "hintX": 0,
            "hintY": 0,
            "hintW": 0,
            "hintH": 0,
            "entries": _default_preview_entries(icons_dir),
        }

    _, cx, cy, cw, ch, hint_x, hint_y, hint_w, hint_h = geometry_for(g)
    title_top_pct = _compute_title_top_pct(g)
    timeout_max = 74 if g["layoutStyle"] == "ephemeris_band" else 87
    timeout_top_pct = min(timeout_max, g["cardTopPct"] + g["cardHeightPct"] + 3)
    is_light = g["glassMode"] == "light"
    staged_icons = os.path.join(grub_staged_theme_dir(), "icons")
    entries = _default_preview_entries(staged_icons if os.path.isdir(staged_icons) else BUNDLED_ICONS_DIR)
    radius = 2 if g["layoutStyle"] in ("pixel_crt", "cyber_hud", "ephemeris_band") else g["cardRadius"]

    return {
        "isBuiltin": False,
        "preset": "boot-studio",
        "isVimix": False,
        "renderW": W,
        "renderH": H,
        "renderScale": scale,
        "cx": cx,
        "cy": cy,
        "cw": cw,
        "ch": ch,
        "cardRadius": radius,
        "showCard": g["showCard"],
        "cardTint": g["cardTint"],
        "borderColor": g["borderColor"],
        "borderOpacity": g["borderOpacity"],
        "cardSlice": g["cardSlice"],
        "itemPadding": g["itemPadding"],
        "showTitle": g["showTitle"],
        "titleText": g["titleText"],
        "titleColor": g["titleColor"],
        "titleFont": g["titleFont"],
        "titleSize": g["titleSize"],
        "titleY": int(H * (title_top_pct / 100.0)),
        "selectionStyle": g["selectionStyle"],
        "accentColor": g["accentColor"],
        "showAccentBar": g["showAccentBar"],
        "itemColor": g["itemColor"],
        "selectedItemColor": g["selectedItemColor"],
        "itemFont": g["itemFont"],
        "itemFontSize": g["itemFontSize"],
        "itemHeight": g["itemHeight"],
        "itemSpacing": g["itemSpacing"],
        "iconSize": g["iconSize"],
        "iconSpace": max(12, int(round(22 * scale))),
        "showIcons": g["showIcons"],
        "showScrollbar": g["showScrollbar"],
        "glassMode": g["glassMode"],
        "showTimeoutLabel": g["showTimeoutLabel"],
        "timeoutText": g["timeoutText"],
        "timeout": g["timeout"],
        "timeoutX": cx,
        "timeoutW": cw,
        "timeoutCentered": True,
        "timeoutY": int(H * (timeout_top_pct / 100.0)) + max(8, int(round(14 * scale))),
        "timeoutColor": "#2d3748" if is_light else "#b4c3da",
        "hintColor": "#1c2432" if is_light else "#d2ddef",
        "hintFontSize": g["hintFontSize"],
        "showHintBar": g["showHintBar"],
        "hintText": g["hintText"],
        "hintX": hint_x,
        "hintY": hint_y,
        "hintW": hint_w,
        "hintH": hint_h,
        "entries": entries,
    }


def build_and_stage_grub(cfg: dict[str, Any], with_preview: bool = False) -> str:
    os.makedirs(grub_state_dir(), mode=0o755, exist_ok=True)
    g = normalize_grub_cfg(cfg)
    staged_dir = grub_staged_theme_dir()
    preview_png = grub_preview_png()

    if g["presetTheme"] != "boot-studio":
        if with_preview:
            if not render_builtin_preview(g["presetTheme"], cfg, preview_png):
                raise RuntimeError(f"Built-in GRUB theme '{g['presetTheme']}' cannot be rendered for preview.")
            return preview_png
        return staged_dir

    os.makedirs(staged_dir, mode=0o755, exist_ok=True)
    bg_rgba = build_background(g, os.path.join(staged_dir, "background.jpg"))
    build_chrome_slices(g, staged_dir)
    font_names, font_srcs = build_fonts(g, staged_dir)
    copy_icons(staged_dir, is_light=(g["glassMode"] == "light"))
    atomic_write_text(os.path.join(staged_dir, "theme.txt"), build_theme_txt(g, font_names))

    if with_preview:
        render_frosted_preview(bg_rgba, g, font_srcs, staged_dir, preview_png)
        return preview_png
    return staged_dir
