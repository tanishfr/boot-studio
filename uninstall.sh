#!/usr/bin/env bash
set -euo pipefail

PURGE=0
for arg in "$@"; do
    case "$arg" in
        --purge) PURGE=1 ;;
        -h|--help)
            cat <<'EOF'
Usage: ./uninstall.sh [--purge]

Cleanly removes Boot Studio, restores GRUB safely if boot-studio/macos-frosted
was active, restores previous DM if switched, removes SDDM drop-ins and services.
  --purge  Also remove per-user XDG config/state directories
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

echo "[1/4] Disabling boot-studio brightness service..."
if command -v systemctl >/dev/null 2>&1; then
    systemctl disable --now boot-studio-brightness.service 2>/dev/null || true
    systemctl disable --now fbs-sddm-brightness.service 2>/dev/null || true
fi

echo "[2/4] Restoring /etc/default/grub cleanly if Boot Studio GRUB theme is active..."
if [ -f /etc/default/grub ] && grep -qE "boot-studio|macos-frosted" /etc/default/grub; then
    cp /etc/default/grub "/etc/default/grub.bak.uninstall.$(date +%Y%m%d_%H%M%S)"
    grep -vE "boot-studio|macos-frosted" /etc/default/grub > /etc/default/grub.tmp
    mv /etc/default/grub.tmp /etc/default/grub
    chmod 644 /etc/default/grub
    if command -v grub2-mkconfig >/dev/null 2>&1 && [ -d /boot/grub2 ]; then
        GRUB2_CFG="/boot/grub2/grub.cfg"
        if [ ! -f "$GRUB2_CFG" ]; then
            for efi_cfg in /boot/efi/EFI/fedora/grub.cfg /boot/efi/EFI/centos/grub.cfg /boot/efi/EFI/rocky/grub.cfg; do
                if [ -f "$efi_cfg" ]; then
                    GRUB2_CFG="$efi_cfg"
                    break
                fi
            done
        fi
        grub2-mkconfig -o "$GRUB2_CFG" || true
    elif command -v grub-mkconfig >/dev/null 2>&1 && [ -d /boot/grub ]; then
        grub-mkconfig -o /boot/grub/grub.cfg || true
    fi
fi

rm -rf /boot/grub2/themes/boot-studio /boot/grub/themes/boot-studio \
    /boot/grub2/themes/macos-frosted /boot/grub/themes/macos-frosted

echo "[3/4] Restoring previous display manager if switched & removing system files..."
for prev_file in /var/lib/boot-studio/previous-dm /var/lib/frosted-boot-studio/previous-dm; do
    if [ -f "$prev_file" ] && command -v systemctl >/dev/null 2>&1; then
        PREV_DM="$(tr -d '[:space:]' < "$prev_file")"
        if [ -n "$PREV_DM" ] && [ "$PREV_DM" != "sddm.service" ]; then
            systemctl disable sddm.service 2>/dev/null || true
            systemctl enable --force "$PREV_DM" 2>/dev/null || true
            PREV_SHORT="${PREV_DM%.service}"
            if command -v update-alternatives >/dev/null 2>&1 && [ -e "/usr/lib/X11/displaymanagers/$PREV_SHORT" ]; then
                update-alternatives --set default-displaymanager "/usr/lib/X11/displaymanagers/$PREV_SHORT" 2>/dev/null || true
            fi
        fi
    fi
done
if [ -f /var/lib/boot-studio/previous-default-dm ] && [ -f /etc/X11/default-display-manager ]; then
    PREV_DEF_DM="$(tr -d '[:space:]' < /var/lib/boot-studio/previous-default-dm)"
    if [ -n "$PREV_DEF_DM" ]; then
        printf '%s\n' "$PREV_DEF_DM" > /etc/X11/default-display-manager
    fi
fi
rm -rf /var/lib/boot-studio /var/lib/frosted-boot-studio
rm -f /usr/local/bin/boot-studio /usr/local/bin/frosted-boot-studio
rm -f /usr/local/libexec/boot-studio-apply /usr/local/libexec/boot-studio-brightness-ctl /usr/local/libexec/boot-studio-brightness \
    /usr/local/libexec/fbs-apply /usr/local/libexec/fbs-brightness-ctl /usr/local/libexec/fbs-sddm-brightness
rm -f /etc/systemd/system/boot-studio-brightness.service /etc/systemd/system/fbs-sddm-brightness.service
rm -f /etc/sddm.conf.d/10-boot-studio.conf /etc/sddm.conf.d/10-frosted-boot-studio.conf /etc/sddm.conf.d/10-macos-frosted.conf
rm -f /usr/share/polkit-1/actions/io.github.tanishfr.bootstudio.policy /usr/share/polkit-1/actions/io.github.tanishfr.frostedboot.policy
rm -f /usr/local/share/applications/boot-studio.desktop /usr/local/share/applications/frosted-boot-studio.desktop
rm -f /usr/local/share/icons/hicolor/scalable/apps/boot-studio.svg /usr/local/share/icons/hicolor/scalable/apps/frosted-boot-studio.svg
rm -rf /usr/share/sddm/themes/boot-studio /usr/share/sddm/themes/macos-frosted \
    /usr/local/share/boot-studio /usr/local/share/frosted-boot-studio

if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/local/share/applications || true
fi

if [ "$PURGE" -eq 1 ]; then
    echo "[4/4] Removing user config and state (--purge)..."
    TARGET_HOME="$HOME"
    if [ -n "${SUDO_USER:-}" ] && id "$SUDO_USER" >/dev/null 2>&1; then
        TARGET_HOME="$(getent passwd "$SUDO_USER" | cut -d: -f6)"
    fi
    rm -rf "$TARGET_HOME/.config/boot-studio" "$TARGET_HOME/.local/state/boot-studio" \
        "$TARGET_HOME/.config/frosted-boot-studio" "$TARGET_HOME/.local/state/frosted-boot-studio"
else
    echo "[4/4] Kept user configuration under ~/.config/boot-studio (pass --purge to delete)."
fi

echo "Boot Studio uninstalled cleanly."
