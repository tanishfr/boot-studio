"""Standalone PySide6 + QtQuick GUI controller for Boot Studio."""

from __future__ import annotations

import copy
import datetime
import hashlib
import json
import logging
import os
import shutil
import subprocess
import sys
import threading
from typing import Any

from PySide6.QtCore import Property, QObject, QTimer, QUrl, Signal, Slot
from PySide6.QtGui import QIcon
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuickControls2 import QQuickStyle
from PySide6.QtWidgets import QApplication, QFileDialog

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if REPO_ROOT not in sys.path:
    sys.path.insert(0, REPO_ROOT)

from backend.config import (
    DEFAULT_CONFIG,
    applied_state_path,
    atomic_write_json,
    config_path,
    is_video_path,
    load_config,
    save_config,
    validate_config,
)
from backend.distro import (
    detect_backlight_nodes,
    detect_bootloader_info,
    detect_display_manager,
    detect_grub_env,
    detect_primary_resolution,
    detect_sddm_greeter_bin,
    list_cursor_themes,
    list_font_choices,
)
from backend.grub_builder import build_and_stage_grub, build_preview_scene_data, resolve_grub_render_size
from backend.media import resolve_config_media_path
from backend.presets import apply_preset_to_config, delete_user_preset, list_all_presets, save_user_preset
from backend.sddm_stage import launch_sddm_preview, stage_sddm_theme
from .image_provider import StudioImageProvider

log = logging.getLogger("boot_studio.ui")


def _resolve_apply_cmd(target: str) -> list[str]:
    helper = "/usr/local/libexec/boot-studio-apply"
    if os.path.isfile(helper):
        return ["pkexec", helper, target, config_path()]
    local_helper = os.path.join(REPO_ROOT, "backend/boot-studio-apply")
    return ["pkexec", sys.executable, "-I", local_helper, target, config_path()]


