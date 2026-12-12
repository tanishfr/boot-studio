"""Cross-distro helpers for GRUB2, SDDM, fonts, cursors, and display resolution."""

from __future__ import annotations

import os
import pwd
import shutil
import subprocess
from dataclasses import dataclass
from typing import Any


@dataclass(frozen=True)
class GrubEnv:
    mkconfig_bin: str
    mkfont_bin: str
    editenv_bin: str
    grub_dir: str
    grub_cfg: str
    grubenv_path: str
    themes_dir: str
    fonts_dir: str
    builtin_themes: dict[str, str]


def _read_text(path: str) -> str:
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            return f.read()
    except OSError:
        return ""


def detect_grub_env() -> GrubEnv:
    mkconfig = shutil.which("grub2-mkconfig") or shutil.which("grub-mkconfig") or "grub-mkconfig"
    mkfont = shutil.which("grub2-mkfont") or shutil.which("grub-mkfont") or "grub-mkfont"
    editenv = shutil.which("grub2-editenv") or shutil.which("grub-editenv") or "grub-editenv"

    if os.path.isdir("/boot/grub2"):
        grub_dir = "/boot/grub2"
    elif os.path.isdir("/boot/grub"):
        grub_dir = "/boot/grub"
    else:
        grub_dir = "/boot/grub2" if "grub2" in mkconfig else "/boot/grub"

    grub_cfg = os.path.join(grub_dir, "grub.cfg")
    if grub_dir == "/boot/grub2" and not os.path.isfile(grub_cfg):
        for efi_cand in ("/boot/efi/EFI/fedora/grub.cfg", "/boot/efi/EFI/centos/grub.cfg", "/boot/efi/EFI/rocky/grub.cfg"):
            if os.path.isfile(efi_cand) and os.path.getsize(efi_cand) > 1024:
                grub_cfg = efi_cand
                break

    builtins: dict[str, str] = {}
    for candidate in ("/usr/share/grub/themes", "/usr/share/grub2/themes", "/boot/grub/themes", "/boot/grub2/themes"):
        if not os.path.isdir(candidate):
            continue
        try:
            entries = sorted(os.listdir(candidate))
        except OSError:
            continue
        for entry in entries:
            p = os.path.join(candidate, entry)
            low = entry.lower()
            if os.path.isfile(os.path.join(p, "theme.txt")) and low not in builtins and low not in ("boot-studio", "macos-frosted"):
                builtins[low] = p

    return GrubEnv(
        mkconfig_bin=mkconfig,
        mkfont_bin=mkfont,
        editenv_bin=editenv,
        grub_dir=grub_dir,
        grub_cfg=grub_cfg,
        grubenv_path=os.path.join(grub_dir, "grubenv"),
        themes_dir=os.path.join(grub_dir, "themes"),
        fonts_dir=os.path.join(grub_dir, "fonts"),
        builtin_themes=builtins,
    )


def resolve_font_file(pattern: str, style: str = "Medium", monospace: bool = False) -> str:
    """Finds a usable .ttf/.otf font file across Linux distros via fc-match."""
    fallbacks = (
        ["DejaVu Sans Mono", "Liberation Mono", "Noto Sans Mono", "monospace", "DejaVu Sans"]
        if monospace
        else ["DejaVu Sans", "Liberation Sans", "Noto Sans"]
    )
    queries = [f"{pattern}:style={style}", f"{pattern}:style=Regular", pattern, *fallbacks]
    if shutil.which("fc-match"):
        for q in queries:
            try:
                out = subprocess.check_output(
                    ["fc-match", "-f", "%{file}\n", q],
                    text=True,
                    stderr=subprocess.DEVNULL,
                    timeout=3,
                ).strip()
                if out and os.path.isfile(out) and out.lower().endswith((".ttf", ".otf")):
                    return out
            except (OSError, subprocess.SubprocessError):
                pass
    for root, _, files in os.walk("/usr/share/fonts"):
        for fn in sorted(files):
            if fn.lower().endswith((".ttf", ".otf")):
                return os.path.join(root, fn)
    raise FileNotFoundError("No usable TTF/OTF font found under /usr/share/fonts.")


