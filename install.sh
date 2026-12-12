#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="/usr/local/share/boot-studio"
LIBEXEC_DIR="/usr/local/libexec"
BIN_DIR="/usr/local/bin"

INSTALL_DEPS=1
AUTO_YES=0

for arg in "$@"; do
    case "$arg" in
        --no-deps) INSTALL_DEPS=0 ;;
        -y|--yes) AUTO_YES=1 ;;
        -h|--help)
            cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Installs Boot Studio system-wide (/usr/local/share/boot-studio),
Polkit policy, desktop entry, and privileged helpers without overwriting active
GRUB or SDDM configs until you click Apply inside the app (or run --apply).

Options:
  --no-deps   Skip distro package installation check
  -y, --yes   Pass automatic confirmation flags to the package manager
  -h, --help  Show this help text
EOF
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 2
            ;;
    esac
done

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    exec sudo -E bash "$0" "$@"
fi

if [ -e /run/ostree-booted ]; then
    echo "Warning: Immutable OSTree/Atomic OS detected. /usr/share/sddm/themes may be read-only." >&2
fi

install_dependencies() {
    local need_py=0 need_qt_or_tools=0
    python3 -c "import PySide6.QtQuick, PySide6.QtSvg, PIL, dbus; from gi.repository import GLib" >/dev/null 2>&1 || need_py=1
    command -v sddm-greeter-qt6 >/dev/null 2>&1 || need_qt_or_tools=1
    command -v brightnessctl >/dev/null 2>&1 || need_qt_or_tools=1
    command -v pkexec >/dev/null 2>&1 || need_qt_or_tools=1
    if ! command -v grub2-mkfont >/dev/null 2>&1 && ! command -v grub-mkfont >/dev/null 2>&1; then
        need_qt_or_tools=1
    fi

    if [ "$need_py" -eq 0 ] && [ "$need_qt_or_tools" -eq 0 ]; then
        echo "[1/4] Core Python, Qt6, GRUB, and Polkit dependencies already satisfied."
        return 0
    fi

    echo "[1/4] Installing missing dependencies..."
    local yopts=()
    if command -v dnf >/dev/null 2>&1; then
        [ "$AUTO_YES" -eq 1 ] && yopts=(-y)
        dnf install "${yopts[@]}" python3-pyside6 python3-pillow python3-dbus python3-gobject sddm layer-shell-qt qt6-qtsvg qt6-qtdeclarative qt6-qtmultimedia grub2-tools brightnessctl polkit
        if ! command -v ffmpeg >/dev/null 2>&1; then
            if dnf -q info ffmpeg >/dev/null 2>&1; then
                dnf install "${yopts[@]}" ffmpeg || true
            else
                dnf install "${yopts[@]}" ffmpeg-free || true
            fi
        fi
    elif command -v pacman >/dev/null 2>&1; then
        [ "$AUTO_YES" -eq 1 ] && yopts=(--noconfirm)
        pacman -S --needed "${yopts[@]}" pyside6 python-pillow python-dbus python-gobject sddm layer-shell-qt qt6-svg qt6-declarative qt6-multimedia-ffmpeg grub brightnessctl ffmpeg polkit
    elif command -v apt-get >/dev/null 2>&1; then
        [ "$AUTO_YES" -eq 1 ] && yopts=(-y)
        apt-get update
        apt-get install "${yopts[@]}" python3-pil python3-dbus python3-gi sddm grub-common brightnessctl ffmpeg libegl1 || true
        if apt-cache show polkitd >/dev/null 2>&1; then
            apt-get install "${yopts[@]}" polkitd || true
        elif apt-cache show policykit-1 >/dev/null 2>&1; then
            apt-get install "${yopts[@]}" policykit-1 || true
        fi
        for pkg in \
            libqt6svg6 \
            libxcb-cursor0 \
            liblayershellqtinterface6 \
            qml6-module-qtquick-controls \
            qml6-module-qtquick-layouts \
            qml6-module-qtquick-shapes \
            qml6-module-qtquick-effects \
            qml6-module-qtmultimedia; do
            if apt-cache show "$pkg" >/dev/null 2>&1; then
                apt-get install "${yopts[@]}" "$pkg" || true
            else
                echo "Note: Optional package '$pkg' is not available in this apt repository; skipping." >&2
            fi
        done
        apt-get install "${yopts[@]}" python3-pyside6.qtcore python3-pyside6.qtgui python3-pyside6.qtqml python3-pyside6.qtquick python3-pyside6.qtquickcontrols2 python3-pyside6.qtsvg python3-pyside6.qtwidgets || {
            echo "Note: If python3-pyside6 apt packages are unavailable on this release, install via:" >&2
            echo "  python3 -m pip install --break-system-packages -r $SCRIPT_DIR/requirements.txt" >&2
        }
        if ! command -v sddm-greeter-qt6 >/dev/null 2>&1; then
            echo "Note: sddm-greeter-qt6 is not packaged in this Debian/Ubuntu release (Qt5 sddm only)." >&2
            echo "      Boot Studio GUI and GRUB2 customization work normally; Qt6 SDDM themes require sddm >= 0.21 (Debian 13+ / Ubuntu 24.10+)." >&2
        fi
    elif command -v zypper >/dev/null 2>&1; then
        [ "$AUTO_YES" -eq 1 ] && yopts=(-y)
        zypper install "${yopts[@]}" python3-pyside6 python3-Pillow python3-dbus-python python3-gobject sddm-qt6 layer-shell-qt6 qt6-declarative-imports libQt6Svg6 qt6-multimedia-imports grub2 brightnessctl ffmpeg polkit
    else
        echo "Warning: Could not detect dnf/pacman/apt-get/zypper. Please install PySide6, Pillow, Qt6 Quick/Effects, sddm, grub2 tools, and polkit manually." >&2
    fi
}

