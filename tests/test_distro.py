"""Tests for DRM resolution detection, backlight inventory, DM, and bootloader detection."""

from __future__ import annotations

import os
import tempfile
import unittest
from unittest import mock

from backend import distro


class DistroTests(unittest.TestCase):
    def test_detect_primary_resolution_prefers_enabled_internal_panel(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ext = os.path.join(tmp, "card0-HDMI-A-1")
            internal = os.path.join(tmp, "card1-eDP-1")
            os.makedirs(ext)
            os.makedirs(internal)
            with open(os.path.join(ext, "status"), "w", encoding="utf-8") as f:
                f.write("connected\n")
            with open(os.path.join(ext, "enabled"), "w", encoding="utf-8") as f:
                f.write("enabled\n")
            with open(os.path.join(ext, "modes"), "w", encoding="utf-8") as f:
                f.write("3840x2160\n")

            with open(os.path.join(internal, "status"), "w", encoding="utf-8") as f:
                f.write("connected\n")
            with open(os.path.join(internal, "enabled"), "w", encoding="utf-8") as f:
                f.write("enabled\n")
            with open(os.path.join(internal, "modes"), "w", encoding="utf-8") as f:
                f.write("2560x1600\n1920x1200\n")

            self.assertEqual(distro.detect_primary_resolution(tmp), (2560, 1600))

    def test_detect_primary_resolution_missing_dir_defaults(self) -> None:
        self.assertEqual(distro.detect_primary_resolution("/nonexistent/drm/path"), (1920, 1080))

    def test_detect_backlight_nodes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            os.makedirs(os.path.join(tmp, "intel_backlight"))
            os.makedirs(os.path.join(tmp, "nvidia_0"))
            res = distro.detect_backlight_nodes(tmp)
            self.assertTrue(res["hasBacklight"])
            self.assertEqual(res["count"], 2)
            self.assertEqual(res["nodes"], ["intel_backlight", "nvidia_0"])

        empty = distro.detect_backlight_nodes("/nonexistent/backlight")
        self.assertFalse(empty["hasBacklight"])
        self.assertEqual(empty["count"], 0)

    def test_detect_bootloader_ostree_and_systemd_boot(self) -> None:
        with mock.patch("os.path.exists", side_effect=lambda p: p == "/run/ostree-booted"):
            info = distro.detect_bootloader_info()
            self.assertFalse(info["isGrub2"])
            self.assertEqual(info["type"], "ostree-immutable")

        with mock.patch("os.path.exists", return_value=False), \
             mock.patch("os.path.isfile", return_value=False), \
             mock.patch("os.path.isdir", side_effect=lambda p: p == "/boot/loader/entries"):
            info = distro.detect_bootloader_info()
            self.assertFalse(info["isGrub2"])
            self.assertEqual(info["type"], "systemd-boot")

    def test_resolve_font_file_monospace_fallbacks(self) -> None:
        seen_queries: list[str] = []

        def _fake_fc(cmd, **_kwargs) -> str:
            seen_queries.append(cmd[-1])
            if cmd[-1] == "DejaVu Sans Mono":
                return "/tmp/DejaVuSansMono.ttf\n"
            return ""

        with mock.patch("shutil.which", return_value="/usr/bin/fc-match"), \
             mock.patch("subprocess.check_output", side_effect=_fake_fc), \
             mock.patch("os.path.isfile", side_effect=lambda p: p == "/tmp/DejaVuSansMono.ttf"):
            resolved = distro.resolve_font_file("Adwaita Mono", "Regular", monospace=True)
            self.assertEqual(resolved, "/tmp/DejaVuSansMono.ttf")
            self.assertIn("DejaVu Sans Mono", seen_queries)


if __name__ == "__main__":
    unittest.main()