class StudioBackend(QObject):
    """QML-facing state controller for Presets, SDDM, GRUB2, and backlight utilities."""

    configChanged = Signal()
    presetsChanged = Signal()
    busyChanged = Signal()
    previewRevChanged = Signal()
    toastMessage = Signal(bool, str)
    hardwareInfoChanged = Signal()
    fullGrubPreviewReady = Signal()
    syncStateChanged = Signal()

    _internalTaskDone = Signal(str, bool, str)
    _hardwareProbeReady = Signal(object)

    def __init__(self, parent: QObject | None = None):
        super().__init__(parent)
        self._state_lock = threading.Lock()
        self._cfg: dict[str, Any] = load_config()
        self._presets: list[dict[str, Any]] = list_all_presets()
        self._busy = False
        self._saving = False
        self._preview_rev = 1
        self._applied_path = applied_state_path()
        self._applied_state: dict[str, Any] = self._load_applied_state()
        self._grub_scene: dict[str, Any] = {}
        self._hardware_info: dict[str, Any] = self._collect_fast_hardware_info()

        self._save_timer = QTimer(self)
        self._save_timer.setSingleShot(True)
        self._save_timer.setInterval(180)
        self._save_timer.timeout.connect(self._flush_save)

        self._internalTaskDone.connect(self._on_worker_done)
        self._hardwareProbeReady.connect(self._on_hardware_probe_ready)
        self.refreshHardware()

    def cfg_snapshot(self) -> dict[str, Any]:
        with self._state_lock:
            return copy.deepcopy(self._cfg)

    def presets_snapshot(self) -> list[dict[str, Any]]:
        with self._state_lock:
            return copy.deepcopy(self._presets)

    def _section_hash(self, section: str) -> str:
        with self._state_lock:
            payload = self._cfg.get(section) or {}
        return hashlib.sha256(json.dumps(payload, sort_keys=True).encode("utf-8")).hexdigest()[:16]

    def _load_applied_state(self) -> dict[str, Any]:
        if os.path.isfile(self._applied_path):
            try:
                with open(self._applied_path, "r", encoding="utf-8") as f:
                    data = json.load(f)
                if isinstance(data, dict):
                    return data
            except Exception as exc:
                log.warning("Failed reading applied state %s: %s", self._applied_path, exc)
        return {}

    def _record_applied(self, target: str) -> None:
        now_txt = datetime.datetime.now().strftime("%H:%M")
        if target == "all":
            sections: tuple[str, ...] = tuple(
                sec for sec, ok in (
                    ("sddm", bool(self._hardware_info.get("sddmReady"))),
                    ("grub", bool(self._hardware_info.get("isGrub2"))),
                    ("hardware", True),
                ) if ok
            )
        elif target in ("sddm", "grub", "hardware"):
            sections = (target,)
        else:
            sections = ()

        for sec in sections:
            self._applied_state[sec] = {"hash": self._section_hash(sec), "appliedAt": now_txt}
        atomic_write_json(self._applied_path, self._applied_state)
        self.syncStateChanged.emit()

    def _flush_save(self) -> None:
        with self._state_lock:
            saved = save_config(self._cfg)
            self._cfg = saved
            self._saving = False
        self.syncStateChanged.emit()

    def _set_busy(self, val: bool) -> None:
        if self._busy != val:
            self._busy = val
            self.busyChanged.emit()

    @Property("QVariantMap", notify=configChanged)
    def cfg(self) -> dict[str, Any]:
        return self.cfg_snapshot()

    @Property("QVariantList", notify=presetsChanged)
    def presets(self) -> list[dict[str, Any]]:
        return self.presets_snapshot()

    @Property(bool, notify=busyChanged)
    def busy(self) -> bool:
        return self._busy

    @Property(int, notify=previewRevChanged)
    def previewRev(self) -> int:
        return self._preview_rev

    @Property("QVariantMap", notify=previewRevChanged)
    def grubPreviewScene(self) -> dict[str, Any]:
        with self._state_lock:
            if self._grub_scene:
                return copy.deepcopy(self._grub_scene)
            cfg_copy = copy.deepcopy(self._cfg)
        return build_preview_scene_data(cfg_copy)

    @Property("QVariantList", constant=True)
    def fontChoices(self) -> list[str]:
        return list_font_choices() + ["monospace"]

    @Property("QVariantList", constant=True)
    def cursorChoices(self) -> list[str]:
        return list_cursor_themes()

    @Property("QVariantList", constant=True)
    def grubPresets(self) -> list[dict[str, Any]]:
        presets: list[dict[str, Any]] = [{"id": "boot-studio", "label": "Studio Theme", "builtin": False}]
        env = detect_grub_env()
        for key in sorted(env.builtin_themes):
            pretty = "Tela Dark" if key == "tela" else ("Vimix" if key == "vimix" else key.title())
            presets.append({"id": key, "label": pretty, "builtin": True})
        return presets

    @Property("QVariantMap", notify=hardwareInfoChanged)
    def hardwareInfo(self) -> dict[str, Any]:
        return self._hardware_info

    @Property("QVariantMap", notify=syncStateChanged)
    def syncState(self) -> dict[str, Any]:
        def sec_info(sec: str) -> tuple[bool, bool, str]:
            rec = self._applied_state.get(sec)
            if not isinstance(rec, dict) or not rec.get("hash"):
                return True, False, ""
            return rec.get("hash") != self._section_hash(sec), True, str(rec.get("appliedAt", ""))

        s_dirty, s_ever, s_at = sec_info("sddm")
        g_dirty, g_ever, g_at = sec_info("grub")
        h_dirty, h_ever, h_at = sec_info("hardware")
        return {
            "saving": self._saving,
            "sddmDirty": s_dirty,
            "sddmAppliedOnce": s_ever,
            "sddmAppliedAt": s_at,
            "grubDirty": g_dirty,
            "grubAppliedOnce": g_ever,
            "grubAppliedAt": g_at,
            "hardwareDirty": h_dirty,
            "hardwareAppliedOnce": h_ever,
            "hardwareAppliedAt": h_at,
            "pendingCount": int(s_dirty) + int(g_dirty) + int(h_dirty),
        }

    @Property(str, constant=True)
    def configPath(self) -> str:
        return config_path()

    @Slot(str)
    def copyText(self, text: str) -> None:
        cb = QApplication.clipboard()
        if cb is not None:
            cb.setText(str(text))
            self.toastMessage.emit(True, "Copied to clipboard.")

    @Slot(str, result=bool)
    def isVideoFile(self, path_str: str) -> bool:
        return is_video_path(path_str)

    @Slot(str, str, "QVariant")
    def setOpt(self, section: str, key: str, value: Any) -> None:
        self.setOpts(section, {key: value})

    @Slot(str, "QVariantMap")
    def setOpts(self, section: str, values: dict[str, Any]) -> None:
        if not isinstance(values, dict) or not values:
            return
        media_changed = False
        changed = False
        with self._state_lock:
            sec = self._cfg.setdefault(section, {})
            if not isinstance(sec, dict):
                return
            for key, value in values.items():
                if sec.get(key) != value:
                    sec[key] = value
                    changed = True
                    if key in ("wallpaperPath", "customWallpaperPath", "wallpaperMode", "avatarPath"):
                        media_changed = True
            if not changed:
                return
            self._cfg = validate_config(self._cfg)
            self._saving = True
        self._save_timer.start()
        self.configChanged.emit()
        self.syncStateChanged.emit()
        if media_changed:
            self._preview_rev += 1
            self.previewRevChanged.emit()

    @Slot(str, bool)
    def applyPreset(self, preset_id: str, apply_to_system: bool = False) -> None:
        updated = apply_preset_to_config(preset_id, self.cfg_snapshot())
        if not updated:
            self.toastMessage.emit(False, f"Preset '{preset_id}' not found.")
            return
        with self._state_lock:
            self._cfg = save_config(updated)
            self._saving = False
        self._save_timer.stop()
        self._preview_rev += 1
        self.configChanged.emit()
        self.syncStateChanged.emit()
        self.previewRevChanged.emit()
        pname = next((p.get("name", preset_id) for p in self._presets if p.get("id") == updated["activePreset"]), preset_id)
        if apply_to_system:
            self.applyTarget("all")
        else:
            self.toastMessage.emit(True, f"Loaded preset '{pname}' into live editor.")

    @Slot(str, str, str)
    def saveCurrentPreset(self, name: str, category: str, tagline: str) -> None:
        self._flush_save()
        cfg = self.cfg_snapshot()
        entry = save_user_preset(name, category, tagline, cfg)
        cfg["activePreset"] = entry["id"]
        with self._state_lock:
            self._cfg = save_config(cfg)
            self._presets = list_all_presets()
        self._preview_rev += 1
        self.presetsChanged.emit()
        self.configChanged.emit()
        self.previewRevChanged.emit()
        self.toastMessage.emit(True, f"Saved custom preset '{entry['name']}'.")

    @Slot(str)
    def deleteCustomPreset(self, preset_id: str) -> None:
        if delete_user_preset(preset_id):
            with self._state_lock:
                self._presets = list_all_presets()
            self.presetsChanged.emit()
            self.toastMessage.emit(True, "Removed custom preset.")

    @Slot()
    def reloadPresets(self) -> None:
        with self._state_lock:
            self._presets = list_all_presets()
        self._preview_rev += 1
        self.presetsChanged.emit()
        self.previewRevChanged.emit()

    @Slot(str, str, result=str)
    def resolveMediaUrl(self, kind: str, _rev_unused: str = "") -> str:
        p = resolve_config_media_path(self.cfg_snapshot(), kind)
        return QUrl.fromLocalFile(p).toString() if p and os.path.isfile(p) else ""

    @Slot(str, str, bool, result=str)
    def pickMediaFile(self, title: str, start_dir: str = "", allow_video: bool = True) -> str:
        base = start_dir if start_dir and os.path.isdir(start_dir) else os.path.expanduser("~/Pictures")
        if not os.path.isdir(base):
            base = os.path.expanduser("~")
        filt = (
            "Wallpapers & Video (*.png *.jpg *.jpeg *.webp *.gif *.bmp *.mp4 *.webm *.mov *.mkv);;All Files (*)"
            if allow_video
            else "Images (*.png *.jpg *.jpeg *.webp *.gif *.bmp);;All Files (*)"
        )
        path, _ = QFileDialog.getOpenFileName(None, title, base, filt)
        return path or ""

    @Slot(str)
    def resetSection(self, section: str) -> None:
        with self._state_lock:
            if section in ("sddm", "grub", "hardware"):
                self._cfg[section] = copy.deepcopy(DEFAULT_CONFIG[section])
            elif section == "all":
                keep_studio = copy.deepcopy(self._cfg.get("studio") or DEFAULT_CONFIG["studio"])
                self._cfg = copy.deepcopy(DEFAULT_CONFIG)
                self._cfg["studio"] = keep_studio
            elif section == "studio":
                self._cfg["studio"] = copy.deepcopy(DEFAULT_CONFIG["studio"])
            self._cfg = save_config(self._cfg)
            self._saving = False
        self._save_timer.stop()
        self._preview_rev += 1
        self.configChanged.emit()
        self.syncStateChanged.emit()
        self.previewRevChanged.emit()
        self.toastMessage.emit(True, f"Reset '{section}' settings to defaults.")

    @Slot()
    def exportConfig(self) -> None:
        self._flush_save()
        path, _ = QFileDialog.getSaveFileName(
            None,
            "Export Boot Studio Settings",
            os.path.expanduser("~/boot-studio-preset.json"),
            "JSON Files (*.json)",
        )
        if not path:
            return
        try:
            atomic_write_json(path, self.cfg_snapshot())
            self.toastMessage.emit(True, f"Exported configuration to {os.path.basename(path)}")
        except Exception as exc:
            self.toastMessage.emit(False, f"Export failed: {exc}")

    @Slot()
    def importConfig(self) -> None:
        path, _ = QFileDialog.getOpenFileName(
            None,
            "Import Boot Studio Settings",
            os.path.expanduser("~"),
            "JSON Files (*.json)",
        )
        if not path:
            return
        try:
            with open(path, "r", encoding="utf-8") as f:
                loaded = json.load(f)
            if not isinstance(loaded, dict):
                raise ValueError("Configuration file must contain a JSON object.")
            validated = validate_config(loaded)
            with self._state_lock:
                self._cfg = save_config(validated)
                self._saving = False
            self._save_timer.stop()
            self._preview_rev += 1
            self.configChanged.emit()
            self.syncStateChanged.emit()
            self.previewRevChanged.emit()
            self.toastMessage.emit(True, f"Imported configuration from {os.path.basename(path)}")
        except Exception as exc:
            self.toastMessage.emit(False, f"Import failed: {exc}")

    @Slot()
    def testSddmGreeter(self) -> None:
        self._flush_save()
        ok, msg = launch_sddm_preview(self.cfg_snapshot())
        self.toastMessage.emit(ok, msg)

    @Slot(bool)
    def renderGrubPreview(self, open_modal: bool = True) -> None:
        if self._busy:
            return
        self._flush_save()
        cfg_snap = self.cfg_snapshot()
        self._set_busy(True)

        def worker() -> None:
            try:
                rw, rh = resolve_grub_render_size(cfg_snap)
                build_and_stage_grub(cfg_snap, with_preview=True)
                scene = build_preview_scene_data(cfg_snap)
                with self._state_lock:
                    self._grub_scene = scene
                kind = "grub_preview_modal" if open_modal else "grub_preview"
                self._internalTaskDone.emit(kind, True, f"Rendered {rw}x{rh} GRUB2 composite preview.")
            except Exception as exc:
                self._internalTaskDone.emit("grub_preview", False, f"GRUB preview failed: {exc}")

        threading.Thread(target=worker, daemon=True).start()

    def _run_helper_cmd(self, target: str) -> tuple[bool, str]:
        proc = subprocess.run(_resolve_apply_cmd(target), capture_output=True, text=True)
        if proc.returncode == 0:
            msg = (proc.stdout or "").strip() or f"Applied '{target}' configuration to system."
            return True, msg
        if proc.returncode in (126, 127):
            return False, "Authentication cancelled by user."
        err = (proc.stderr or proc.stdout or "").strip().splitlines()
        tail = err[-1] if err else f"exit code {proc.returncode}"
        return False, f"Operation '{target}' failed: {tail}"

    @Slot(str)
    def switchDisplayManager(self, mode: str) -> None:
        if self._busy:
            return
        if mode not in ("sddm", "restore"):
            self.toastMessage.emit(False, f"Unsupported display manager mode: {mode}")
            return
        self._flush_save()
        cfg_snap = self.cfg_snapshot()
        self._set_busy(True)

        def worker() -> None:
            try:
                if mode == "sddm":
                    stage_sddm_theme(cfg_snap, test_mode=False)
                action = "switch-dm-sddm" if mode == "sddm" else "switch-dm-restore"
                ok, msg = self._run_helper_cmd(action)
                self._internalTaskDone.emit(f"apply:{action}", ok, msg)
            except Exception as exc:
                self._internalTaskDone.emit("apply:switch-dm", False, f"Switch error: {exc}")

        threading.Thread(target=worker, daemon=True).start()

    @Slot(str)
    def applyTarget(self, target: str) -> None:
        if self._busy:
            return
        if target not in ("sddm", "grub", "hardware", "all"):
            self.toastMessage.emit(False, f"Unsupported apply target: {target}")
            return
        self._flush_save()
        cfg_snap = self.cfg_snapshot()
        self._set_busy(True)

        def worker() -> None:
            try:
                dm = detect_display_manager()
                bl = detect_bootloader_info()
                if target in ("sddm", "all") and (target == "sddm" or dm.get("sddmReady")):
                    stage_sddm_theme(cfg_snap, test_mode=False)
                if target in ("grub", "all") and (target == "grub" or bl.get("isGrub2")):
                    build_and_stage_grub(cfg_snap, with_preview=False)

                ok, msg = self._run_helper_cmd(target)
                self._internalTaskDone.emit(f"apply:{target}", ok, msg)
            except Exception as exc:
                self._internalTaskDone.emit(f"apply:{target}", False, f"Apply error: {exc}")

        threading.Thread(target=worker, daemon=True).start()

    @Slot(str, bool, str)
    def _on_worker_done(self, kind: str, ok: bool, msg: str) -> None:
        self._set_busy(False)
        if kind.startswith("grub_preview") and ok:
            self._preview_rev += 1
            self.previewRevChanged.emit()
            if kind == "grub_preview_modal":
                self.fullGrubPreviewReady.emit()
                return
        if kind in ("apply:hardware", "apply:sddm", "apply:grub", "apply:all") and ok:
            self._record_applied(kind.split(":", 1)[1])
        if kind.startswith("apply:"):
            self.refreshHardware()
        self.toastMessage.emit(ok, msg)

    def _collect_fast_hardware_info(self) -> dict[str, Any]:
        grub_env = detect_grub_env()
        dm_info = detect_display_manager()
        bl_info = detect_bootloader_info()
        bl_nodes = detect_backlight_nodes()
        res_w, res_h = detect_primary_resolution()
        kwin_bin = shutil.which("kwin_wayland") or ""
        greeter_bin = detect_sddm_greeter_bin() or ""
        return {
            "backlightDiag": "Probing DRM backlight devices...",
            "daemonState": "probing",
            "hasBacklight": bl_nodes["hasBacklight"],
            "backlightCount": bl_nodes["count"],
            "grubDir": grub_env.grub_dir,
            "grubMkconfig": os.path.basename(grub_env.mkconfig_bin),
            "grubCfgPath": bl_info.get("grubCfgPath") or grub_env.grub_cfg,
            "bootloaderType": bl_info.get("type", "unknown"),
            "isGrub2": bool(bl_info.get("isGrub2", False)),
            "bootloaderReason": bl_info.get("reason", ""),
            "dmActive": dm_info.get("active", "unknown"),
            "dmUnit": dm_info.get("unit", ""),
            "sddmInstalled": bool(dm_info.get("sddmInstalled", False)),
            "greeterQt": int(dm_info.get("greeterQt", 0)),
            "sddmReady": bool(dm_info.get("sddmReady", False)),
            "hasSessionDesktop": bool(dm_info.get("hasSessionDesktop", False)),
            "previousDm": dm_info.get("previousDm", ""),
            "resW": res_w,
            "resH": res_h,
            "resolution": f"{res_w}x{res_h}",
            "sddmBackend": "Wayland (kwin_wayland)" if kwin_bin else "X11 / Greeter",
            "greeterBin": os.path.basename(greeter_bin) if greeter_bin else "not installed",
            "helperInstalled": os.path.isfile("/usr/local/libexec/boot-studio-apply"),
        }

    def _probe_subprocesses(self) -> dict[str, Any]:
        info = self._collect_fast_hardware_info()
        ctl = "/usr/local/libexec/boot-studio-brightness-ctl"
        if not os.path.isfile(ctl):
            ctl = os.path.join(REPO_ROOT, "backend/brightness_ctl.sh")
        try:
            proc = subprocess.run([ctl, "debug"], capture_output=True, text=True, timeout=3)
            diag = (proc.stdout or proc.stderr or "").strip()
        except Exception as exc:
            diag = f"Diagnostics unavailable: {exc}"

        daemon_state = "not-installed"
        if shutil.which("systemctl"):
            try:
                res = subprocess.run(
                    ["systemctl", "is-active", "boot-studio-brightness.service"],
                    capture_output=True,
                    text=True,
                    timeout=2,
                )
                daemon_state = (res.stdout or "inactive").strip() or "inactive"
                if daemon_state != "active":
                    leg = subprocess.run(
                        ["systemctl", "is-active", "fbs-sddm-brightness.service"],
                        capture_output=True,
                        text=True,
                        timeout=2,
                    )
                    if leg.returncode == 0 and leg.stdout.strip() == "active":
                        daemon_state = "active (legacy unit)"
            except Exception:
                daemon_state = "unknown"

        info["backlightDiag"] = diag
        info["daemonState"] = daemon_state
        return info

    @Slot(object)
    def _on_hardware_probe_ready(self, info: dict[str, Any]) -> None:
        self._hardware_info = info
        self.hardwareInfoChanged.emit()

    @Slot()
    def refreshHardware(self) -> None:
        threading.Thread(
            target=lambda: self._hardwareProbeReady.emit(self._probe_subprocesses()),
            daemon=True,
        ).start()

    def refresh_hardware_sync(self) -> dict[str, Any]:
        info = self._probe_subprocesses()
        self._hardware_info = info
        self.hardwareInfoChanged.emit()
        return info


def main() -> int:
    QQuickStyle.setStyle("Basic")
    app = QApplication(sys.argv)
    app.setApplicationName("Boot Studio")
    app.setDesktopFileName("boot-studio")
    app.setOrganizationName("boot-studio")

    icon_path = os.path.join(REPO_ROOT, "assets/ui-icons/sliders.svg")
    if os.path.isfile(icon_path):
        app.setWindowIcon(QIcon(icon_path))

    backend = StudioBackend()
    engine = QQmlApplicationEngine()
    engine.addImageProvider("studio", StudioImageProvider(backend))
    engine.rootContext().setContextProperty("studio", backend)

    qml_entry = os.path.join(REPO_ROOT, "ui/qml/Main.qml")
    engine.load(QUrl.fromLocalFile(qml_entry))
    if not engine.rootObjects():
        return 1
    rc = app.exec()
    engine.collectGarbage()
    del engine
    del backend
    return rc


if __name__ == "__main__":
    sys.exit(main())
