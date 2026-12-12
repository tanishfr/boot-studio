# Changelog

All notable changes to Boot Studio are documented in this file.

## [Unreleased / 0.1.0]

### Added
- Standalone PySide6 + QtQuick desktop interface with presets gallery, SDDM customization, GRUB2 theme builder, hardware diagnostics, and CLI tools.
- Modularized QML interface (`ui/qml/`) and self-contained Qt6 SDDM theme components (`themes/sddm/boot-studio/`).
- Automated `unittest` test suite covering configuration validation, legacy XDG migration, preset management, DRM resolution/backlight probing, GRUB2/SDDM staging, Polkit helper security checks, CLI flags, and offscreen QML instantiation.
- GitHub Actions CI workflow (`.github/workflows/ci.yml`), `pyproject.toml`, `CONTRIBUTING.md`, and issue/PR templates.

### Changed
- Consolidated configuration validation and atomic file writes inside `backend/config.py`.
- Extracted shared media resolution and `ffmpeg` video frame extraction into `backend/media.py`.
- Simplified built-in presets to 6 core presets stored declaratively in `assets/presets.json`.
- Replaced `OpacityMask` / `DropShadow` Qt5 compatibility usage in the SDDM theme with native `QtQuick.Effects.MultiEffect`.
- Executed `--apply all` via a single `pkexec` invocation and rotated `/etc/default/grub` backups into `/var/lib/boot-studio/backups/`.

### Fixed
- Bound `PasswordShapeChars` foreground, highlight, selection, and caret colors so password glyphs remain readable in light SDDM themes.
- Hardened `copy_validated_tree()` in `backend/boot-studio-apply` against TOCTOU symlink swaps using `O_NOFOLLOW` and `os.fstat`.
- Added strict argument validation and missing-tool checks to `backend/brightness_ctl.sh` and proper file-handle closing in `backend/distro.py`.
- Fixed non-blocking hardware subprocessing and thread-safe image cache locking in `ui/main.py` and `ui/image_provider.py`.
