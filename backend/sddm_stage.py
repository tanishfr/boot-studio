"""Portable SDDM theme asset stager and live greeter preview launcher."""

from __future__ import annotations

import os
import pwd
import shutil
import subprocess
from typing import Any

from .config import (
    DEFAULT_AVATAR,
    DEFAULT_WALLPAPER,
    REPO_ROOT,
    VALID_AVATAR_STYLES,
    VALID_CLOCK_STYLES,
    VALID_GLASS_MODES,
    VALID_INPUT_STYLES,
    VALID_LAYOUT_MODES,
    VALID_POWER_STYLES,
    atomic_write_text,
    clamp_float,
    clamp_int,
    is_video_path,
    normalize_choice,
    resolve_image_path,
    sanitize_hex,
    sanitize_single_line,
    state_dir,
)
from .distro import detect_sddm_greeter_bin
from .media import extract_video_frame

SDDM_SRC_THEME = os.path.join(REPO_ROOT, "themes/sddm/boot-studio")


def sddm_state_dir() -> str:
    return os.path.join(state_dir(), "sddm")


def sddm_staged_theme_dir() -> str:
    return os.path.join(sddm_state_dir(), "boot-studio")


SDDM_STATE_DIR = sddm_state_dir()
SDDM_STAGED_THEME_DIR = sddm_staged_theme_dir()


def resolve_user_avatar(custom_path: str | None) -> str:
    resolved = resolve_image_path(custom_path, "")
    if resolved:
        return resolved
    username = pwd.getpwuid(os.getuid()).pw_name
    for cand in (
        f"/var/lib/AccountsService/icons/{username}",
        os.path.expanduser("~/.face.icon"),
        os.path.expanduser("~/.face"),
        DEFAULT_AVATAR,
    ):
        if os.path.isfile(cand):
            return cand
    return DEFAULT_AVATAR


def _prepare_video_poster(video_path: str, poster_dst: str) -> bool:
    if extract_video_frame(video_path, poster_dst, scale_width=None, quality=2):
        return True
    if os.path.isfile(DEFAULT_WALLPAPER):
        shutil.copy2(DEFAULT_WALLPAPER, poster_dst)
        return True
    return False


