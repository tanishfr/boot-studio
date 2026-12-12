#!/usr/bin/env bash
# Mode-agnostic internal display backlight controller for iGPU, Hybrid (Optimus), and dGPU modes.
# Dynamically inspects /sys/class/drm internal connectors (eDP/LVDS/DSI) and /sys/class/backlight
# so inactive GPU stubs (e.g., nvidia_0 when i915 drives eDP-1, or intel_backlight when NVIDIA
# owns the MUX) are automatically ignored.
set -euo pipefail

SYSFS_ROOT="${BOOT_STUDIO_SYSFS_ROOT:-${FBS_BRIGHTNESS_SYSFS_ROOT:-/sys}}"
BACKLIGHT_DIR="$SYSFS_ROOT/class/backlight"
DRM_DIR="$SYSFS_ROOT/class/drm"

read_one() {
    local file="$1"
    [ -r "$file" ] || return 1
    IFS= read -r _line < "$file" || [ -n "${_line:-}" ] || return 1
    printf '%s' "$_line"
}

resolve_path() {
    local target="$1"
    [ -e "$target" ] || [ -L "$target" ] || return 1
    readlink -f "$target" 2>/dev/null || return 1
}

is_internal_connector() {
    case "$1" in
        card*-eDP-*|card*-LVDS-*|card*-DSI-*) return 0 ;;
        *) return 1 ;;
    esac
}

scan_internal_connectors() {
    CONN_NAMES=()
    CONN_SHORTS=()
    CONN_ENABLED=()
    CONN_STATUS=()
    CONN_REALS=()
    CONN_CARDS=()
    CONN_GPUS=()
    CONN_DRIVERS=()
    ACTIVE_INTERNAL_DRIVER=""
    CONNECTED_INTERNAL_DRIVER=""

    shopt -s nullglob
    local cdir cbase short enabled status creal card gpu drv drv_link
    for cdir in "$DRM_DIR"/card*-*; do
        [ -d "$cdir" ] || continue
        cbase="${cdir##*/}"
        is_internal_connector "$cbase" || continue

        short="${cbase#card*-}"
        enabled="$(read_one "$cdir/enabled" 2>/dev/null || true)"
        status="$(read_one "$cdir/status" 2>/dev/null || true)"
        creal="$(resolve_path "$cdir" 2>/dev/null || printf '%s' "$cdir")"
        card="$(resolve_path "$cdir/device" 2>/dev/null || true)"
        gpu="$(resolve_path "$cdir/device/device" 2>/dev/null || true)"
        if [ -z "$gpu" ] && [ -n "$card" ]; then
            gpu="${card%/drm/card*}"
        fi
        drv=""
        for drv_link in "$gpu/driver" "$card/device/driver"; do
            if [ -n "$drv_link" ] && [ -L "$drv_link" ]; then
                drv="$(basename "$(resolve_path "$drv_link" 2>/dev/null || true)" 2>/dev/null || true)"
                [ -n "$drv" ] && break
            fi
        done

        CONN_NAMES+=("$cbase")
        CONN_SHORTS+=("$short")
        CONN_ENABLED+=("$enabled")
        CONN_STATUS+=("$status")
        CONN_REALS+=("$creal")
        CONN_CARDS+=("$card")
        CONN_GPUS+=("$gpu")
        CONN_DRIVERS+=("$drv")

        if [ "$enabled" = "enabled" ] && [ "$status" = "connected" ] && [ -n "$drv" ]; then
            if [ -z "$ACTIVE_INTERNAL_DRIVER" ] || { [ -n "${TARGET_CONN:-}" ] && [ "$short" = "$TARGET_CONN" ]; }; then
                ACTIVE_INTERNAL_DRIVER="$drv"
            fi
        fi
        if [ "$status" = "connected" ] && [ -n "$drv" ] && [ -z "$CONNECTED_INTERNAL_DRIVER" ]; then
            CONNECTED_INTERNAL_DRIVER="$drv"
        fi
    done
    shopt -u nullglob
}