def list_font_choices() -> list[str]:
    """Lists curated font families actually available on this machine."""
    preferred = [
        "Space Grotesk",
        "Readex Pro",
        "Inter",
        "Cantarell",
        "Adwaita Sans",
        "Noto Sans",
        "Liberation Sans",
        "DejaVu Sans",
    ]
    found: list[str] = []
    if shutil.which("fc-list"):
        try:
            raw = subprocess.check_output(
                ["fc-list", ":", "family"],
                text=True,
                stderr=subprocess.DEVNULL,
                timeout=3,
            )
            installed = {part.strip() for line in raw.splitlines() for part in line.split(",") if part.strip()}
            for fam in preferred:
                if fam in installed and fam not in found:
                    found.append(fam)
        except (OSError, subprocess.SubprocessError):
            pass
    return found or ["DejaVu Sans", "Liberation Sans"]


def detect_unicode_pf2() -> str | None:
    for p in (
        "/boot/grub2/fonts/unicode.pf2",
        "/boot/grub/fonts/unicode.pf2",
        "/usr/share/grub/unicode.pf2",
        "/usr/share/grub2/unicode.pf2",
    ):
        if os.path.isfile(p):
            return p
    return None


def detect_sddm_greeter_bin() -> str | None:
    return shutil.which("sddm-greeter-qt6") or shutil.which("sddm-greeter")


def get_sddm_home() -> str | None:
    try:
        home = pwd.getpwnam("sddm").pw_dir
        if home and os.path.isdir(home):
            return home
    except KeyError:
        pass
    return "/var/lib/sddm" if os.path.isdir("/var/lib/sddm") else None


def detect_primary_resolution(drm_root: str = "/sys/class/drm") -> tuple[int, int]:
    """Detects primary active DRM output resolution cleanly, defaulting to 1920x1080."""
    if not os.path.isdir(drm_root):
        return 1920, 1080

    try:
        entries = sorted(os.listdir(drm_root))
    except OSError:
        return 1920, 1080

    for pass_idx in (1, 2, 3):
        for entry in entries:
            if "-" not in entry:
                continue
            is_internal = any(k in entry for k in ("-eDP-", "-LVDS-", "-DSI-"))
            if pass_idx == 1 and not is_internal:
                continue

            status_f = os.path.join(drm_root, entry, "status")
            enabled_f = os.path.join(drm_root, entry, "enabled")
            modes_f = os.path.join(drm_root, entry, "modes")

            status = _read_text(status_f).strip()
            if status != "connected":
                continue

            enabled = _read_text(enabled_f).strip()
            if pass_idx in (1, 2) and os.path.isfile(enabled_f) and enabled != "enabled":
                continue

            for raw_line in _read_text(modes_f).splitlines():
                token = raw_line.strip().split()[0] if raw_line.strip() else ""
                if "x" not in token:
                    continue
                try:
                    w_s, h_s = token.split("x", 1)
                    w, h = int(w_s), int(h_s)
                    if 640 <= w <= 7680 and 480 <= h <= 4320:
                        return w, h
                except ValueError:
                    continue
    return 1920, 1080


def _systemd_unit_exists(unit_name: str) -> bool:
    return any(
        os.path.exists(os.path.join(d, unit_name))
        for d in ("/etc/systemd/system", "/usr/lib/systemd/system", "/lib/systemd/system")
    )


def detect_display_manager() -> dict[str, Any]:
    """Inspects active display-manager.service, installed DMs, SDDM Qt version, and session availability."""
    active_unit = ""
    dm_symlink = "/etc/systemd/system/display-manager.service"
    if os.path.islink(dm_symlink):
        active_unit = os.path.basename(os.path.realpath(dm_symlink))
    elif shutil.which("systemctl"):
        for cand in ("sddm.service", "gdm.service", "gdm3.service", "lightdm.service", "greetd.service", "ly.service", "lxdm.service"):
            try:
                res = subprocess.run(["systemctl", "is-enabled", cand], capture_output=True, text=True, timeout=1.5)
                if res.returncode == 0 and res.stdout.strip() in ("enabled", "static", "alias"):
                    active_unit = cand
                    break
            except (OSError, subprocess.SubprocessError):
                pass

    active_short = active_unit.removesuffix(".service") if active_unit else "unknown"
    if active_short == "gdm3":
        active_short = "gdm"

    sddm_installed = bool(shutil.which("sddm")) or _systemd_unit_exists("sddm.service")
    gdm_installed = bool(shutil.which("gdm") or shutil.which("gdm3")) or _systemd_unit_exists("gdm.service") or _systemd_unit_exists("gdm3.service")
    lightdm_installed = bool(shutil.which("lightdm")) or _systemd_unit_exists("lightdm.service")

    qt6_bin = shutil.which("sddm-greeter-qt6")
    qt5_bin = shutil.which("sddm-greeter")
    greeter_qt = 6 if qt6_bin else (5 if qt5_bin else 0)

    has_session = False
    for sdir in ("/usr/share/wayland-sessions", "/usr/share/xsessions"):
        if os.path.isdir(sdir):
            try:
                if any(fn.endswith(".desktop") for fn in os.listdir(sdir)):
                    has_session = True
                    break
            except OSError:
                pass

    prev_dm = ""
    for prev_path in ("/var/lib/boot-studio/previous-dm", "/var/lib/frosted-boot-studio/previous-dm"):
        if os.path.isfile(prev_path):
            prev_dm = _read_text(prev_path).strip()
            if prev_dm:
                break

    return {
        "active": active_short,
        "unit": active_unit,
        "sddmInstalled": sddm_installed,
        "gdmInstalled": gdm_installed,
        "lightdmInstalled": lightdm_installed,
        "greeterQt": greeter_qt,
        "sddmReady": bool(sddm_installed and greeter_qt == 6 and has_session),
        "hasSessionDesktop": has_session,
        "previousDm": prev_dm,
    }


