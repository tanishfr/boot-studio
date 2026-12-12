# Contributing to Boot Studio

Thank you for helping improve Boot Studio!

## Development Environment

1. Clone the repository and ensure **Python 3.10+**, **PySide6**, and **Pillow** are available (see [requirements.txt](requirements.txt)).
2. Launch directly from the repository root without touching system directories:
   ```bash
   ./boot-studio
   ```
3. Run diagnostics or previews safely in user space:
   ```bash
   ./boot-studio --diagnose
   ./boot-studio --preview-grub
   ```

## Coding Standards

- Follow PEP 8 naming and include type annotations on new public Python backend functions.
- Never hardcode user-specific paths or personal data anywhere in code, tests, fixtures, or screenshots. Use `XDG_CONFIG_HOME` / `XDG_STATE_HOME` / `Path.home()` helpers.
- Do not introduce shell command injection paths: use argument arrays with `subprocess.run(..., check=...)`, validate enum/hex/filename inputs, and use `O_NOFOLLOW` or ownership validation across Polkit privilege boundaries in `backend/boot-studio-apply`.
- Keep QML layout sizing compliant with Qt Quick Layouts (`Layout.preferredWidth` / `Layout.preferredHeight`, avoid deprecated `Qt5` compatibility modules).

## Verification Before Opening a Pull Request

Run the test suite and syntax checks locally before committing:

```bash
python3 -m py_compile boot-studio ui/main.py ui/image_provider.py \
  backend/config.py backend/distro.py backend/grub_builder.py \
  backend/media.py backend/presets.py backend/sddm_stage.py \
  backend/sddm_brightness_daemon.py backend/boot-studio-apply tests/*.py
bash -n install.sh uninstall.sh backend/brightness_ctl.sh
QT_QPA_PLATFORM=offscreen python3 -m unittest discover -s tests -v
```

Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `refactor:`, `security:`, `test:`, `docs:`) for commit messages.
