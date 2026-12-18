"""Tests for GRUB2 theme generation/preview and SDDM staging."""

from __future__ import annotations

import os
import tempfile
import unittest
from unittest import mock

from PIL import Image

from backend import config, grub_builder, sddm_stage


class GrubAndSddmTests(unittest.TestCase):
    def test_stage_sddm_theme_copies_modular_qml_and_sanitizes_conf(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            old_cfg = os.environ.get("XDG_CONFIG_HOME")
            old_state = os.environ.get("XDG_STATE_HOME")
            os.environ["XDG_CONFIG_HOME"] = os.path.join(tmp, "cfg")
            os.environ["XDG_STATE_HOME"] = os.path.join(tmp, "state")
            try:
                cfg = config.validate_config(
                    {
                        "sddm": {
                            "layoutMode": "split_left",
                            "glassMode": "light",
                            "greetingText": "Welcome\nAdmin",
                            "headerTagText": "SYS\rSEAT0",
                        }
                    }
                )
                staged = sddm_stage.stage_sddm_theme(cfg, test_mode=True)
                qml_files = (
                    "Main.qml",
                    "ClockBlock.qml",
                    "BackgroundLayer.qml",
                    "AvatarBadge.qml",
                    "SessionPowerDock.qml",
                    "PasswordShapeChars.qml",
                )
                for qml_name in qml_files:
                    self.assertTrue(os.path.isfile(os.path.join(staged, qml_name)), f"Missing staged {qml_name}")
                with open(os.path.join(staged, "theme.conf"), "r", encoding="utf-8") as f:
                    conf_txt = f.read()
                self.assertIn("LayoutMode=split_left", conf_txt)
                self.assertIn("GlassMode=light", conf_txt)
                self.assertIn("GreetingText=Welcome Admin", conf_txt)
                self.assertIn("HeaderTagText=SYS SEAT0", conf_txt)
                self.assertIn("TestMode=true", conf_txt)
            finally:
                for k, v in (("XDG_CONFIG_HOME", old_cfg), ("XDG_STATE_HOME", old_state)):
                    if v is None:
                        os.environ.pop(k, None)
                    else:
                        os.environ[k] = v

    def test_launch_sddm_preview_missing_binary_returns_error(self) -> None:
        with mock.patch("backend.sddm_stage.detect_sddm_greeter_bin", return_value=None):
            ok, msg = sddm_stage.launch_sddm_preview(config.validate_config({}))
            self.assertFalse(ok)
            self.assertIn("not installed", msg)

        with mock.patch("backend.sddm_stage.detect_sddm_greeter_bin", return_value="/usr/bin/sddm-greeter"):
            ok, msg = sddm_stage.launch_sddm_preview(config.validate_config({}))
            self.assertFalse(ok)
            self.assertIn("Qt5", msg)

    def test_grub_builder_renders_composite_preview_and_theme_txt(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            old_cfg = os.environ.get("XDG_CONFIG_HOME")
            old_state = os.environ.get("XDG_STATE_HOME")
            os.environ["XDG_CONFIG_HOME"] = os.path.join(tmp, "cfg")
            os.environ["XDG_STATE_HOME"] = os.path.join(tmp, "state")
            try:
                cfg = config.validate_config(
                    {
                        "grub": {
                            "presetTheme": "boot-studio",
                            "titleText": 'My "Clean" Boot\nMenu',
                            "gfxMode": "1366x768,auto",
                        }
                    }
                )
                prev = grub_builder.build_and_stage_grub(cfg, with_preview=True)
                self.assertTrue(os.path.isfile(prev))
                with Image.open(prev) as im:
                    self.assertEqual(im.format, "PNG")
                    self.assertEqual(im.size[0], 1366)
                staged_dir = grub_builder.grub_staged_theme_dir()
                with open(os.path.join(staged_dir, "theme.txt"), "r", encoding="utf-8") as f:
                    txt = f.read()
                self.assertIn("My 'Clean' Boot Menu", txt)
                self.assertNotIn("terminal-box", txt)
                self.assertTrue(os.path.isfile(os.path.join(staged_dir, "menu_c.png")))
                self.assertTrue(os.path.isfile(os.path.join(staged_dir, "select_c.png")))
                self.assertTrue(os.path.isfile(os.path.join(staged_dir, "select_w.png")))
                self.assertTrue(os.path.isfile(os.path.join(staged_dir, "select_e.png")))
                self.assertFalse(os.path.exists(os.path.join(staged_dir, "select_n.png")))
                self.assertFalse(os.path.exists(os.path.join(staged_dir, "select_s.png")))
                self.assertFalse(os.path.exists(os.path.join(staged_dir, "terminal_box_c.png")))
            finally:
                for k, v in (("XDG_CONFIG_HOME", old_cfg), ("XDG_STATE_HOME", old_state)):
                    if v is None:
                        os.environ.pop(k, None)
                    else:
                        os.environ[k] = v

    def test_grub_preview_missing_builtin_raises(self) -> None:
        cfg = config.validate_config({"grub": {"presetTheme": "nonexistent-theme"}})
        with self.assertRaises(RuntimeError):
            grub_builder.build_and_stage_grub(cfg, with_preview=True)

    def test_detect_os_preview_entry_matches_distro_icons(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            os_rel = os.path.join(tmp, "os-release")
            for distro_id, expected_icon in (
                ("arch", "arch.png"),
                ("debian", "debian.png"),
                ("opensuse-tumbleweed", "opensuse.png"),
                ("ubuntu", "ubuntu.png"),
                ("unknown-os", "linux.png"),
            ):
                with open(os_rel, "w", encoding="utf-8") as f:
                    f.write(f"ID={distro_id}\n")
                icon, _label = grub_builder._detect_os_preview_entry(os_release_path=os_rel)
                self.assertEqual(icon, expected_icon)


if __name__ == "__main__":
    unittest.main()
