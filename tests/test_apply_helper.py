"""Tests for privileged apply helper validation, GRUB update safety, and tree copy."""

from __future__ import annotations

import importlib.machinery
import importlib.util
import json
import os
import tempfile
import unittest
from unittest import mock

from backend import config


def _load_apply_module():
    path = os.path.join(config.REPO_ROOT, "backend/boot-studio-apply")
    loader = importlib.machinery.SourceFileLoader("boot_studio_apply", path)
    spec = importlib.util.spec_from_loader("boot_studio_apply", loader)
    assert spec is not None and spec.loader is not None
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


apply_helper = _load_apply_module()


class ApplyHelperTests(unittest.TestCase):
    def test_resolve_caller_staged_file_rejects_outside_paths(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            cfg_dir = os.path.join(tmp, ".config/boot-studio")
            os.makedirs(cfg_dir)
            valid_cfg = os.path.join(cfg_dir, "settings.json")
            with open(valid_cfg, "w", encoding="utf-8") as f:
                json.dump({"activePreset": "frosted-dark"}, f)

            outside_cfg = os.path.join(tmp, "evil.json")
            with open(outside_cfg, "w", encoding="utf-8") as f:
                json.dump({"activePreset": "evil"}, f)

            uid = os.getuid()
            with mock.patch.object(apply_helper, "caller_home_and_uid", return_value=(tmp, uid)):
                loaded, home, caller_uid = apply_helper.resolve_caller_staged_file(valid_cfg)
                self.assertEqual(loaded["activePreset"], "frosted-dark")
                self.assertEqual(home, tmp)
                self.assertEqual(caller_uid, uid)

                with self.assertRaises(PermissionError):
                    apply_helper.resolve_caller_staged_file(outside_cfg)

    def test_copy_validated_tree_filters_extensions_and_symlinks(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            src = os.path.join(tmp, "src")
            dst = os.path.join(tmp, "dst")
            os.makedirs(src)
            with open(os.path.join(src, "Main.qml"), "w", encoding="utf-8") as f:
                f.write("import QtQuick\nItem {}\n")
            with open(os.path.join(src, "malicious.sh"), "w", encoding="utf-8") as f:
                f.write("#!/bin/sh\n")
            os.symlink("/etc/passwd", os.path.join(src, "passwd.conf"))

            with mock.patch("os.chown"):
                apply_helper.copy_validated_tree(src, dst, expected_uid=os.getuid())

            self.assertTrue(os.path.isfile(os.path.join(dst, "Main.qml")))
            self.assertFalse(os.path.exists(os.path.join(dst, "malicious.sh")))
            self.assertFalse(os.path.exists(os.path.join(dst, "passwd.conf")))

    def test_update_etc_default_grub_preserves_comments_and_rotates_backups(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            grub_def = os.path.join(tmp, "grub")
            bak_dir = os.path.join(tmp, "backups")
            with open(grub_def, "w", encoding="utf-8") as f:
                f.write(
                    "# Comment header\n"
                    "GRUB_TIMEOUT=10\n"
                    "RUB_TIMEOUT=5\n"
                    'GRUB_THEME="/old/theme.txt"\n'
                    "GRUB_SAVEDEFAULT=true\n"
                    "#GRUB_DISABLE_OS_PROBER=true\n"
                )
            desired = [
                ("GRUB_TIMEOUT", "5"),
                ("GRUB_THEME", '"/boot/grub2/themes/boot-studio/theme.txt"'),
                ("GRUB_DISABLE_OS_PROBER", "false"),
            ]
            bak = apply_helper.update_etc_default_grub(
                desired,
                remove_keys={"GRUB_SAVEDEFAULT"},
                grub_default_path=grub_def,
                backup_dir=bak_dir,
            )
            self.assertTrue(os.path.isfile(bak))
            self.assertTrue(os.path.isfile(os.path.join(bak_dir, "grub.orig")))
            with open(grub_def, "r", encoding="utf-8") as f:
                out = f.read()
            self.assertIn("# Comment header", out)
            self.assertIn("GRUB_TIMEOUT=5", out)
            self.assertEqual(out.count("GRUB_TIMEOUT="), 1)
            self.assertNotIn("\nRUB_TIMEOUT=", "\n" + out)
            self.assertNotIn("GRUB_SAVEDEFAULT", out)
            self.assertIn('GRUB_THEME="/boot/grub2/themes/boot-studio/theme.txt"', out)
            self.assertIn("GRUB_DISABLE_OS_PROBER=false", out)

    def test_switch_dm_refuses_when_sddm_qt6_missing(self) -> None:
        with mock.patch("shutil.which", side_effect=lambda b: "/usr/bin/systemctl" if b == "systemctl" else None):
            with self.assertRaises(RuntimeError):
                apply_helper.switch_display_manager("switch-dm-sddm", {}, "/tmp", os.getuid())

    def test_apply_sddm_guards_optional_plasma_keyboard(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            staged = os.path.join(tmp, ".local/state/boot-studio/sddm/boot-studio")
            dest_theme = os.path.join(tmp, "dest_theme")
            dropin = os.path.join(tmp, "etc_sddm/10-boot-studio.conf")
            legacy_dropin = os.path.join(tmp, "etc_sddm/10-macos-frosted.conf")
            os.makedirs(os.path.dirname(legacy_dropin), exist_ok=True)
            with open(legacy_dropin, "w", encoding="utf-8") as f:
                f.write("[Theme]\nCurrent=macos-frosted\n")
            os.makedirs(staged, exist_ok=True)
            with open(os.path.join(staged, "Main.qml"), "w", encoding="utf-8") as f:
                f.write("import QtQuick\nItem {}\n")

            cfg = {"sddm": {"cursorTheme": "Bibata-Modern-Ice", "enableHiDPI": True, "numlock": "on"}, "hardware": {}}
            uid = os.getuid()

            def _fake_which(with_pkb: bool):
                def _which(bin_name: str) -> str | None:
                    if bin_name in {"sddm", "sddm-greeter-qt6", "kwin_wayland"}:
                        return f"/usr/bin/{bin_name}"
                    if with_pkb and bin_name == "plasma-keyboard":
                        return "/usr/bin/plasma-keyboard"
                    return None
                return _which

            with mock.patch.object(apply_helper, "SDDM_DEST_THEME", dest_theme), \
                 mock.patch.object(apply_helper, "SDDM_DROPIN", dropin), \
                 mock.patch.object(apply_helper, "_sync_sddm_kcminputrc", return_value=None), \
                 mock.patch("os.chown"):
                with mock.patch("shutil.which", side_effect=_fake_which(False)):
                    apply_helper.apply_sddm(cfg, tmp, uid)
                self.assertFalse(os.path.exists(legacy_dropin))
                with open(dropin, "r", encoding="utf-8") as f:
                    conf_without = f.read()
                self.assertIn("CompositorCommand=", conf_without)
                self.assertIn("kwin_wayland --drm", conf_without)
                self.assertNotIn("plasma-keyboard", conf_without)

                with mock.patch("shutil.which", side_effect=_fake_which(True)):
                    apply_helper.apply_sddm(cfg, tmp, uid)
                with open(dropin, "r", encoding="utf-8") as f:
                    conf_with = f.read()
                self.assertIn("--inputmethod plasma-keyboard", conf_with)

    def test_switch_dm_updates_and_restores_debian_default_dm(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            def_dm = os.path.join(tmp, "etc_X11/default-display-manager")
            prev_dm = os.path.join(tmp, "var_lib/previous-dm")
            prev_def_dm = os.path.join(tmp, "var_lib/previous-default-dm")
            legacy_dm = os.path.join(tmp, "var_lib/legacy-dm")
            os.makedirs(os.path.dirname(def_dm), exist_ok=True)
            with open(def_dm, "w", encoding="utf-8") as f:
                f.write("/usr/sbin/gdm3\n")

            which_bins = {"systemctl", "sddm", "sddm-greeter-qt6"}
            with mock.patch.object(apply_helper, "DEBIAN_DEFAULT_DM", def_dm), \
                 mock.patch.object(apply_helper, "PREV_DM_STATE", prev_dm), \
                 mock.patch.object(apply_helper, "PREV_DEFAULT_DM_STATE", prev_def_dm), \
                 mock.patch.object(apply_helper, "LEGACY_PREV_DM_STATE", legacy_dm), \
                 mock.patch.object(apply_helper, "_unit_exists", return_value=True), \
                 mock.patch.object(apply_helper, "_has_desktop_session", return_value=True), \
                 mock.patch.object(apply_helper, "apply_sddm"), \
                 mock.patch("os.path.islink", return_value=True), \
                 mock.patch("os.path.realpath", return_value="/lib/systemd/system/gdm3.service"), \
                 mock.patch("subprocess.run") as mock_run, \
                 mock.patch("shutil.which", side_effect=lambda b: f"/usr/bin/{b}" if b in which_bins else None):
                apply_helper.switch_display_manager("switch-dm-sddm", {}, tmp, os.getuid())
                self.assertTrue(mock_run.called)
                with open(def_dm, "r", encoding="utf-8") as f:
                    self.assertEqual(f.read().strip(), "/usr/bin/sddm")
                with open(prev_def_dm, "r", encoding="utf-8") as f:
                    self.assertEqual(f.read().strip(), "/usr/sbin/gdm3")

                apply_helper.switch_display_manager("switch-dm-restore", {}, tmp, os.getuid())
                with open(def_dm, "r", encoding="utf-8") as f:
                    self.assertEqual(f.read().strip(), "/usr/sbin/gdm3")
                self.assertFalse(os.path.exists(prev_def_dm))
                self.assertFalse(os.path.exists(prev_dm))

    def test_main_refuses_non_root(self) -> None:
        if os.geteuid() != 0:
            self.assertEqual(apply_helper.main(), 1)


if __name__ == "__main__":
    unittest.main()