def detect_bootloader_info() -> dict[str, Any]:
    """Detects whether the system runs mutable GRUB2 vs systemd-boot / immutable OSTree."""
    env = detect_grub_env()
    if os.path.exists("/run/ostree-booted"):
        return {
            "type": "ostree-immutable",
            "isGrub2": False,
            "hasGrubDefault": os.path.isfile("/etc/default/grub"),
            "hasMkconfig": bool(shutil.which(env.mkconfig_bin)),
            "grubCfgPath": env.grub_cfg,
            "reason": "Immutable OSTree/Atomic image detected; bootloader config is managed by rpm-ostree/bootc.",
        }

    has_default = os.path.isfile("/etc/default/grub")
    has_mkcfg = bool(shutil.which(env.mkconfig_bin))
    has_grub_dir = os.path.isdir("/boot/grub2") or os.path.isdir("/boot/grub")
    if has_default and has_mkcfg and has_grub_dir:
        return {
            "type": "grub2",
            "isGrub2": True,
            "hasGrubDefault": True,
            "hasMkconfig": True,
            "grubCfgPath": env.grub_cfg,
            "reason": "",
        }

    if any(os.path.isdir(d) for d in ("/boot/loader/entries", "/efi/loader/entries", "/boot/efi/loader/entries")):
        return {
            "type": "systemd-boot",
            "isGrub2": False,
            "hasGrubDefault": has_default,
            "hasMkconfig": has_mkcfg,
            "grubCfgPath": "",
            "reason": "System boots with systemd-boot (/boot/loader/entries), not GRUB2.",
        }

    return {
        "type": "unknown",
        "isGrub2": False,
        "hasGrubDefault": has_default,
        "hasMkconfig": has_mkcfg,
        "grubCfgPath": "",
        "reason": "GRUB2 tools or /etc/default/grub were not found on this system.",
    }


def detect_backlight_nodes(bl_dir: str = "/sys/class/backlight") -> dict[str, Any]:
    """Checks whether this device exposes any hardware panel backlight under /sys/class/backlight."""
    nodes: list[str] = []
    if os.path.isdir(bl_dir):
        try:
            nodes = sorted(e for e in os.listdir(bl_dir) if os.path.isdir(os.path.join(bl_dir, e)))
        except OSError:
            nodes = []
    return {"hasBacklight": len(nodes) > 0, "count": len(nodes), "nodes": nodes}


def list_cursor_themes() -> list[str]:
    """Lists installed Xcursor themes found under standard system and user icon dirs."""
    found: list[str] = ["Bibata-Modern-Ice"]
    seen = {"bibata-modern-ice"}
    roots = [
        "/usr/share/icons",
        "/usr/local/share/icons",
        os.path.expanduser("~/.icons"),
        os.path.expanduser("~/.local/share/icons"),
    ]
    for base in roots:
        if not os.path.isdir(base):
            continue
        try:
            for entry in sorted(os.listdir(base)):
                if os.path.isdir(os.path.join(base, entry, "cursors")) and entry.lower() not in seen:
                    found.append(entry)
                    seen.add(entry.lower())
        except OSError:
            pass
    found.append("default")
    return found