score_backlight_candidate() {
    local bdir="$1"
    local bname="${bdir##*/}"
    local btype bdev match_state direct_conn exact_target i score reason

    btype="$(read_one "$bdir/type" 2>/dev/null || printf 'raw')"
    bdev="$(resolve_path "$bdir/device" 2>/dev/null || true)"
    match_state=0
    direct_conn=0
    exact_target=0

    for ((i = 0; i < ${#CONN_NAMES[@]}; i++)); do
        local is_conn_owner=0 is_gpu_owner=0
        if { [ -n "$bdev" ] && [ "$bdev" = "${CONN_REALS[$i]}" ]; } || [ -e "$DRM_DIR/${CONN_NAMES[$i]}/$bname" ]; then
            is_conn_owner=1
        elif [ -n "$bdev" ] && { [ "$bdev" = "${CONN_GPUS[$i]}" ] || [ "$bdev" = "${CONN_CARDS[$i]}" ]; }; then
            is_gpu_owner=1
        fi

        if [ "$is_conn_owner" -eq 1 ] || [ "$is_gpu_owner" -eq 1 ]; then
            local state=1
            if [ "${CONN_ENABLED[$i]}" = "enabled" ] && [ "${CONN_STATUS[$i]}" = "connected" ]; then
                state=3
            elif [ "${CONN_STATUS[$i]}" = "connected" ]; then
                state=2
            fi
            [ "$state" -gt "$match_state" ] && match_state="$state"
            [ "$is_conn_owner" -eq 1 ] && direct_conn=1
            if [ -n "${TARGET_CONN:-}" ] && [ "${CONN_SHORTS[$i]}" = "$TARGET_CONN" ] && [ "$state" -eq 3 ]; then
                exact_target=1
            fi
        fi
    done

    local panel_drv="${ACTIVE_INTERNAL_DRIVER:-$CONNECTED_INTERNAL_DRIVER}"
    if [ "$match_state" -eq 3 ]; then
        score=1000; reason="active-internal-panel"
    elif [ "$match_state" -eq 2 ]; then
        score=800; reason="connected-internal-panel"
    elif [ "$match_state" -eq 1 ]; then
        score=50; reason="disconnected-gpu-panel"
    else
        case "$bname" in
            nvidia_wmi_ec_backlight*)
                if [ "$panel_drv" = "nvidia" ]; then score=1150; reason="nvidia-wmi-active"
                elif [ -z "$panel_drv" ]; then score=950; reason="nvidia-wmi-no-drm"
                else score=200; reason="nvidia-wmi-inactive-under-$panel_drv"; fi
                ;;
            *)
                if [ "${#CONN_NAMES[@]}" -eq 0 ]; then
                    case "$btype:$bname" in
                        firmware:*) score=900 ;;
                        platform:*) score=800 ;;
                        *:intel_backlight|*:amdgpu_bl*) score=700 ;;
                        *:nvidia_0) score=600 ;;
                        *) score=400 ;;
                    esac
                    reason="no-drm-fallback-$btype"
                else
                    score=500; reason="firmware-or-platform-$btype"
                fi
                ;;
        esac
    fi

    [ "$exact_target" -eq 1 ] && score=$((score + 50))
    [ "$direct_conn" -eq 1 ] && score=$((score + 20))
    case "$btype" in
        raw) score=$((score + 10)) ;;
        firmware) score=$((score + 5)) ;;
    esac

    printf '%d\t%s\t%s\n' "$score" "$reason" "$btype"
}

