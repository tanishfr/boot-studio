"""Tests for multi-GPU sysfs backlight selection and evdev brightness daemon helpers."""

from __future__ import annotations

import os
import struct
import subprocess
import tempfile
import unittest

from backend import config, sddm_brightness_daemon

CTL_SH = os.path.join(config.REPO_ROOT, "backend/brightness_ctl.sh")


def _make_fake_sysfs(root: str, *, mode: str) -> None:
    drm = os.path.join(root, "class/drm")
    bl = os.path.join(root, "class/backlight")
    dev_root = os.path.join(root, "devices")
    os.makedirs(drm)
    os.makedirs(bl)

    igpu = os.path.join(dev_root, "pci-igpu")
    dgpu = os.path.join(dev_root, "pci-dgpu")
    drv_i915 = os.path.join(root, "bus/pci/drivers/i915")
    drv_nv = os.path.join(root, "bus/pci/drivers/nvidia")
    os.makedirs(igpu)
    os.makedirs(dgpu)
    os.makedirs(drv_i915)
    os.makedirs(drv_nv)
    os.symlink(drv_i915, os.path.join(igpu, "driver"))
    os.symlink(drv_nv, os.path.join(dgpu, "driver"))

    # card1-eDP-1 under iGPU
    edp1 = os.path.join(igpu, "drm/card1/card1-eDP-1")
    os.makedirs(edp1)
    os.symlink(edp1, os.path.join(drm, "card1-eDP-1"))
    os.symlink(os.path.join(igpu, "drm/card1"), os.path.join(edp1, "device"))

    # card0-eDP-2 under dGPU
    edp2 = os.path.join(dgpu, "drm/card0/card0-eDP-2")
    os.makedirs(edp2)
    os.symlink(edp2, os.path.join(drm, "card0-eDP-2"))
    os.symlink(os.path.join(dgpu, "drm/card0"), os.path.join(edp2, "device"))

    def _write_conn(cdir: str, status: str, enabled: str) -> None:
        with open(os.path.join(cdir, "status"), "w", encoding="utf-8") as f:
            f.write(status + "\n")
        with open(os.path.join(cdir, "enabled"), "w", encoding="utf-8") as f:
            f.write(enabled + "\n")

    def _add_bl(name: str, bl_type: str, target_dev: str, cur: int = 100, mx: int = 400) -> None:
        bdir = os.path.join(bl, name)
        os.makedirs(bdir)
        os.symlink(target_dev, os.path.join(bdir, "device"))
        for fn, val in (("type", bl_type), ("brightness", str(cur)), ("max_brightness", str(mx))):
            with open(os.path.join(bdir, fn), "w", encoding="utf-8") as f:
                f.write(val + "\n")

    if mode == "hybrid_igpu_active":
        _write_conn(edp1, "connected", "enabled")
        _write_conn(edp2, "disconnected", "disabled")
        _add_bl("intel_backlight", "raw", edp1, cur=150, mx=496)
        _add_bl("nvidia_0", "raw", edp2, cur=50, mx=100)
    elif mode == "dgpu_mux_active":
        _write_conn(edp1, "disconnected", "disabled")
        _write_conn(edp2, "connected", "enabled")
        _add_bl("intel_backlight", "raw", edp1, cur=150, mx=496)
        _add_bl("nvidia_wmi_ec_backlight", "firmware", os.path.join(dev_root, "wmi"), cur=50, mx=100)
        os.makedirs(os.path.join(dev_root, "wmi"), exist_ok=True)


class BrightnessTests(unittest.TestCase):
    def test_hybrid_selects_active_igpu_and_mux_selects_dgpu(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            _make_fake_sysfs(tmp, mode="hybrid_igpu_active")
            res = subprocess.run([CTL_SH, "--sysfs-root", tmp, "device"], capture_output=True, text=True, check=True)
            self.assertEqual(res.stdout.strip(), "intel_backlight")

        with tempfile.TemporaryDirectory() as tmp:
            _make_fake_sysfs(tmp, mode="dgpu_mux_active")
            res = subprocess.run([CTL_SH, "--sysfs-root", tmp, "device"], capture_output=True, text=True, check=True)
            self.assertEqual(res.stdout.strip(), "nvidia_wmi_ec_backlight")

    def test_missing_sysfs_and_invalid_args_fail_cleanly(self) -> None:
        bad_arg = subprocess.run([CTL_SH, "--sysfs-root"], capture_output=True, text=True)
        self.assertEqual(bad_arg.returncode, 2)

        bad_pct = subprocess.run([CTL_SH, "--sysfs-root", "/tmp", "step-up", "abc"], capture_output=True, text=True)
        self.assertEqual(bad_pct.returncode, 2)

        with tempfile.TemporaryDirectory() as tmp:
            res = subprocess.run([CTL_SH, "--sysfs-root", tmp, "device"], capture_output=True, text=True)
            self.assertEqual(res.returncode, 1)
            dbg = subprocess.run([CTL_SH, "--sysfs-root", tmp, "debug"], capture_output=True, text=True)
            self.assertEqual(dbg.returncode, 1)
            self.assertIn("Selected: none (score=-1, max=-1)", dbg.stdout)

    def test_daemon_finds_input_devices_and_decodes_events(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ev0 = os.path.join(tmp, "event0/device/capabilities")
            ev1 = os.path.join(tmp, "event1/device/capabilities")
            os.makedirs(ev0)
            os.makedirs(ev1)
            # Bitmask with bits 224 & 225 set in 4x64-bit MSB-first hex words -> word idx 0 (bits 192..255)
            mask = hex((1 << (224 - 192)) | (1 << (225 - 192)))[2:]
            with open(os.path.join(ev0, "key"), "w", encoding="utf-8") as f:
                f.write(f"{mask} 0 0 0\n")
            with open(os.path.join(ev0, "../name"), "w", encoding="utf-8") as f:
                f.write("AT Translated Set 2 keyboard\n")

            with open(os.path.join(ev1, "key"), "w", encoding="utf-8") as f:
                f.write(f"{mask} 0 0 0\n")
            with open(os.path.join(ev1, "../name"), "w", encoding="utf-8") as f:
                f.write("ydotool virtual device\n")

            found = sddm_brightness_daemon.find_brightness_input_devices(tmp)
            self.assertEqual(found, [("/dev/input/event0", "AT Translated Set 2 keyboard")])

        pkt = (
            struct.pack(sddm_brightness_daemon.INPUT_EVENT_FMT, 0, 0, 1, 224, 1)
            + struct.pack(sddm_brightness_daemon.INPUT_EVENT_FMT, 0, 0, 1, 28, 1)
            + struct.pack(sddm_brightness_daemon.INPUT_EVENT_FMT, 0, 0, 1, 225, 2)
        )
        decoded = sddm_brightness_daemon.decode_brightness_events(pkt)
        self.assertEqual(decoded, [(1, 224, 1), (1, 225, 2)])


if __name__ == "__main__":
    unittest.main()
