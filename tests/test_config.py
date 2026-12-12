"""Tests for XDG config loading, validation, atomic writes, and legacy migration."""

from __future__ import annotations

import json
import os
import tempfile
import unittest

from backend import config


class ConfigTests(unittest.TestCase):
    def test_validate_handles_corrupt_types_and_bounds(self) -> None:
        raw = {
            "activePreset": "macos-frosted",
            "sddm": "not-a-dict",
            "grub": {
                "presetTheme": "macos-frosted",
                "timeout": 999,
                "titleText": "Line1\nLine2",
                "gfxMode": "rm -rf /",
                "accentColor": "INVALID",
            },
            "studio": {
                "appearance": "unknown-skin",
                "uiScale": 9.5,
                "accent": "12ab34",
            },
        }
        validated = config.validate_config(raw)
        self.assertEqual(validated["activePreset"], "frosted-dark")
        self.assertIsInstance(validated["sddm"], dict)
        self.assertEqual(validated["grub"]["presetTheme"], "boot-studio")
        self.assertEqual(validated["grub"]["timeout"], 60)
        self.assertNotIn("\n", validated["grub"]["titleText"])
        self.assertEqual(validated["grub"]["gfxMode"], "auto")
        self.assertEqual(validated["grub"]["accentColor"], "#98c4ff")
        self.assertEqual(validated["studio"]["appearance"], "oled")
        self.assertEqual(validated["studio"]["uiScale"], 1.30)
        self.assertEqual(validated["studio"]["accent"], "#12ab34")

    def test_sanitize_cursor_blocks_leading_dash_and_shell_chars(self) -> None:
        self.assertEqual(config.sanitize_cursor_theme("-rf"), "default")
        self.assertEqual(config.sanitize_cursor_theme("bad;cmd"), "default")
        self.assertEqual(config.sanitize_cursor_theme("Breeze_Light"), "Breeze_Light")
        self.assertEqual(config.sanitize_cursor_theme("Bibata-Modern-Ice"), "Bibata-Modern-Ice")
        self.assertEqual(config.sanitize_cursor_theme("default"), "default")
        self.assertEqual(config.sanitize_cursor_theme(""), "")

    def test_load_save_and_corrupt_recovery(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            old_cfg = os.environ.get("XDG_CONFIG_HOME")
            old_state = os.environ.get("XDG_STATE_HOME")
            os.environ["XDG_CONFIG_HOME"] = os.path.join(tmp, "cfg")
            os.environ["XDG_STATE_HOME"] = os.path.join(tmp, "state")
            try:
                cfg = config.load_config()
                cfg["sddm"]["cardWidth"] = 410
                saved = config.save_config(cfg)
                self.assertEqual(saved["sddm"]["cardWidth"], 410)
                reloaded = config.load_config()
                self.assertEqual(reloaded["sddm"]["cardWidth"], 410)

                # Corrupt settings.json -> safely recovers defaults
                with open(config.config_path(), "w", encoding="utf-8") as f:
                    f.write("{broken json")
                recovered = config.load_config()
                self.assertEqual(recovered["activePreset"], "frosted-dark")
            finally:
                for k, v in (("XDG_CONFIG_HOME", old_cfg), ("XDG_STATE_HOME", old_state)):
                    if v is None:
                        os.environ.pop(k, None)
                    else:
                        os.environ[k] = v

    def test_legacy_xdg_migration(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            old_cfg = os.environ.get("XDG_CONFIG_HOME")
            old_state = os.environ.get("XDG_STATE_HOME")
            cfg_home = os.path.join(tmp, "cfg")
            state_home = os.path.join(tmp, "state")
            os.environ["XDG_CONFIG_HOME"] = cfg_home
            os.environ["XDG_STATE_HOME"] = state_home
            try:
                legacy_dir = os.path.join(cfg_home, "frosted-boot-studio")
                os.makedirs(legacy_dir)
                with open(os.path.join(legacy_dir, "settings.json"), "w", encoding="utf-8") as f:
                    json.dump({"activePreset": "macos-frosted", "grub": {"titleText": "Migrated"}}, f)
                loaded = config.load_config()
                self.assertEqual(loaded["activePreset"], "frosted-dark")
                self.assertEqual(loaded["grub"]["titleText"], "Migrated")
                self.assertTrue(os.path.isfile(os.path.join(cfg_home, "boot-studio/settings.json")))
            finally:
                for k, v in (("XDG_CONFIG_HOME", old_cfg), ("XDG_STATE_HOME", old_state)):
                    if v is None:
                        os.environ.pop(k, None)
                    else:
                        os.environ[k] = v

    def test_resolve_image_path_filters_extensions(self) -> None:
        wp = config.resolve_image_path("file://" + config.DEFAULT_WALLPAPER, "")
        self.assertTrue(os.path.isfile(wp))
        self.assertEqual(config.resolve_image_path("/etc/passwd", "fallback-missing"), "")
        self.assertFalse(config.is_video_path(config.DEFAULT_WALLPAPER))
        self.assertTrue(config.is_video_path("/tmp/loop.mp4"))


if __name__ == "__main__":
    unittest.main()