if [ "$INSTALL_DEPS" -eq 1 ]; then
    install_dependencies
else
    echo "[1/4] Skipping dependency check (--no-deps)."
fi

echo "[2/4] Copying Boot Studio files to $DATA_DIR..."
rm -rf "$DATA_DIR" /usr/local/share/frosted-boot-studio
mkdir -p "$DATA_DIR"
for item in assets backend themes ui desktop LICENSE requirements.txt README.md boot-studio; do
    if [ -e "$SCRIPT_DIR/$item" ]; then
        cp -a "$SCRIPT_DIR/$item" "$DATA_DIR/"
    fi
done
find "$DATA_DIR" -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
chown -R root:root "$DATA_DIR"
chmod -R a+rX "$DATA_DIR"
chmod 755 "$DATA_DIR/boot-studio"

echo "[3/4] Installing launcher, Polkit policy, and privileged helpers..."
mkdir -p "$BIN_DIR" "$LIBEXEC_DIR" \
    /etc/systemd/system \
    /usr/share/polkit-1/actions \
    /usr/local/share/applications \
    /usr/local/share/icons/hicolor/scalable/apps \
    /usr/share/sddm/themes

rm -f "$BIN_DIR/frosted-boot-studio" \
    "$LIBEXEC_DIR/fbs-apply" "$LIBEXEC_DIR/fbs-brightness-ctl" "$LIBEXEC_DIR/fbs-sddm-brightness" \
    /usr/share/polkit-1/actions/io.github.tanishfr.frostedboot.policy \
    /usr/local/share/applications/frosted-boot-studio.desktop \
    /usr/local/share/icons/hicolor/scalable/apps/frosted-boot-studio.svg

ln -sf "$DATA_DIR/boot-studio" "$BIN_DIR/boot-studio"
install -m 755 "$DATA_DIR/backend/boot-studio-apply" "$LIBEXEC_DIR/boot-studio-apply"
install -m 755 "$DATA_DIR/backend/brightness_ctl.sh" "$LIBEXEC_DIR/boot-studio-brightness-ctl"
install -m 755 "$DATA_DIR/backend/sddm_brightness_daemon.py" "$LIBEXEC_DIR/boot-studio-brightness"
install -m 644 "$DATA_DIR/backend/sddm-brightness.service" /etc/systemd/system/boot-studio-brightness.service
install -m 644 "$DATA_DIR/desktop/io.github.tanishfr.bootstudio.policy" /usr/share/polkit-1/actions/io.github.tanishfr.bootstudio.policy
install -m 644 "$DATA_DIR/desktop/boot-studio.desktop" /usr/local/share/applications/boot-studio.desktop
install -m 644 "$DATA_DIR/assets/ui-icons/sliders.svg" /usr/local/share/icons/hicolor/scalable/apps/boot-studio.svg

# Install default SDDM theme directory additively without altering /etc/sddm.conf.d
rm -rf /usr/share/sddm/themes/boot-studio
cp -a "$DATA_DIR/themes/sddm/boot-studio" /usr/share/sddm/themes/boot-studio
chown -R root:root /usr/share/sddm/themes/boot-studio
chmod -R a+rX /usr/share/sddm/themes/boot-studio

echo "[4/4] Refreshing systemd, icons, desktop database, and SELinux contexts..."
if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/local/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f /usr/local/share/icons/hicolor || true
fi
if command -v restorecon >/dev/null 2>&1; then
    restorecon -RF "$DATA_DIR" "$LIBEXEC_DIR"/boot-studio* /etc/systemd/system/boot-studio-brightness.service /usr/share/sddm/themes/boot-studio /usr/share/polkit-1/actions/io.github.tanishfr.bootstudio.policy || true
fi

echo
echo "Boot Studio installed successfully!"
echo "Launch the GUI from your app menu or run: boot-studio"
echo "Existing GRUB & SDDM configs were NOT modified yet — click Apply inside the app when ready."
