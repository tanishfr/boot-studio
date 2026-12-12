# Boot Studio

**A PySide6 and QtQuick desktop application for customizing SDDM (Qt6) login screens, generating resolution-aware GRUB2 themes, and managing multi-GPU laptop display backlights on Linux.**

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPL--3.0--or--later-blue.svg)](LICENSE)
[![Python 3.10+](https://img.shields.io/badge/Python-3.10%2B-3776ab.svg)](pyproject.toml)
[![Qt6 / PySide6](https://img.shields.io/badge/UI-Qt6%20%2F%20PySide6-41cd52.svg)](requirements.txt)

---

## Overview

Customizing Linux boot and login aesthetics usually requires manually editing `/etc/default/grub`, compiling bitmap `.pf2` fonts, resizing 9-slice panel assets for non-1080p monitors, writing SDDM QML configuration overrides, and diagnosing broken laptop brightness keys across hybrid GPU configurations.

**Boot Studio** unifies these workflows into a single GUI and CLI toolchain. User configurations live safely under XDG user directories (`~/.config/boot-studio/`), previews render non-destructively in user space, and system paths (`/etc/default/grub`, `/boot/grub*/`, `/etc/sddm.conf.d/`, `/usr/share/sddm/themes/`) are modified only on explicit `Apply` via Polkit (`pkexec`) with ownership checks and automatic GRUB rollback protection.

---

## Key Features

- **Presets Gallery**: 7 clean built-in presets (`Observatory Monochrome`, `Frosted Glass Dark`, `Daylight Split Sidebar`, `Editorial Corner`, `Minimal Cardless`, `Midnight Split Dark`, `Monochrome Terminal`) plus user-saved custom snapshots and JSON import/export.
- **Customizable SDDM Qt6 Greeter**:
  - Live interactive preview card synced with 13 layout modes, 11 clock engines, 8 password input styles, avatar framing, card blur/opacity/radius, custom fonts, cursor themes, and dark/daylight modes.
  - Supports static wallpapers, `.gif` avatars/backdrops, and optional looping `.mp4`/`.webm`/`.mkv` video wallpapers (using `QtMultimedia` when available, with automatic `ffmpeg` still poster fallback).
  - Non-destructive preview launcher using `sddm-greeter-qt6 --test-mode`.
  - Safe display-manager switching that checks for `sddm-greeter-qt6` and valid session `.desktop` files first and saves the prior display manager unit for restoration.
- **Resolution-Aware GRUB2 Theme Generator**:
  - Dynamically scales card layout, 9-slice panel borders, icons, and compiled `.pf2` fonts (`grub2-mkfont` / `grub-mkfont`) to match `GRUB_GFXMODE` or the active DRM display output.
  - Composite native-resolution PNG preview renderer (`boot-studio --preview-grub`).
  - Automatic `/etc/default/grub` backups stored in `/var/lib/boot-studio/backups/` with automatic rollback if `grub-mkconfig` fails, plus detection that blocks unsafe writes on immutable OSTree or `systemd-boot` systems.
- **Hardware & Wayland Backlight Utilities (`boot-studio-brightness-ctl`)**:
  - Inspects `/sys/class/drm` internal connectors (`eDP`, `LVDS`, `DSI`) and `/sys/class/backlight` so brightness step adjustments route to the active panel controller across iGPU, hybrid Optimus, and discrete-MUX setups instead of stale disconnected GPU nodes.
  - Optional systemd evdev daemon (`boot-studio-brightness.service`) enabling hardware brightness hotkeys while the SDDM greeter is active.
  - Configures SDDM's `kcminputrc` for `kwin_wayland` NumLock state and cursor theme consistency.

---

## Supported Distributions & Desktop Environments

### Verified Environment
The application, SDDM Qt6 greeter previews, GRUB2 builder, and multi-GPU DRM backlight resolver have been tested live on:
- **Distribution**: Fedora Linux (`dnf`, `grub2-mkconfig`, `grub2-mkfont`, `sddm-greeter-qt6`, `polkit`)
- **Desktop / Compositor**: Wayland (`Hyprland`, `kwin_wayland` greeter session) on `2560x1600` hybrid Intel/NVIDIA hardware

### Other Distributions & Headless Verification
- **Debian 12 (`bookworm`)**: The PySide6 GUI startup (`offscreen`), CLI (`--diagnose`, `--preview-grub`), automated `unittest` suite, and shell/Python syntax checks have been verified on headless Debian 12 via `PySide6` pip wheels. Note that Debian 12 (`Qt 6.4`) and Ubuntu 24.04 package Qt5-only `sddm`, so Qt6 SDDM theme greeter features require **Debian 13+** / **Ubuntu 24.10+** (or `sddm-qt6` on openSUSE, `sddm` on Fedora/Arch).
- **Arch Linux & openSUSE**: [`install.sh`](install.sh) and [`backend/distro.py`](backend/distro.py) include verified package mappings (`sddm-qt6`, `qt6-declarative-imports`, `libQt6Svg6` on openSUSE; `sddm`, `qt6-declarative`, `qt6-svg` on Arch) and GRUB path handling, plus X11 SDDM fallback when `kwin_wayland` is unavailable. Full live-boot installs on Arch and openSUSE have not been executed yet and are provided on a best-effort basis.
- **Bootloaders**: Mutable GRUB2 systems (`/etc/default/grub`, including Fedora/CentOS/Rocky `/boot/efi/EFI/*/grub.cfg` fallbacks) are supported. Systems booting via `systemd-boot` or immutable OSTree/Atomic images are detected cleanly and GRUB writes are disabled safely.

---

## Screenshots

| Presets Gallery | SDDM Login Editor |
|---|---|
| ![Boot Studio Presets Gallery](assets/screenshots/studio-presets.png) | ![Boot Studio SDDM Page](assets/screenshots/studio-sddm.png) |

| GRUB2 Menu Editor | Hardware & Diagnostics |
|---|---|
| ![Boot Studio GRUB2 Page](assets/screenshots/studio-grub.png) | ![Boot Studio Hardware Page](assets/screenshots/studio-hardware.png) |

---

## Dependencies & Requirements

- **Python**: `3.10+`
- **Python packages** (`requirements.txt`): `PySide6 >= 6.6.0`, `Pillow >= 10.0.0`
- **System / Qt6 packages**:
  - Qt6 QML modules: `QtQuick`, `QtQuick.Controls`, `QtQuick.Layouts`, `QtQuick.Shapes`, `QtQuick.Effects` (`Qt >= 6.5`), `QtSvg`, and optional `QtMultimedia`
  - Minimal Linux / headless runtime library: `libegl1` (required by `PySide6` Qt plugins)
  - `sddm` with Qt6 greeter (`sddm-greeter-qt6`)
  - GRUB2 tools (`grub2-tools` / `grub-common`)
  - `polkit` (`pkexec`)
  - `brightnessctl`
  - `ffmpeg` (optional; extracts still frames from video wallpapers for GRUB and video thumbnails)

---

## Installation

Clone the repository and run the installer:

```bash
git clone https://github.com/tanishfr/boot-studio.git
cd boot-studio
./install.sh
```

Installer flags:
- `./install.sh --no-deps` — skip system package manager checks if managing Qt6/Python packages manually.
- `./install.sh -y` — pass non-interactive confirmation flags to `dnf` / `pacman` / `apt-get` / `zypper`.

> **Note:** `./install.sh` copies Boot Studio under `/usr/local/share/boot-studio/`, installs Polkit policy and helper scripts under `/usr/local/libexec/`, and installs the default SDDM theme folder under `/usr/share/sddm/themes/boot-studio/`. It does **not** alter `/etc/default/grub`, `/etc/sddm.conf.d/`, or your active display manager until you click **Apply** in the GUI or run `--apply`.

### Uninstall

```bash
./uninstall.sh
```

This removes Boot Studio system files, strips active Boot Studio entries from `/etc/default/grub` with a timestamped backup and regenerated `grub.cfg`, disables `boot-studio-brightness.service`, and restores any display manager previously switched by Boot Studio. Pass `--purge` to also remove `~/.config/boot-studio` and `~/.local/state/boot-studio`.

---

## Usage & CLI Commands

Launch the graphical application from your application launcher or run:

```bash
boot-studio
```

Available CLI commands:

| Command | Description |
|---|---|
| `boot-studio` | Open the graphical Boot Studio window |
| `boot-studio --preview-sddm` | Stage current SDDM config and launch `sddm-greeter-qt6 --test-mode` |
| `boot-studio --preview-grub` | Render native-resolution GRUB2 composite preview PNG to XDG state dir |
| `boot-studio --preview-grub --open` | Render and open the GRUB2 preview PNG via `xdg-open` |
| `boot-studio --apply <sddm\|grub\|hardware\|all>` | Stage assets and apply settings via `pkexec` |
| `boot-studio --apply <target> --dry-run` | Print planned `/etc/sddm.conf.d`, `/etc/default/grub` diff, and unit changes without `pkexec` |
| `boot-studio --diagnose` | Print DRM panel resolution, backlight scoring, active DM, and GRUB diagnostics |

### Window Manager Brightness Keybinds

To bind `boot-studio-brightness-ctl` on Wayland compositors:

**Hyprland (`~/.config/hypr/hyprland.conf`):**
```ini
bindel = , XF86MonBrightnessUp, exec, /usr/local/libexec/boot-studio-brightness-ctl step-up 5
bindel = , XF86MonBrightnessDown, exec, /usr/local/libexec/boot-studio-brightness-ctl step-down 5
```

**Sway (`~/.config/sway/config`):**
```ini
bindsym --locked XF86MonBrightnessUp exec /usr/local/libexec/boot-studio-brightness-ctl step-up 5
bindsym --locked XF86MonBrightnessDown exec /usr/local/libexec/boot-studio-brightness-ctl step-down 5
```

---

## Configuration & Storage Locations

| Purpose | Path |
|---|---|
| User settings | `~/.config/boot-studio/settings.json` |
| Saved custom presets | `~/.config/boot-studio/presets.json` |
| Staged previews & state | `~/.local/state/boot-studio/` |
| Installed SDDM theme | `/usr/share/sddm/themes/boot-studio/` |
| SDDM configuration drop-in | `/etc/sddm.conf.d/10-boot-studio.conf` |
| Installed GRUB theme | `/boot/grub2/themes/boot-studio/` or `/boot/grub/themes/boot-studio/` |
| GRUB backups & previous DM unit | `/var/lib/boot-studio/backups/`, `/var/lib/boot-studio/previous-dm` |
| Polkit helper & policy | `/usr/local/libexec/boot-studio-apply`, `/usr/share/polkit-1/actions/io.github.tanishfr.bootstudio.policy` |
| Greeter brightness daemon | `/usr/local/libexec/boot-studio-brightness`, `/etc/systemd/system/boot-studio-brightness.service` |

Legacy settings from `~/.config/frosted-boot-studio/` are migrated automatically on first launch.

---

## Development Setup & Testing

You can run Boot Studio directly from a local checkout without system-wide installation:

```bash
git clone https://github.com/tanishfr/boot-studio.git
cd boot-studio
python3 -m pip install -r requirements.txt
./boot-studio
```

Run syntax checks, QML static checks, and the non-destructive unit/integration test suite:

```bash
python3 -m py_compile boot-studio ui/main.py ui/image_provider.py \
  backend/config.py backend/distro.py backend/grub_builder.py \
  backend/media.py backend/presets.py backend/sddm_stage.py \
  backend/sddm_brightness_daemon.py backend/boot-studio-apply tests/*.py

bash -n install.sh uninstall.sh backend/brightness_ctl.sh

QT_QPA_PLATFORM=offscreen python3 -m unittest discover -s tests -v
```

If Qt6 development tools (or `PySide6`) are installed, you can also run QML checks (use `pyside6-qmllint` if `qmllint-qt6` is not in `PATH`):

```bash
qmllint-qt6 -I ui/qml ui/qml/*.qml
qmllint-qt6 -I themes/sddm/boot-studio themes/sddm/boot-studio/*.qml
```

All tests mock root operations, `/etc` targets, systemd calls, and sysfs backlight hierarchies in temporary directories.

---

## Troubleshooting

- **Active login manager is GDM / LightDM (or `sddm-greeter-qt6` is missing)**: Boot Studio does not overwrite your active login manager automatically. Open **Login Screen (SDDM)** to inspect compatibility (`sddm-greeter-qt6` and desktop sessions) and explicitly switch `display-manager.service` with 1-click rollback support saved to `/var/lib/boot-studio/previous-dm`. If `sddm-greeter-qt6` is missing on older Debian/Ubuntu releases (Qt5-only `sddm`) or openSUSE without `sddm-qt6`, Qt6 SDDM themes are unavailable, while the GUI and GRUB2 customizer continue to work.
- **GRUB apply button disabled**: Boot Studio disables GRUB writes automatically when `systemd-boot` or an immutable OSTree root (`/run/ostree-booted`) is detected so boot entries are not broken.
- **Video wallpaper shows static poster in SDDM**: Ensure the `QtMultimedia` QML plugin (`qt6-qtmultimedia` / `qml6-module-qtquick-multimedia` or `qt6-multimedia-ffmpeg`) and `ffmpeg` are installed.
- **Brightness keys stop responding after GPU mode switch**: Run `boot-studio --diagnose` to inspect `/sys/class/drm` connector scoring and ensure `brightnessctl` is installed and bound to `/usr/local/libexec/boot-studio-brightness-ctl`.

---

## Contributing

Contributions, bug reports, and pull requests are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.

---

## License & Attributions

- **Boot Studio**: Licensed under [GPL-3.0-or-later](LICENSE).
- **GRUB OS & Firmware Icons** (`assets/grub-icons/`): Licensed under GPL-3.0.
- **Geometric Password Shapes** (`themes/sddm/boot-studio/shapes/`): Licensed under Apache-2.0 (see [themes/sddm/boot-studio/shapes/LICENSE](themes/sddm/boot-studio/shapes/LICENSE)).