def stage_sddm_theme(cfg: dict[str, Any], test_mode: bool = False) -> str:
    s = dict(cfg.get("sddm") or {})
    staged_dir = sddm_staged_theme_dir()
    os.makedirs(staged_dir, mode=0o755, exist_ok=True)

    for old in os.listdir(staged_dir):
        if old.startswith("background") or old.startswith("avatar.") or old.endswith(".qml"):
            os.remove(os.path.join(staged_dir, old))

    wp = resolve_image_path(s.get("wallpaperPath"), DEFAULT_WALLPAPER, allow_video=True)
    bg_name = "background.jpg"
    poster_name = ""
    if wp and os.path.isfile(wp):
        ext = os.path.splitext(wp)[1].lower()
        bg_name = f"background{ext}"
        shutil.copy2(wp, os.path.join(staged_dir, bg_name))
        if is_video_path(wp):
            poster_name = "background_poster.jpg"
            _prepare_video_poster(wp, os.path.join(staged_dir, poster_name))

    av = resolve_user_avatar(s.get("avatarPath"))
    av_name = "avatar.png"
    if av and os.path.isfile(av):
        ext = os.path.splitext(av)[1].lower() or ".png"
        av_name = f"avatar{ext}"
        shutil.copy2(av, os.path.join(staged_dir, av_name))

    if os.path.isdir(SDDM_SRC_THEME):
        for fname in sorted(os.listdir(SDDM_SRC_THEME)):
            if fname.endswith(".qml") or fname == "metadata.desktop":
                src = os.path.join(SDDM_SRC_THEME, fname)
                if os.path.isfile(src):
                    shutil.copy2(src, os.path.join(staged_dir, fname))

    src_shapes = os.path.join(SDDM_SRC_THEME, "shapes")
    dst_shapes = os.path.join(staged_dir, "shapes")
    shutil.rmtree(dst_shapes, ignore_errors=True)
    if os.path.isdir(src_shapes):
        shutil.copytree(src_shapes, dst_shapes)

    def bstr(v: Any) -> str:
        return "true" if bool(v) else "false"
    greeting = sanitize_single_line(s.get("greetingText"), "", 80)
    header_tag = sanitize_single_line(s.get("headerTagText"), "", 80)
    font_main = sanitize_single_line(s.get("fontFamily"), "Readex Pro", 64) or "Readex Pro"
    font_clock = sanitize_single_line(s.get("clockFontFamily"), "Space Grotesk", 64) or "Space Grotesk"

    layout_mode = normalize_choice(s.get("layoutMode"), VALID_LAYOUT_MODES, "macos_center")
    clock_style = normalize_choice(s.get("clockStyle"), VALID_CLOCK_STYLES, "stacked_sans")
    input_style = normalize_choice(s.get("inputStyle"), VALID_INPUT_STYLES, "capsule")
    avatar_style = normalize_choice(s.get("avatarStyle"), VALID_AVATAR_STYLES, "circle")
    power_style = normalize_choice(s.get("powerStyle"), VALID_POWER_STYLES, "macos_pills")
    glass_mode = normalize_choice(s.get("glassMode"), VALID_GLASS_MODES, "dark")

    theme_conf = "\n".join([
        "[General]",
        f"LayoutMode={layout_mode}",
        f"ClockStyle={clock_style}",
        f"InputStyle={input_style}",
        f"AvatarStyle={avatar_style}",
        f"PowerStyle={power_style}",
        f"GlassMode={glass_mode}",
        f"Background={bg_name}",
        f"BackgroundPlaceholder={poster_name}",
        f"VideoSpeed={clamp_float(s.get('videoSpeed'), 0.25, 2.5, 1.0):.2f}",
        f"BackgroundBlur={clamp_float(s.get('backgroundBlur'), 0.0, 1.0, 0.28):.2f}",
        f"BackgroundDim={clamp_float(s.get('backgroundDim'), 0.0, 0.85, 0.35):.2f}",
        f"PreferCustomAvatar={bstr(s.get('useCustomAvatar', True))}",
        f"FallbackAvatar={av_name}",
        f"ShowAvatar={bstr(s.get('showAvatar', True))}",
        f"ShowUserName={bstr(s.get('showUserName', True))}",
        f"GreetingText={greeting}",
        f"HeaderTagText={header_tag}",
        f"FontFamily={font_main}",
        f"ClockFontFamily={font_clock}",
        f"AccentColor={sanitize_hex(s.get('accentColor'), '#98c4ff')}",
        f"CardTint={sanitize_hex(s.get('cardTint'), '#141820')}",
        f"TextColor={sanitize_hex(s.get('textColor'), '#f4f7fc')}",
        f"BorderColor={sanitize_hex(s.get('borderColor'), '#ffffff')}",
        f"BorderOpacity={clamp_float(s.get('borderOpacity'), 0.0, 1.0, 0.14):.2f}",
        f"BorderWidth={clamp_int(s.get('borderWidth'), 0, 4, 1)}",
        f"ClockSize={clamp_int(s.get('clockSize'), 42, 128, 84)}",
        f"Clock24h={bstr(s.get('clock24h', False))}",
        f"ShowClock={bstr(s.get('showClock', True))}",
        f"ShowDate={bstr(s.get('showDate', True))}",
        f"ShowSeconds={bstr(s.get('showSeconds', False))}",
        f"CardWidth={clamp_int(s.get('cardWidth'), 270, 500, 350)}",
        f"CardRadius={clamp_int(s.get('cardRadius'), 0, 48, 28)}",
        f"CardBlur={clamp_float(s.get('cardBlur'), 0.0, 1.0, 0.95):.2f}",
        f"CardOpacity={clamp_float(s.get('cardOpacity'), 0.10, 0.95, 0.56):.2f}",
        f"ShowCard={bstr(s.get('showCard', True))}",
        f"HudBrackets={bstr(s.get('hudBrackets', False))}",
        f"Scanlines={bstr(s.get('scanlines', False))}",
        f"MatrixRain={bstr(s.get('matrixRain', False))}",
        f"Oscilloscope={bstr(s.get('oscilloscope', False))}",
        f"HardShadow={bstr(s.get('hardShadow', False))}",
        f"UseShapePasswordChars={bstr(s.get('useShapePasswordChars', True))}",
        f"TestMode={bstr(test_mode)}",
        f"ShowSessionSelector={bstr(s.get('showSessionSelector', True))}",
        f"ShowPowerButtons={bstr(s.get('showPowerButtons', True))}",
        f"ShowKeyboardLayout={bstr(s.get('showKeyboardLayout', True))}",
        f"ShowCapsLock={bstr(s.get('showCapsLock', True))}",
    ]) + "\n"

    atomic_write_text(os.path.join(staged_dir, "theme.conf"), theme_conf)
    return staged_dir


def launch_sddm_preview(cfg: dict[str, Any]) -> tuple[bool, str]:
    greeter = detect_sddm_greeter_bin()
    if not greeter:
        return False, "sddm-greeter-qt6 is not installed on this system."
    if os.path.basename(greeter) != "sddm-greeter-qt6":
        return False, "Only Qt5 sddm-greeter is installed; Boot Studio requires sddm-greeter-qt6."
    staged_dir = stage_sddm_theme(cfg, test_mode=True)
    env = os.environ.copy()
    cursor = str((cfg.get("sddm") or {}).get("cursorTheme", ""))
    if cursor and cursor.lower() != "default":
        env["XCURSOR_THEME"] = cursor
        env["XCURSOR_SIZE"] = "24"
    try:
        subprocess.Popen([greeter, "--test-mode", "--theme", staged_dir], env=env, start_new_session=True)
    except OSError as exc:
        return False, f"Failed to start {os.path.basename(greeter)}: {exc}"
    return True, f"Launched live preview with {os.path.basename(greeter)}"
