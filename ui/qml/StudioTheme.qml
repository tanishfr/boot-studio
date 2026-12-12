pragma Singleton
import QtQuick

QtObject {
    id: t

    // Driven from studio.cfg.studio in Main.qml
    property string appearance: "oled" // oled | slate | daylight | editorial | terminal
    property color rawAccent: "#cfd6e3"
    // Ensure pale pearl accents maintain crisp WCAG contrast when paired with Daylight Paper
    readonly property color accent: (isLight && (0.299 * rawAccent.r + 0.587 * rawAccent.g + 0.114 * rawAccent.b) > 0.62)
                                    ? "#2f3847"
                                    : rawAccent
    property real uiScale: 1.0

    readonly property bool isOled: appearance === "oled"
    readonly property bool isLight: appearance === "daylight"
    readonly property bool isSlate: appearance === "slate"
    readonly property bool isEditorial: appearance === "editorial"
    readonly property bool isTerminal: appearance === "terminal"
    readonly property bool isCapsular: isOled || isLight || isSlate

    // Matte Solid Surfaces (zero frost, zero transparency haze)
    readonly property color bgWindow: {
        if (isLight) return "#eef0f4";
        if (isSlate) return "#121418";
        if (isEditorial) return "#0e0e0f";
        if (isTerminal) return "#080b09";
        return "#0b0b0c"; // oled matte charcoal
    }
    readonly property color bgSidebar: bgWindow
    readonly property color bgWorkspace: {
        if (isLight) return "#f7f8fb";
        if (isSlate) return "#171a20";
        if (isEditorial) return "#131315";
        if (isTerminal) return "#0c100d";
        return "#121214";
    }
    // Individual separated row-card background (#1b1b1e in OLED Settings)
    readonly property color bgRowCard: {
        if (isLight) return "#ffffff";
        if (isSlate) return "#20242c";
        if (isEditorial) return "#1a1a1d";
        if (isTerminal) return "#111914";
        return "#1b1b1e";
    }
    readonly property color bgRowHover: {
        if (isLight) return "#f1f3f7";
        if (isSlate) return "#262b35";
        if (isEditorial) return "#222226";
        if (isTerminal) return "#16201a";
        return "#212125";
    }
    readonly property color bgCard: bgRowCard
    readonly property color bgCardElevated: {
        if (isLight) return "#eef1f6";
        if (isSlate) return "#272c36";
        if (isEditorial) return "#222226";
        if (isTerminal) return "#152019";
        return "#232429";
    }
    readonly property color bgControl: {
        if (isLight) return "#e7ebf2";
        if (isSlate) return "#282e39";
        if (isEditorial) return "#242429";
        if (isTerminal) return "#17241c";
        return "#25262b";
    }
    readonly property color bgControlHover: {
        if (isLight) return "#dce2ec";
        if (isSlate) return "#313845";
        if (isEditorial) return "#2d2d33";
        if (isTerminal) return "#1e3025";
        return "#2e3036";
    }
    readonly property color bgNavActive: {
        if (isLight) return "#dfe4ee";
        if (isSlate) return "#2d3340";
        if (isEditorial) return "#27272c";
        if (isTerminal) return "#192a1f";
        return "#2b2d33";
    }
    readonly property color bgCode: isLight ? "#edf0f5" : "#0a0b0d"
    readonly property color bgScrim: isLight ? Qt.rgba(0.08, 0.10, 0.14, 0.36) : Qt.rgba(0.0, 0.0, 0.0, 0.68)

    // Clean Ultra-Subtle Borders
    readonly property color borderSubtle: {
        if (isLight) return "#dfe3ec";
        if (isSlate) return "#2c323e";
        if (isEditorial) return "#2d2d33";
        if (isTerminal) return "#203426";
        return "#222226";
    }
    readonly property color borderStrong: {
        if (isLight) return "#c3cad7";
        if (isSlate) return "#3d4554";
        if (isEditorial) return "#48484f";
        if (isTerminal) return "#33543d";
        return "#34363d";
    }
    readonly property color divider: isLight ? "#e5e8f0" : "#1f2025"

    // Typography Colors
    readonly property color textPrimary: isLight ? "#151921" : (isTerminal ? "#e4f7e9" : "#f0f1f4")
    readonly property color textSecondary: isLight ? "#556072" : (isTerminal ? "#8eb59a" : "#9598a2")
    readonly property color textMuted: isLight ? "#7d8797" : (isTerminal ? "#61846b" : "#6f727b")
    readonly property color codeText: isLight ? "#243b6b" : (isTerminal ? "#8ef0ac" : "#c5d4e8")

    // Accent & Semantic Tokens
    readonly property real accentLum: (0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b)
    readonly property color accentTextOn: accentLum > 0.56 ? "#121316" : "#ffffff"
    readonly property color accentSoftBg: isOled ? "#2b2d33" : Qt.rgba(accent.r, accent.g, accent.b, isLight ? 0.14 : 0.16)
    readonly property color accentSoftBorder: isOled ? "#3b3e47" : Qt.rgba(accent.r, accent.g, accent.b, isLight ? 0.38 : 0.42)

    readonly property color success: isLight ? "#1b7a4f" : "#6ad9a1"
    readonly property color successBg: isLight ? "#e5f5ed" : "#16261e"
    readonly property color warning: isLight ? "#9d5b08" : "#e5b567"
    readonly property color warningBg: isLight ? "#fbf0df" : "#262016"
    readonly property color danger: isLight ? "#c4313d" : "#ef7682"
    readonly property color dangerBg: isLight ? "#fbe7e9" : "#2b181b"

    // Radii System
    readonly property int radiusWorkspace: isEditorial ? 6 : (isTerminal ? 6 : 16)
    readonly property int radiusCard: isEditorial ? 4 : (isTerminal ? 4 : 16)
    readonly property int radiusRow: isEditorial ? 4 : (isTerminal ? 4 : 14)
    readonly property int radiusControl: isEditorial ? 3 : (isTerminal ? 3 : 17)
    readonly property int radiusPill: isEditorial ? 3 : (isTerminal ? 3 : 18)
    readonly property string monoFont: "monospace"
}
