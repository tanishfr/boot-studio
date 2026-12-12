import QtQuick

Rectangle {
    id: miniMonitor
    required property real panelAspect
    required property real maxAvailWidth
    required property string lm
    required property string clkSt
    required property string inpSt
    required property string avSt
    required property string avUrl
    required property bool isGifAvatar
    required property int previewBlurPx
    required property int previewRev
    required property real backgroundDim
    required property bool hudBrackets
    required property bool showClock
    required property bool showDate
    required property bool clock24h
    required property bool showSeconds
    required property int clockSize
    required property string fontFamily
    required property string clockFontFamily
    required property bool hardShadow
    required property bool showCard
    required property int cardWidth
    required property int cardRadius
    required property real cardOpacity
    required property int borderWidth
    required property real borderOpacity
    required property bool showAvatar
    required property bool showUserName
    required property string greetingText
    required property bool useShapePasswordChars
    required property bool isLight
    required property color accentCol
    required property color cardTintCol
    required property color fgCol
    required property color borderCol

    readonly property bool isSplitLeft: lm === "split_left"
    readonly property bool isSplitRight: lm === "split_right"
    readonly property bool isTerminal: lm === "terminal_osc"
    readonly property bool isManga: lm === "manga_editorial"
    readonly property bool isFullSplit: isSplitLeft || isSplitRight || isTerminal
    readonly property bool isCorner: lm === "qylock_corner"
    readonly property bool isQuad: lm === "corners_quad"
    readonly property bool isCyber: lm === "cyber_hud"
    readonly property bool isPixel: lm === "pixel_retro"
    readonly property bool isBrutalist: lm === "brutalist_card"
    readonly property bool isBento: lm === "material_bento"
    readonly property bool isEphemeris: lm === "ephemeris_band"
    readonly property bool isMinimalBar: inpSt === "minimal_bar"

    readonly property int monW: Math.round(Math.min(540, Math.max(310, maxAvailWidth * 0.44)))
    readonly property real ps: Math.min(width / 276.0, height / 168.0)

    implicitWidth: monW
    implicitHeight: Math.round(monW / panelAspect)
    radius: StudioTheme.radiusControl
    clip: true
    color: isLight ? "#eef2f8" : "#090c12"
    border.width: 1
    border.color: StudioTheme.borderStrong

    Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        source: "image://studio/sddm-wallpaper?blur=" + miniMonitor.previewBlurPx + "&rev=" + miniMonitor.previewRev
        cache: false
        smooth: true
    }

    Rectangle {
        anchors.fill: parent
        color: miniMonitor.isLight ? "#f4f7fc" : "#07090e"
        opacity: miniMonitor.backgroundDim
    }

    Item {
        anchors.fill: parent
        anchors.margins: Math.round(6 * miniMonitor.ps)
        visible: miniMonitor.hudBrackets
        Rectangle { anchors.top: parent.top; anchors.left: parent.left; width: Math.round(10 * miniMonitor.ps); height: 1; color: miniMonitor.accentCol }
        Rectangle { anchors.top: parent.top; anchors.left: parent.left; width: 1; height: Math.round(10 * miniMonitor.ps); color: miniMonitor.accentCol }
        Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: Math.round(10 * miniMonitor.ps); height: 1; color: miniMonitor.accentCol }
        Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 1; height: Math.round(10 * miniMonitor.ps); color: miniMonitor.accentCol }
        Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; width: Math.round(10 * miniMonitor.ps); height: 1; color: miniMonitor.accentCol }
        Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; width: 1; height: Math.round(10 * miniMonitor.ps); color: miniMonitor.accentCol }
        Rectangle { anchors.bottom: parent.bottom; anchors.right: parent.right; width: Math.round(10 * miniMonitor.ps); height: 1; color: miniMonitor.accentCol }
        Rectangle { anchors.bottom: parent.bottom; anchors.right: parent.right; width: 1; height: Math.round(10 * miniMonitor.ps); color: miniMonitor.accentCol }
    }

    Item {
        visible: miniMonitor.isEphemeris
        anchors.fill: parent
        z: 2
        Rectangle {
            x: Math.round(8 * miniMonitor.ps)
            y: Math.max(4, Math.round(parent.height * 0.03))
            width: Math.max(20, parent.width - Math.round(16 * miniMonitor.ps))
            height: 1
            color: Qt.rgba(miniMonitor.accentCol.r, miniMonitor.accentCol.g, miniMonitor.accentCol.b, 0.35)
        }
        Rectangle {
            x: Math.round(8 * miniMonitor.ps)
            y: Math.round(parent.height * 0.72)
            width: Math.max(20, parent.width - Math.round(16 * miniMonitor.ps))
            height: 1
            color: Qt.rgba(miniMonitor.accentCol.r, miniMonitor.accentCol.g, miniMonitor.accentCol.b, 0.35)
        }
    }

    Column {
        id: miniClock
        visible: miniMonitor.showClock
        z: 3
        spacing: Math.max(1, Math.round(1 * miniMonitor.ps))
        x: {
            if (miniMonitor.isCorner || miniMonitor.isQuad) return Math.round(12 * miniMonitor.ps);
            if (miniMonitor.isManga) return Math.round(14 * miniMonitor.ps);
            if (miniMonitor.isBento) return Math.round(40 * miniMonitor.ps);
            if (miniMonitor.isFullSplit) return Math.round(miniCard.x + (miniCard.width - width) / 2);
            return Math.round((parent.width - width) / 2);
        }
        y: {
            if (miniMonitor.isQuad) return Math.round(10 * miniMonitor.ps);
            if (miniMonitor.isCorner) return parent.height - height - Math.round(12 * miniMonitor.ps);
            if (miniMonitor.isBento) return Math.round((parent.height - height) / 2);
            if (miniMonitor.isFullSplit) return Math.round(14 * miniMonitor.ps);
            if (miniMonitor.isEphemeris) return Math.round(8 * miniMonitor.ps);
            if (miniMonitor.isManga) return Math.round(22 * miniMonitor.ps);
            return Math.round(10 * miniMonitor.ps);
        }

        Text {
            visible: miniMonitor.showDate && miniMonitor.clkSt !== "vertical_hero" && miniMonitor.clkSt !== "pixel_stacked_duo"
            anchors.horizontalCenter: (miniMonitor.isCorner || miniMonitor.isQuad || miniMonitor.isManga || miniMonitor.isBento) ? undefined : parent.horizontalCenter
            text: (miniMonitor.clkSt === "cyber_telemetry" || miniMonitor.clkSt === "terminal_prompt" || miniMonitor.clkSt === "ephemeris_chart") ? "[ SYS_CLK // DEC.12 ]" : "Friday, Dec 12"
            color: (miniMonitor.clkSt === "cyber_telemetry" || miniMonitor.clkSt === "terminal_prompt" || miniMonitor.clkSt === "ephemeris_chart") ? miniMonitor.accentCol : Qt.rgba(miniMonitor.fgCol.r, miniMonitor.fgCol.g, miniMonitor.fgCol.b, 0.85)
            font.pixelSize: Math.max(7, Math.round(6 * miniMonitor.ps))
            font.family: (miniMonitor.clkSt === "cyber_telemetry" || miniMonitor.clkSt === "retro_crt" || miniMonitor.clkSt === "terminal_prompt" || miniMonitor.clkSt === "tape_reel" || miniMonitor.clkSt === "ephemeris_chart") ? "monospace" : miniMonitor.fontFamily
        }
        Text {
            anchors.horizontalCenter: (miniMonitor.isCorner || miniMonitor.isQuad || miniMonitor.isManga || miniMonitor.isBento) ? undefined : parent.horizontalCenter
            text: (miniMonitor.clkSt === "vertical_hero" || miniMonitor.clkSt === "pixel_stacked_duo")
                  ? "09\n41"
                  : ((miniMonitor.clock24h ? "21:41" : "9:41")
                    + (miniMonitor.showSeconds ? ":08" : "")
                    + (miniMonitor.clock24h || miniMonitor.clkSt !== "stacked_sans" ? "" : " PM"))
            lineHeight: 0.85
            horizontalAlignment: (miniMonitor.isCorner || miniMonitor.isQuad || miniMonitor.isManga || miniMonitor.isBento) ? Text.AlignLeft : Text.AlignHCenter
            color: miniMonitor.clkSt === "pixel_stacked_duo" ? miniMonitor.accentCol : miniMonitor.fgCol
            font.pixelSize: Math.round((12 + (miniMonitor.clockSize - 42) * 0.13) * miniMonitor.ps)
            font.weight: (miniMonitor.clkSt === "editorial_giant" || miniMonitor.clkSt === "minimal_line" || miniMonitor.clkSt === "orbital_ring") ? Font.Light : Font.Bold
            font.family: miniMonitor.clkSt === "cyber_telemetry" || miniMonitor.clkSt === "retro_crt" || miniMonitor.clkSt === "terminal_prompt" || miniMonitor.clkSt === "tape_reel" || miniMonitor.clkSt === "ephemeris_chart" ? "monospace" : miniMonitor.clockFontFamily
        }
        Rectangle {
            visible: miniMonitor.clkSt === "ephemeris_chart"
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(56 * miniMonitor.ps)
            height: 1
            color: Qt.rgba(miniMonitor.accentCol.r, miniMonitor.accentCol.g, miniMonitor.accentCol.b, 0.55)
        }
    }

    Rectangle {
        visible: (miniMonitor.isPixel || miniMonitor.isBrutalist || miniMonitor.hardShadow) && miniMonitor.showCard && !miniMonitor.isFullSplit
        x: miniCard.x + Math.round(3 * miniMonitor.ps); y: miniCard.y + Math.round(3 * miniMonitor.ps)
        width: miniCard.width; height: miniCard.height
        radius: miniCard.radius
        color: Qt.rgba(0, 0, 0, 0.85)
    }

    Rectangle {
        id: miniCard
        width: miniMonitor.isFullSplit
               ? Math.round((86 + (miniMonitor.cardWidth - 270) * 0.13) * miniMonitor.ps)
               : (miniMonitor.isMinimalBar ? Math.round(124 * miniMonitor.ps) : Math.round((88 + (miniMonitor.cardWidth - 270) * 0.22) * miniMonitor.ps))
        height: miniMonitor.isFullSplit
            ? parent.height
            : Math.round((miniMonitor.isMinimalBar
                ? 24
                : (miniMonitor.isEphemeris && (!miniMonitor.showAvatar || miniMonitor.avSt === "hidden")
                    ? 32
                    : (miniMonitor.isCorner || miniMonitor.isQuad ? 54 : 74))) * miniMonitor.ps)
        x: {
            if (miniMonitor.isSplitLeft || miniMonitor.isTerminal) return 0;
            if (miniMonitor.isSplitRight) return parent.width - width;
            if (miniMonitor.isCorner) return parent.width - width - Math.round(10 * miniMonitor.ps);
            if (miniMonitor.isQuad || miniMonitor.isManga) return Math.round(12 * miniMonitor.ps);
            if (miniMonitor.isBento) return Math.round(parent.width * 0.52);
            return Math.round((parent.width - width) / 2);
        }
        y: {
            if (miniMonitor.isFullSplit) return 0;
            if (miniMonitor.isCorner || miniMonitor.isQuad) return parent.height - height - Math.round(10 * miniMonitor.ps);
            if (miniMonitor.isEphemeris) return Math.min(parent.height - height - Math.round(12 * miniMonitor.ps), Math.round(parent.height * 0.74));
            if (miniMonitor.isManga) return Math.round(68 * miniMonitor.ps);
            if (miniMonitor.isBento) return Math.round((parent.height - height) / 2);
            return Math.round((parent.height - height) / 2 + (miniMonitor.showClock ? Math.round(14 * miniMonitor.ps) : 0));
        }
        radius: (miniMonitor.isFullSplit || miniMonitor.isPixel || miniMonitor.isTerminal) ? 0 : ((miniMonitor.isCyber || miniMonitor.isManga || miniMonitor.isEphemeris) ? Math.round(2 * miniMonitor.ps) : (miniMonitor.isMinimalBar ? Math.round(8 * miniMonitor.ps) : Math.round(miniMonitor.cardRadius * 0.38 * miniMonitor.ps)))
        color: miniMonitor.showCard
               ? Qt.rgba(miniMonitor.cardTintCol.r, miniMonitor.cardTintCol.g, miniMonitor.cardTintCol.b, miniMonitor.cardOpacity)
               : "transparent"
        border.width: miniMonitor.showCard ? Math.max(1, miniMonitor.borderWidth) : 0
        border.color: Qt.rgba(miniMonitor.borderCol.r, miniMonitor.borderCol.g, miniMonitor.borderCol.b, miniMonitor.borderOpacity)

        Rectangle {
            visible: miniMonitor.isPixel && miniMonitor.showCard && !miniMonitor.isFullSplit && !miniMonitor.isMinimalBar
            anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
            height: Math.round(6 * miniMonitor.ps); color: miniMonitor.accentCol
        }

        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: miniMonitor.isFullSplit && miniMonitor.showClock ? Math.round(14 * miniMonitor.ps) : 0
            spacing: Math.round(3 * miniMonitor.ps)

            Rectangle {
                visible: !miniMonitor.isMinimalBar && miniMonitor.showAvatar && miniMonitor.avSt !== "hidden"
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.round((miniMonitor.avSt === "inline_chip" ? 13 : (miniMonitor.avSt === "square_badge" ? 18 : 20)) * miniMonitor.ps)
                height: width; radius: width / 2; clip: true
                color: "#1b2434"; border.width: 1; border.color: miniMonitor.accentCol

                Image { anchors.fill: parent; visible: !miniMonitor.isGifAvatar; fillMode: Image.PreserveAspectCrop; source: miniMonitor.avUrl; smooth: true }
                AnimatedImage { anchors.fill: parent; visible: miniMonitor.isGifAvatar; fillMode: Image.PreserveAspectCrop; source: miniMonitor.avUrl; playing: true }
            }

            Text {
                visible: !miniMonitor.isMinimalBar && (miniMonitor.showUserName || miniMonitor.greetingText.length > 0)
                anchors.horizontalCenter: parent.horizontalCenter
                text: miniMonitor.greetingText || "User"
                color: miniMonitor.fgCol; font.pixelSize: Math.max(7, Math.round(7 * miniMonitor.ps)); font.weight: Font.DemiBold
                elide: Text.ElideRight; width: Math.round(82 * miniMonitor.ps); horizontalAlignment: Text.AlignHCenter
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.round((miniMonitor.isMinimalBar ? 108 : 72) * miniMonitor.ps)
                height: Math.round((miniMonitor.inpSt === "underline" ? 11 : 13) * miniMonitor.ps)
                radius: (miniMonitor.inpSt === "underline" || miniMonitor.inpSt === "retro_bevel" || miniMonitor.inpSt === "terminal_line") ? 0 : (miniMonitor.inpSt === "cyber_bracket" ? Math.round(2 * miniMonitor.ps) : Math.round(6 * miniMonitor.ps))
                color: (miniMonitor.inpSt === "underline" || miniMonitor.isMinimalBar) ? "transparent" : (miniMonitor.isLight ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.12))
                border.width: (miniMonitor.inpSt === "underline" || miniMonitor.isMinimalBar) ? 0 : 1
                border.color: miniMonitor.accentCol

                Rectangle { visible: miniMonitor.inpSt === "underline"; anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right; height: 1; color: miniMonitor.accentCol }

                Row {
                    anchors.centerIn: parent; spacing: Math.round(3 * miniMonitor.ps)
                    Repeater {
                        model: miniMonitor.useShapePasswordChars ? ["✦", "◆", "●", "▲", "✿"] : ["•", "•", "•", "•", "•"]
                        delegate: Text { required property string modelData; text: modelData; color: miniMonitor.fgCol; font.pixelSize: Math.max(6, Math.round(6 * miniMonitor.ps)) }
                    }
                }
            }
        }
    }
}