detect_device() {
    TARGET_CONN="${1:-}"
    local debug_mode="${2:-0}"
    if [ ! -d "$BACKLIGHT_DIR" ]; then
        [ "$debug_mode" -eq 1 ] && printf 'Selected: none (score=-1, max=-1)\n'
        return 1
    fi
    scan_internal_connectors

    local best_dev="" best_score=-1 best_max=-1
    shopt -s nullglob
    local bdir bname bmax parsed score reason btype
    for bdir in "$BACKLIGHT_DIR"/*; do
        [ -d "$bdir" ] || continue
        bname="${bdir##*/}"
        bmax="$(read_one "$bdir/max_brightness" 2>/dev/null || echo 0)"
        if ! [[ "$bmax" =~ ^[0-9]+$ ]] || [ "$bmax" -le 0 ]; then
            continue
        fi

        parsed="$(score_backlight_candidate "$bdir")"
        IFS=$'\t' read -r score reason btype <<< "$parsed"
        if [ "$debug_mode" -eq 1 ]; then
            local bcur
            bcur="$(read_one "$bdir/brightness" 2>/dev/null || echo "?")"
            printf '  %-24s score=%-4d type=%-8s cur=%-4s max=%-5s reason=%s\n' "$bname" "$score" "$btype" "$bcur" "$bmax" "$reason"
        fi
        if [ "$score" -gt "$best_score" ] || { [ "$score" -eq "$best_score" ] && [ "$bmax" -gt "$best_max" ]; }; then
            best_score="$score"; best_max="$bmax"; best_dev="$bname"
        fi
    done
    shopt -u nullglob

    [ "$debug_mode" -eq 1 ] && printf 'Selected: %s (score=%d, max=%d)\n' "${best_dev:-none}" "$best_score" "$best_max"
    [ -n "$best_dev" ] || return 1
    [ "$debug_mode" -eq 1 ] || printf '%s\n' "$best_dev"
}

require_brightnessctl() {
    if ! command -v brightnessctl >/dev/null 2>&1; then
        echo "brightnessctl is not installed." >&2
        exit 1
    fi
}

if [ "${1:-}" = "--sysfs-root" ]; then
    if [ $# -lt 2 ] || [ -z "${2:-}" ]; then
        echo "Usage: $0 [--sysfs-root DIR] {device|debug|get|max|set VAL|step-up [PCT]|step-down [PCT]}" >&2
        exit 2
    fi
    SYSFS_ROOT="${2%/}"
    BACKLIGHT_DIR="$SYSFS_ROOT/class/backlight"
    DRM_DIR="$SYSFS_ROOT/class/drm"
    shift 2
fi

cmd="${1:-device}"
shift || true
case "$cmd" in
    device) detect_device "${1:-}" 0 ;;
    debug)
        TARGET_CONN="${1:-}"
        scan_internal_connectors
        echo "Internal DRM connectors (activeDriver=${ACTIVE_INTERNAL_DRIVER:-none}):"
        for ((i = 0; i < ${#CONN_NAMES[@]}; i++)); do
            printf '  %-16s short=%-8s enabled=%-8s status=%-12s driver=%s\n' \
                "${CONN_NAMES[$i]}" "${CONN_SHORTS[$i]}" "${CONN_ENABLED[$i]}" "${CONN_STATUS[$i]}" "${CONN_DRIVERS[$i]:-none}"
        done
        echo "Backlight candidates:"
        detect_device "${1:-}" 1
        ;;
    get)
        require_brightnessctl
        dev="$(detect_device "${1:-}" 0)" || exit 1
        brightnessctl -d "$dev" g
        ;;
    max)
        require_brightnessctl
        dev="$(detect_device "${1:-}" 0)" || exit 1
        brightnessctl -d "$dev" m
        ;;
    set)
        val="${1:-}"
        [ -n "$val" ] || { echo "Missing brightness value." >&2; exit 2; }
        require_brightnessctl
        dev="$(detect_device "${2:-}" 0)" || exit 1
        exec brightnessctl -d "$dev" -q s "$val"
        ;;
    step-up)
        pct="${1:-5}"
        if ! [[ "$pct" =~ ^[0-9]+$ ]] || [ "$pct" -lt 1 ] || [ "$pct" -gt 100 ]; then
            echo "Invalid step percentage: $pct" >&2
            exit 2
        fi
        require_brightnessctl
        dev="$(detect_device "${2:-}" 0)" || exit 1
        exec brightnessctl -d "$dev" -q s "${pct}%+"
        ;;
    step-down)
        pct="${1:-5}"
        if ! [[ "$pct" =~ ^[0-9]+$ ]] || [ "$pct" -lt 1 ] || [ "$pct" -gt 100 ]; then
            echo "Invalid step percentage: $pct" >&2
            exit 2
        fi
        require_brightnessctl
        dev="$(detect_device "${2:-}" 0)" || exit 1
        exec brightnessctl -d "$dev" --min-value=1 -q s "${pct}%-"
        ;;
    *) echo "Usage: $0 [--sysfs-root DIR] {device|debug|get|max|set VAL|step-up [PCT]|step-down [PCT]}" >&2; exit 2 ;;
esac
