"""Tests for CLI flags, PySide6 UI initialization, image provider, and security hygiene."""

from __future__ import annotations

import importlib.machinery
import importlib.util
import io
import os
import re
import subprocess
import tempfile
import unittest
from contextlib import redirect_stdout
from unittest import mock

from backend import config, distro


def _load_cli_module():
    path = os.path.join(config.REPO_ROOT, "boot-studio")
    loader = importlib.machinery.SourceFileLoader("boot_studio_cli", path)
    spec = importlib.util.spec_from_loader("boot_studio_cli", loader)
    assert spec is not None and spec.loader is not None
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


class CliUiAndSecurityTests(unittest.TestCase):
    def test_cli_help_and_diagnose(self) -> None:
        cli_bin = os.path.join(config.REPO_ROOT, "boot-studio")
        help_res = subprocess.run([cli_bin, "--help"], capture_output=True, text=True, check=True)
        self.assertIn("--preview-sddm", help_res.stdout)
        self.assertIn("--diagnose", help_res.stdout)

        with tempfile.TemporaryDirectory() as tmp:
            env = os.environ.copy()
            env["XDG_CONFIG_HOME"] = os.path.join(tmp, "cfg")
            env["XDG_STATE_HOME"] = os.path.join(tmp, "state")
            diag_res = subprocess.run([cli_bin, "--diagnose"], env=env, capture_output=True, text=True, check=True)
            self.assertIn("Boot Studio — System Diagnostics", diag_res.stdout)
            self.assertLess(
                diag_res.stdout.index("Boot Studio — System Diagnostics"),
                diag_res.stdout.index("Backlight topology:"),
            )
            self.assertLess(
                diag_res.stdout.index("Backlight topology:"),
                diag_res.stdout.index("Selected:"),
            )

            dry_res = subprocess.run([cli_bin, "--apply", "all", "--dry-run"], env=env, capture_output=True, text=True, check=True)
            self.assertIn("Dry-run apply plan for target 'all'", dry_res.stdout)
            dm = distro.detect_display_manager()
            bl = distro.detect_bootloader_info()
            if dm.get("sddmInstalled") and dm.get("greeterQtVersion") == 6:
                self.assertIn("Current=boot-studio", dry_res.stdout)
            else:
                self.assertIn("Skip SDDM", dry_res.stdout)
            if bl.get("isGrub2"):
                self.assertIn("GRUB_THEME=", dry_res.stdout)
            else:
                self.assertIn("Skip GRUB2", dry_res.stdout)

            bad_dry = subprocess.run([cli_bin, "--dry-run"], env=env, capture_output=True, text=True)
            self.assertEqual(bad_dry.returncode, 2)

            cli_mod = _load_cli_module()
            buf = io.StringIO()
            with mock.patch.object(cli_mod, "detect_display_manager", return_value={"sddmInstalled": False, "greeterQtVersion": 0}), \
                 mock.patch.object(cli_mod, "detect_bootloader_info", return_value={"isGrub2": False, "reason": "No /etc/default/grub"}), \
                 mock.patch.object(cli_mod, "detect_backlight_nodes", return_value={"hasBacklight": False, "count": 0, "nodes": []}), \
                 redirect_stdout(buf):
                cli_mod._print_dry_run_plan("all", config.validate_config({}), "/tmp/sddm", "/tmp/grub")
            out = buf.getvalue()
            self.assertIn("Skip SDDM", out)
            self.assertIn("Skip GRUB2 (No /etc/default/grub)", out)
            self.assertNotIn("Current=boot-studio", out)

    def test_offscreen_ui_backend_and_qml_boot(self) -> None:
        from PySide6.QtCore import QSize, QUrl
        from PySide6.QtQml import QQmlApplicationEngine
        from PySide6.QtQuickControls2 import QQuickStyle
        from PySide6.QtWidgets import QApplication
        from ui.image_provider import StudioImageProvider
        from ui.main import StudioBackend

        with tempfile.TemporaryDirectory() as tmp:
            old_cfg = os.environ.get("XDG_CONFIG_HOME")
            old_state = os.environ.get("XDG_STATE_HOME")
            old_qpa = os.environ.get("QT_QPA_PLATFORM")
            os.environ["XDG_CONFIG_HOME"] = os.path.join(tmp, "cfg")
            os.environ["XDG_STATE_HOME"] = os.path.join(tmp, "state")
            os.environ["QT_QPA_PLATFORM"] = "offscreen"
            try:
                QQuickStyle.setStyle("Basic")
                app = QApplication.instance() or QApplication([])
                backend = StudioBackend()
                backend.refresh_hardware_sync()
                provider = StudioImageProvider(backend)

                # Image provider resolves default media safely
                img = provider.requestImage("sddm-wallpaper", QSize(), QSize(320, 200))
                self.assertFalse(img.isNull())
                thumb = provider.requestImage("preset-thumb/frosted-dark", QSize(), QSize(320, 200))
                self.assertFalse(thumb.isNull())

                backend.setOpts("sddm", {"glassMode": "light", "cardTint": "#f4f7fc"})
                self.assertEqual(backend.cfg["sddm"]["glassMode"], "light")
                backend.resetSection("sddm")
                self.assertEqual(backend.cfg["sddm"]["glassMode"], "dark")

                engine = QQmlApplicationEngine()
                warnings: list[str] = []
                engine.warnings.connect(lambda ws: warnings.extend(str(w.toString()) for w in ws))
                engine.addImageProvider("studio", provider)
                engine.rootContext().setContextProperty("studio", backend)
                engine.load(QUrl.fromLocalFile(os.path.join(config.REPO_ROOT, "ui/qml/Main.qml")))
                self.assertTrue(engine.rootObjects())
                win = engine.rootObjects()[0]
                for idx in range(5):
                    win.setProperty("currentPage", idx)
                    app.processEvents()
                self.assertEqual(warnings, [])
                engine.collectGarbage()
                del win, engine, backend
            finally:
                for k, v in (("XDG_CONFIG_HOME", old_cfg), ("XDG_STATE_HOME", old_state), ("QT_QPA_PLATFORM", old_qpa)):
                    if v is None:
                        os.environ.pop(k, None)
                    else:
                        os.environ[k] = v

    def test_repository_has_no_personal_paths_or_secrets(self) -> None:
        tracked = subprocess.check_output(["git", "ls-files"], cwd=config.REPO_ROOT, text=True).splitlines()
        home_re = re.compile(r"/(?:home|Users)/[A-Za-z0-9_.-]+")
        secret_re = re.compile(r"(BEGIN (?:RSA|OPENSSH|EC|PGP) PRIVATE KEY|AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{20,}|AIza[0-9A-Za-z_-]{30,})")
        text_exts = {
            ".py", ".qml", ".js", ".sh", ".md", ".json", ".toml", ".yml",
            ".yaml", ".desktop", ".policy", ".service", ".conf", ".txt", "",
        }

        for rel in tracked:
            if os.path.splitext(rel)[1].lower() not in text_exts:
                continue
            if rel.startswith("assets/grub-icons/") or rel == "LICENSE" or rel.endswith("/LICENSE"):
                continue
            full = os.path.join(config.REPO_ROOT, rel)
            with open(full, "r", encoding="utf-8", errors="ignore") as f:
                content = f.read()
            self.assertIsNone(home_re.search(content), f"Personal home path leaked in {rel}")
            self.assertIsNone(secret_re.search(content), f"Secret-like pattern leaked in {rel}")
            self.assertNotIn("Qt5" + "Compat", content, f"Deprecated Qt5 module found in {rel}")

    def test_sddm_theme_qml_loads_with_zero_warnings_and_thread_safe_provider(self) -> None:
        import threading
        from PySide6.QtCore import Property, QObject, QSize, QUrl, Signal, Slot
        from PySide6.QtQml import QQmlApplicationEngine
        from PySide6.QtWidgets import QApplication
        from ui.image_provider import StudioImageProvider
        from ui.main import StudioBackend

        class MockSddm(QObject):
            loginSucceeded = Signal()
            loginFailed = Signal()

            @Property(str, constant=True)
            def hostName(self) -> str:
                return "linux-box"

            @Property(bool, constant=True)
            def canSuspend(self) -> bool:
                return True

            @Property(bool, constant=True)
            def canReboot(self) -> bool:
                return True

            @Property(bool, constant=True)
            def canPowerOff(self) -> bool:
                return True

            @Slot(str, str, int)
            def login(self, _u: str, _p: str, _s: int) -> None:
                pass

        with tempfile.TemporaryDirectory() as tmp:
            mod_dir = os.path.join(tmp, "SddmComponents")
            os.makedirs(mod_dir)
            with open(os.path.join(mod_dir, "qmldir"), "w", encoding="utf-8") as f:
                f.write("module SddmComponents\nTextConstants 2.0 TextConstants.qml\n")
            with open(os.path.join(mod_dir, "TextConstants.qml"), "w", encoding="utf-8") as f:
                f.write(
                    'import QtQuick\nQtObject { property string password: "Password"; property string login: "Sign In"; '
                    'property string suspend: "Suspend"; property string reboot: "Reboot"; property string shutdown: "Shutdown"; '
                    'property string promptUser: "User"; property string emptyPassword: "Empty"; property string loginFailed: "Failed" }\n'
                )

            old_qpa = os.environ.get("QT_QPA_PLATFORM")
            old_cfg = os.environ.get("XDG_CONFIG_HOME")
            old_state = os.environ.get("XDG_STATE_HOME")
            os.environ["QT_QPA_PLATFORM"] = "offscreen"
            os.environ["XDG_CONFIG_HOME"] = os.path.join(tmp, "cfg")
            os.environ["XDG_STATE_HOME"] = os.path.join(tmp, "state")
            try:
                app = QApplication.instance() or QApplication([])
                engine = QQmlApplicationEngine()
                engine.addImportPath(tmp)
                sddm_obj = MockSddm()
                ctx = engine.rootContext()
                ctx.setContextProperty(
                    "config",
                    {
                        "LayoutMode": "split_left",
                        "GlassMode": "light",
                        "ClockStyle": "orbital_ring",
                        "UseShapePasswordChars": "true",
                        "Background": "background.jpg",
                        "FallbackAvatar": "avatar.png",
                        "TestMode": "true",
                    },
                )
                ctx.setContextProperty("sddm", sddm_obj)
                ctx.setContextProperty("userModel", [])
                ctx.setContextProperty("sessionModel", [])
                ctx.setContextProperty("keyboard", {"capsLock": False, "layouts": [], "currentLayout": 0})
                warnings: list[str] = []
                engine.warnings.connect(lambda ws: warnings.extend(str(w.toString()) for w in ws))
                engine.load(QUrl.fromLocalFile(os.path.join(config.REPO_ROOT, "themes/sddm/boot-studio/Main.qml")))
                self.assertTrue(engine.rootObjects())
                app.processEvents()
                self.assertEqual(warnings, [])
                engine.collectGarbage()
                del engine, sddm_obj

                backend = StudioBackend()
                provider = StudioImageProvider(backend)
                results: list[bool] = []
                errors: list[Exception] = []

                def reader() -> None:
                    try:
                        for _ in range(5):
                            img = provider.requestImage("sddm-wallpaper?blur=4", QSize(), QSize(160, 100))
                            results.append(not img.isNull())
                    except Exception as exc:
                        errors.append(exc)

                threads = [threading.Thread(target=reader) for _ in range(4)]
                for t in threads:
                    t.start()
                for idx in range(6):
                    backend.setOpts("sddm", {"glassMode": "light" if idx % 2 else "dark"})
                for t in threads:
                    t.join(timeout=5)
                self.assertEqual(errors, [])
                self.assertEqual(len(results), 20)
                self.assertTrue(all(results))
                del backend
            finally:
                for k, v in (("QT_QPA_PLATFORM", old_qpa), ("XDG_CONFIG_HOME", old_cfg), ("XDG_STATE_HOME", old_state)):
                    if v is None:
                        os.environ.pop(k, None)
                    else:
                        os.environ[k] = v


if __name__ == "__main__":
    unittest.main()
