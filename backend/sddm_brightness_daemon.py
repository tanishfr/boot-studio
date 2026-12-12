#!/usr/bin/env python3
"""Handles hardware brightness keys while an SDDM greeter session is active on seat0."""

from __future__ import annotations

import argparse
import glob
import logging
import os
import signal
import struct
import subprocess
import sys
import time

log = logging.getLogger("boot_studio.brightness_daemon")

EV_KEY = 1
KEY_BRIGHTNESSDOWN = 224
KEY_BRIGHTNESSUP = 225
KEY_VAL_PRESS = 1
KEY_VAL_REPEAT = 2

INPUT_EVENT_FMT = "llHHi"
INPUT_EVENT_SIZE = struct.calcsize(INPUT_EVENT_FMT)

DUP_WINDOW_SEC = 0.08
REPEAT_THROTTLE_SEC = 0.035


def resolve_ctl_bin() -> str:
    env_ctl = os.environ.get("BOOT_STUDIO_BRIGHTNESS_CTL") or os.environ.get("FBS_BRIGHTNESS_CTL_BIN")
    if env_ctl:
        return env_ctl
    installed = "/usr/local/libexec/boot-studio-brightness-ctl"
    if os.path.isfile(installed):
        return installed
    local_ctl = os.path.join(os.path.dirname(os.path.abspath(__file__)), "brightness_ctl.sh")
    return local_ctl if os.path.isfile(local_ctl) else installed


