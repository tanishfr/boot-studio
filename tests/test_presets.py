"""Tests for built-in and user presets validation, legacy ID mapping, and CRUD."""

from __future__ import annotations

import os
import tempfile
import unittest

from backend import config, presets


class PresetsTests(unittest.TestCase):
    def test_builtin_presets_valid_and_complete(self) -> None:
        all_builtins = presets.load_builtin_presets()
        self.assertGreaterEqual(len(all_builtins), 5)
        seen: set[str] = set()
        for p in all_builtins:
            self.assertNotIn(p["id"], seen)
            seen.add(p["id"])
            self.assertTrue(p["builtin"])
            self.assertIn("sddm", p)
            self.assertIn("grub", p)
            resolved_wp = config.resolve_image_path(p["sddm"]["wallpaperPath"] or p["previewWallpaper"], config.DEFAULT_WALLPAPER)
            self.assertTrue(os.path.isfile(resolved_wp), f"Missing wallpaper for {p['id']}: {resolved_wp}")

    def test_apply_preset_preserves_hardware_and_safety_settings(self) -> None:
        cfg = config.validate_config({})
        cfg["sddm"]["cursorTheme"] = "Breeze_Snow"
        cfg["sddm"]["numlock"] = "off"
        cfg["grub"]["timeout"] = 12
        cfg["grub"]["rememberLastEntry"] = True

        updated = presets.apply_preset_to_config("macos-frosted", cfg)
        self.assertIsNotNone(updated)
        assert updated is not None
        self.assertEqual(updated["activePreset"], "frosted-dark")
        self.assertEqual(updated["sddm"]["cursorTheme"], "Breeze_Snow")
        self.assertEqual(updated["sddm"]["numlock"], "off")
        self.assertEqual(updated["grub"]["timeout"], 12)
        self.assertTrue(updated["grub"]["rememberLastEntry"])

    def test_user_preset_save_list_and_delete(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            old_cfg = os.environ.get("XDG_CONFIG_HOME")
            old_state = os.environ.get("XDG_STATE_HOME")
            os.environ["XDG_CONFIG_HOME"] = os.path.join(tmp, "cfg")
            os.environ["XDG_STATE_HOME"] = os.path.join(tmp, "state")
            try:
                cfg = config.load_config()
                saved = presets.save_user_preset("Frosted Dark", "Custom", "Test note", cfg)
                self.assertEqual(saved["id"], "frosted-dark-custom")
                all_p = presets.list_all_presets()
                self.assertIn("frosted-dark-custom", [p["id"] for p in all_p])
                self.assertTrue(presets.delete_user_preset("frosted-dark-custom"))
                self.assertFalse(presets.delete_user_preset("frosted-dark-custom"))
            finally:
                for k, v in (("XDG_CONFIG_HOME", old_cfg), ("XDG_STATE_HOME", old_state)):
                    if v is None:
                        os.environ.pop(k, None)
                    else:
                        os.environ[k] = v

    def test_ephemeris_observatory_presets_and_styles(self) -> None:
        all_builtins = presets.load_builtin_presets()
        self.assertGreater(len(all_builtins), 0)
        self.assertEqual(all_builtins[0]["id"], "observatory-mono")
        self.assertNotIn("solar-ephemeris", [p["id"] for p in all_builtins])

        cfg = config.validate_config({})
        updated = presets.apply_preset_to_config("observatory-mono", cfg)
        self.assertIsNotNone(updated)
        assert updated is not None
        self.assertEqual(updated["sddm"]["layoutMode"], "ephemeris_band")
        self.assertEqual(updated["sddm"]["clockStyle"], "ephemeris_chart")
        self.assertFalse(updated["sddm"]["showCard"])
        self.assertFalse(updated["sddm"]["showAvatar"])
        self.assertEqual(updated["grub"]["layoutStyle"], "ephemeris_band")
        self.assertEqual(updated["grub"]["cardTopPct"], 8)
        self.assertTrue(updated["sddm"]["wallpaperPath"].endswith("assets/wallpapers/observatory-mono.png"))


if __name__ == "__main__":
    unittest.main()