def find_brightness_input_devices(sys_input_root: str = "/sys/class/input") -> list[tuple[str, str]]:
    matches: list[tuple[str, str]] = []
    for event_dir in sorted(glob.glob(os.path.join(sys_input_root, "event*"))):
        key_path = os.path.join(event_dir, "device/capabilities/key")
        name_path = os.path.join(event_dir, "device/name")
        if not os.path.isfile(key_path):
            continue
        try:
            name = ""
            if os.path.isfile(name_path):
                with open(name_path, "r", encoding="utf-8", errors="ignore") as f:
                    name = f.read().strip()
            with open(key_path, "r", encoding="utf-8", errors="ignore") as f:
                raw_words = f.read().strip().split()
            words = [int(w, 16) for w in raw_words]
            words.reverse()
        except (OSError, ValueError):
            continue

        lower_name = name.lower()
        if any(skip in lower_name for skip in ("ydotool", "uinput", "virtual")):
            continue

        has_key = any(
            (code // 64 < len(words)) and bool((words[code // 64] >> (code % 64)) & 1)
            for code in (KEY_BRIGHTNESSDOWN, KEY_BRIGHTNESSUP)
        )
        if has_key:
            matches.append((os.path.join("/dev/input", os.path.basename(event_dir)), name))
    return matches


def decode_brightness_events(raw_bytes: bytes) -> list[tuple[int, int, int]]:
    events: list[tuple[int, int, int]] = []
    usable = len(raw_bytes) - (len(raw_bytes) % INPUT_EVENT_SIZE)
    for offset in range(0, usable, INPUT_EVENT_SIZE):
        _, _, ev_type, ev_code, ev_value = struct.unpack_from(INPUT_EVENT_FMT, raw_bytes, offset)
        if ev_type == EV_KEY and ev_code in (KEY_BRIGHTNESSDOWN, KEY_BRIGHTNESSUP) and ev_value in (KEY_VAL_PRESS, KEY_VAL_REPEAT):
            events.append((ev_type, ev_code, ev_value))
    return events


def run_daemon() -> int:
    import dbus
    import dbus.mainloop.glib
    from gi.repository import GLib

    class GreeterBrightnessDaemon:
        def __init__(self, loop: GLib.MainLoop) -> None:
            self.loop = loop
            self.bus = dbus.SystemBus()
            self.ctl_bin = resolve_ctl_bin()
            self.greeter_active = False
            self.watches: dict[str, tuple[int, int]] = {}
            self.rescan_timer_id: int | None = None
            self.last_press_code: int = -1
            self.last_press_ts: float = 0.0
            self.last_press_dev: str = ""
            self.last_exec_ts: float = 0.0

        def query_greeter_active(self) -> bool:
            try:
                seat_obj = self.bus.get_object("org.freedesktop.login1", "/org/freedesktop/login1/seat/seat0")
                seat_props = dbus.Interface(seat_obj, "org.freedesktop.DBus.Properties")
                active = seat_props.Get("org.freedesktop.login1.Seat", "ActiveSession")
                sid, obj_path = str(active[0]), str(active[1])
                if not sid or obj_path in ("", "/"):
                    return False
                sess_props = dbus.Interface(self.bus.get_object("org.freedesktop.login1", obj_path), "org.freedesktop.DBus.Properties")
                return str(sess_props.Get("org.freedesktop.login1.Session", "Class")) == "greeter"
            except Exception as exc:
                log.debug("Failed querying seat0 ActiveSession: %s", exc)
                return False

        def close_all_watches(self) -> None:
            for dev_node, (fd, watch_id) in list(self.watches.items()):
                GLib.source_remove(watch_id)
                try:
                    os.close(fd)
                except OSError:
                    pass
                del self.watches[dev_node]

        def stop_rescan_timer(self) -> None:
            if self.rescan_timer_id is not None:
                GLib.source_remove(self.rescan_timer_id)
                self.rescan_timer_id = None

        def sync_devices(self) -> bool:
            if not self.greeter_active:
                return False
            wanted = {dev_node for dev_node, _ in find_brightness_input_devices()}
            for stale in [d for d in self.watches if d not in wanted]:
                fd, watch_id = self.watches.pop(stale)
                GLib.source_remove(watch_id)
                try:
                    os.close(fd)
                except OSError:
                    pass
            for dev_node in sorted(wanted):
                if dev_node in self.watches or not os.path.exists(dev_node):
                    continue
                try:
                    fd = os.open(dev_node, os.O_RDONLY | os.O_NONBLOCK)
                except OSError:
                    continue
                watch_id = GLib.io_add_watch(fd, GLib.IO_IN | GLib.IO_ERR | GLib.IO_HUP, self.on_evdev_io, dev_node)
                self.watches[dev_node] = (fd, watch_id)
            return True

        def on_evdev_io(self, fd: int, condition: GLib.IOCondition, dev_node: str) -> bool:
            if condition & (GLib.IO_ERR | GLib.IO_HUP):
                self.watches.pop(dev_node, None)
                try:
                    os.close(fd)
                except OSError:
                    pass
                return False
            try:
                buf = os.read(fd, 4096)
            except BlockingIOError:
                return True
            except OSError:
                self.watches.pop(dev_node, None)
                try:
                    os.close(fd)
                except OSError:
                    pass
                return False
            if self.greeter_active and buf:
                for _, code, val in decode_brightness_events(buf):
                    self.handle_brightness_key(dev_node, code, val)
            return True

        def handle_brightness_key(self, dev_node: str, code: int, val: int) -> None:
            now = time.monotonic()
            is_dup = (
                val == KEY_VAL_PRESS
                and code == self.last_press_code
                and dev_node != self.last_press_dev
                and (now - self.last_press_ts) < DUP_WINDOW_SEC
            )
            if is_dup:
                return
            if val == KEY_VAL_PRESS:
                self.last_press_code, self.last_press_ts, self.last_press_dev = code, now, dev_node
            if (now - self.last_exec_ts) < REPEAT_THROTTLE_SEC:
                return
            self.last_exec_ts = now

            subcmd = "step-down" if code == KEY_BRIGHTNESSDOWN else "step-up"
            try:
                subprocess.run([self.ctl_bin, subcmd, "5"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2, check=False)
            except (OSError, subprocess.SubprocessError) as exc:
                log.warning("Failed adjusting brightness via %s: %s", self.ctl_bin, exc)

        def refresh_session_state(self) -> None:
            now_greeter = self.query_greeter_active()
            if now_greeter == self.greeter_active:
                return
            self.greeter_active = now_greeter
            if self.greeter_active:
                self.sync_devices()
                if self.rescan_timer_id is None:
                    self.rescan_timer_id = GLib.timeout_add_seconds(4, self.sync_devices)
            else:
                self.stop_rescan_timer()
                self.close_all_watches()

        def run(self) -> None:
            self.bus.add_signal_receiver(
                lambda *args, **kwargs: self.refresh_session_state(),
                signal_name="PropertiesChanged",
                dbus_interface="org.freedesktop.DBus.Properties",
                bus_name="org.freedesktop.login1",
                path="/org/freedesktop/login1/seat/seat0",
            )
            for sig in ("SessionNew", "SessionRemoved"):
                self.bus.add_signal_receiver(
                    lambda *args, **kwargs: self.refresh_session_state(),
                    signal_name=sig,
                    dbus_interface="org.freedesktop.login1.Manager",
                    bus_name="org.freedesktop.login1",
                    path="/org/freedesktop/login1",
                )
            self.refresh_session_state()
            for sig in (signal.SIGTERM, signal.SIGINT):
                GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, sig, lambda *_: (self.loop.quit(), False)[1])
            self.loop.run()
            self.stop_rescan_timer()
            self.close_all_watches()

    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    loop = GLib.MainLoop()
    GreeterBrightnessDaemon(loop).run()
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--list-devices", action="store_true")
    args = parser.parse_args()
    if args.list_devices:
        for node, name in find_brightness_input_devices():
            print(f"{node}\t{name}")
        return 0
    return run_daemon()


if __name__ == "__main__":
    sys.exit(main())
