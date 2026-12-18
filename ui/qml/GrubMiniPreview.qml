import QtQuick

Rectangle {
    id: grubMiniMonitor
    required property real grubAspect
    required property real maxAvailWidth
    required property bool isFrosted
    required property string presetTheme
    required property int previewBlurPx
    required property int previewRev
    required property string gStyle
    required property bool isLight
    required property real backgroundDim
    required property bool hudBrackets
    required property bool showTitle
    required property string titleText
    required property string titleColor
    required property string titleFont
    required property int titleSize
    required property bool showCard
    required property int cardTopPct
    required property int cardWidthPct
    required property int cardHeightPct
    required property int cardRadius
    required property real cardOpacity
    required property real borderOpacity
    required property color tintCol
    required property color borderCol
    required property color accentCol
    required property int itemSpacing
    required property int itemHeight
    required property string selectionStyle
    required property bool showAccentBar
    required property bool showIcons
    required property string itemFont
    required property int itemFontSize
    required property string selectedItemColor
    required property string itemColor
    required property bool showTimeoutLabel
    required property string timeoutText
    required property bool showHintBar
    required property string hintText

    readonly property int monW: Math.round(Math.min(540, Math.max(310, maxAvailWidth * 0.44)))
    readonly property real ps: Math.min(width / 276.0, height / 168.0)

    function miniCardX(mw, cw) {
        const pad = Math.round(16 * ps);
        if (gStyle === "split_left") return pad;
        if (gStyle === "split_right") return Math.max(pad, mw - cw - pad);
        return Math.round((mw - cw) / 2);
    }

    implicitWidth: monW
    implicitHeight: Math.round(monW / grubAspect)
    radius: StudioTheme.radiusControl
    clip: true
    color: isFrosted ? (isLight ? "#eef2f8" : "#090c12") : (presetTheme === "vimix" ? "#f4f6f9" : "#121318")
    border.width: 1
    border.color: StudioTheme.borderStrong

    Image {
        visible: grubMiniMonitor.isFrosted
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        source: "image://studio/grub-wallpaper?blur=" + grubMiniMonitor.previewBlurPx + "&rev=" + grubMiniMonitor.previewRev
        cache: false
        smooth: true
    }

    Rectangle {
        visible: grubMiniMonitor.isFrosted
        anchors.fill: parent
        color: grubMiniMonitor.isLight ? "#f4f7fc" : "#06080d"
        opacity: grubMiniMonitor.backgroundDim
    }

    Item {
        anchors.fill: parent
        anchors.margins: Math.round(6 * grubMiniMonitor.ps)
        visible: grubMiniMonitor.isFrosted && grubMiniMonitor.hudBrackets
        Rectangle { anchors.top: parent.top; anchors.left: parent.left; width: Math.round(10 * grubMiniMonitor.ps); height: 1; color: grubMiniMonitor.accentCol }
        Rectangle { anchors.top: parent.top; anchors.left: parent.left; width: 1; height: Math.round(10 * grubMiniMonitor.ps); color: grubMiniMonitor.accentCol }
        Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: Math.round(10 * grubMiniMonitor.ps); height: 1; color: grubMiniMonitor.accentCol }
        Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 1; height: Math.round(10 * grubMiniMonitor.ps); color: grubMiniMonitor.accentCol }
        Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; width: Math.round(10 * grubMiniMonitor.ps); height: 1; color: grubMiniMonitor.accentCol }
        Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; width: 1; height: Math.round(10 * grubMiniMonitor.ps); color: grubMiniMonitor.accentCol }
        Rectangle { anchors.bottom: parent.bottom; anchors.right: parent.right; width: Math.round(10 * grubMiniMonitor.ps); height: 1; color: grubMiniMonitor.accentCol }
        Rectangle { anchors.bottom: parent.bottom; anchors.right: parent.right; width: 1; height: Math.round(10 * grubMiniMonitor.ps); color: grubMiniMonitor.accentCol }
    }

    Column {
        visible: !grubMiniMonitor.isFrosted
        anchors.centerIn: parent
        spacing: Math.round(6 * grubMiniMonitor.ps)
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: grubMiniMonitor.presetTheme.toUpperCase() + " PRESET"
            color: grubMiniMonitor.presetTheme === "vimix" ? "#20242c" : "#eef3fb"
            font.pixelSize: Math.round(11 * grubMiniMonitor.ps); font.weight: Font.Bold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Use 'Render Full Preview' to inspect exact installed theme artwork"
            color: grubMiniMonitor.presetTheme === "vimix" ? "#545b68" : "#9aa6ba"
            font.pixelSize: Math.max(8, Math.round(8 * grubMiniMonitor.ps))
            width: Math.round(210 * grubMiniMonitor.ps)
            wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
        }
    }

    Text {
        visible: grubMiniMonitor.isFrosted && grubMiniMonitor.showTitle
        x: miniCard.x + Math.round((miniCard.width - width) / 2)
        y: Math.max(Math.round((grubMiniMonitor.cardTopPct < 14 ? 4 : 8) * grubMiniMonitor.ps), miniCard.y - Math.round((grubMiniMonitor.cardTopPct < 14 ? 11 : 18) * grubMiniMonitor.ps))
        text: grubMiniMonitor.titleText
        color: grubMiniMonitor.titleColor
        font.family: grubMiniMonitor.titleFont
        font.pixelSize: Math.max(6, Math.min(Math.round((grubMiniMonitor.cardTopPct < 14 ? 7 : 14) * grubMiniMonitor.ps), Math.round(grubMiniMonitor.titleSize * 0.24 * grubMiniMonitor.ps)))
        font.weight: Font.Bold
    }

    Item {
        visible: grubMiniMonitor.isFrosted && grubMiniMonitor.gStyle === "ephemeris_band"
        anchors.fill: parent
        Rectangle {
            x: Math.round(8 * grubMiniMonitor.ps)
            y: Math.max(3, Math.round(parent.height * 0.025))
            width: Math.max(20, parent.width - Math.round(16 * grubMiniMonitor.ps))
            height: 1
            color: Qt.rgba(grubMiniMonitor.accentCol.r, grubMiniMonitor.accentCol.g, grubMiniMonitor.accentCol.b, 0.35)
        }
        Rectangle {
            x: Math.round(8 * grubMiniMonitor.ps)
            y: Math.round(parent.height * 0.745)
            width: Math.max(20, parent.width - Math.round(16 * grubMiniMonitor.ps))
            height: 1
            color: Qt.rgba(grubMiniMonitor.accentCol.r, grubMiniMonitor.accentCol.g, grubMiniMonitor.accentCol.b, 0.35)
        }
    }

    Rectangle {
        visible: grubMiniMonitor.isFrosted && grubMiniMonitor.gStyle === "pixel_crt" && grubMiniMonitor.showCard
        x: miniCard.x + Math.round(3 * grubMiniMonitor.ps); y: miniCard.y + Math.round(3 * grubMiniMonitor.ps); width: miniCard.width; height: miniCard.height; color: Qt.rgba(0, 0, 0, 0.85)
    }

    Rectangle {
        id: miniCard
        visible: grubMiniMonitor.isFrosted
        clip: true
        x: grubMiniMonitor.miniCardX(grubMiniMonitor.width, width)
        y: Math.round(grubMiniMonitor.height * grubMiniMonitor.cardTopPct / 100.0)
        width: Math.round(grubMiniMonitor.width * grubMiniMonitor.cardWidthPct / 100.0)
        height: Math.round(grubMiniMonitor.height * grubMiniMonitor.cardHeightPct / 100.0)
        radius: (grubMiniMonitor.gStyle === "pixel_crt" || grubMiniMonitor.gStyle === "cyber_hud" || grubMiniMonitor.gStyle === "ephemeris_band") ? Math.round(2 * grubMiniMonitor.ps) : Math.round(grubMiniMonitor.cardRadius * 0.32 * grubMiniMonitor.ps)
        color: grubMiniMonitor.showCard
               ? Qt.rgba(grubMiniMonitor.tintCol.r, grubMiniMonitor.tintCol.g, grubMiniMonitor.tintCol.b, grubMiniMonitor.cardOpacity)
               : "transparent"
        border.width: grubMiniMonitor.showCard ? 1 : 0
        border.color: Qt.rgba(grubMiniMonitor.borderCol.r, grubMiniMonitor.borderCol.g, grubMiniMonitor.borderCol.b, grubMiniMonitor.borderOpacity)

        Column {
            anchors.fill: parent; anchors.margins: Math.round(5 * grubMiniMonitor.ps)
            readonly property real compactRatio: grubMiniMonitor.cardHeightPct < 29 ? (grubMiniMonitor.cardHeightPct / 30.0) : 1.0
            spacing: Math.max(1, Math.round(grubMiniMonitor.itemSpacing * 0.16 * compactRatio * grubMiniMonitor.ps))

            Repeater {
                model: ["Linux (Latest Kernel)", "Fallback Initramfs", "Windows Boot Manager", "UEFI Firmware Settings"]
                delegate: Rectangle {
                    id: rowItem
                    required property string modelData
                    required property int index
                    width: parent.width
                    height: Math.max(6, Math.round(grubMiniMonitor.itemHeight * 0.17 * parent.compactRatio * grubMiniMonitor.ps))
                    radius: (grubMiniMonitor.gStyle === "pixel_crt" || grubMiniMonitor.gStyle === "cyber_hud" || grubMiniMonitor.gStyle === "ephemeris_band") ? 1 : Math.round(4 * grubMiniMonitor.ps)
                    color: {
                        if (rowItem.index !== 0) return "transparent";
                        const st = grubMiniMonitor.selectionStyle;
                        if (st === "solid_accent") return grubMiniMonitor.accentCol;
                        if (st === "glass_neutral") return grubMiniMonitor.isLight ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.14);
                        return Qt.rgba(grubMiniMonitor.accentCol.r, grubMiniMonitor.accentCol.g, grubMiniMonitor.accentCol.b, 0.25);
                    }
                    border.width: rowItem.index === 0 ? 1 : 0
                    border.color: rowItem.index === 0 ? grubMiniMonitor.accentCol : "transparent"

                    Rectangle {
                        visible: rowItem.index === 0 && grubMiniMonitor.showAccentBar
                        width: Math.max(2, Math.round(2 * grubMiniMonitor.ps)); height: parent.height - Math.round(4 * grubMiniMonitor.ps); radius: 1
                        anchors { left: parent.left; leftMargin: Math.round(3 * grubMiniMonitor.ps); verticalCenter: parent.verticalCenter }
                        color: grubMiniMonitor.selectionStyle === "solid_accent" ? "#ffffff" : grubMiniMonitor.accentCol
                    }

                    Text {
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: Math.round((grubMiniMonitor.showIcons ? 9 : 6) * grubMiniMonitor.ps) }
                        text: rowItem.modelData
                        font.family: grubMiniMonitor.itemFont
                        font.pixelSize: Math.max(6, Math.round(grubMiniMonitor.itemFontSize * 0.23 * grubMiniMonitor.ps))
                        color: rowItem.index === 0 ? grubMiniMonitor.selectedItemColor : grubMiniMonitor.itemColor
                    }
                }
            }
        }
    }

    Text {
        visible: grubMiniMonitor.isFrosted && grubMiniMonitor.showTimeoutLabel
        x: miniCard.x + Math.round((miniCard.width - width) / 2)
        y: miniCard.y + miniCard.height + Math.round(5 * grubMiniMonitor.ps)
        text: grubMiniMonitor.timeoutText
        color: grubMiniMonitor.isLight ? "#2a3444" : Qt.rgba(0.84, 0.89, 0.96, 0.78)
        font.pixelSize: Math.max(6, Math.round(6 * grubMiniMonitor.ps))
    }

    Rectangle {
        visible: grubMiniMonitor.isFrosted && grubMiniMonitor.showHintBar
        anchors {
            bottom: parent.bottom
            bottomMargin: grubMiniMonitor.gStyle === "ephemeris_band" ? Math.round(grubMiniMonitor.height * 0.16) : Math.round(7 * grubMiniMonitor.ps)
            horizontalCenter: parent.horizontalCenter
        }
        width: Math.min(grubMiniMonitor.width - Math.round(24 * grubMiniMonitor.ps), hintPreviewText.implicitWidth + Math.round(14 * grubMiniMonitor.ps))
        height: Math.round(12 * grubMiniMonitor.ps)
        radius: (grubMiniMonitor.gStyle === "pixel_crt" || grubMiniMonitor.gStyle === "cyber_hud" || grubMiniMonitor.gStyle === "ephemeris_band") ? Math.round(2 * grubMiniMonitor.ps) : Math.round(6 * grubMiniMonitor.ps)
        color: grubMiniMonitor.isLight ? Qt.rgba(1, 1, 1, 0.75) : Qt.rgba(0.08, 0.11, 0.16, 0.72)
        border.width: 1
        border.color: grubMiniMonitor.isLight ? Qt.rgba(0, 0, 0, 0.15) : Qt.rgba(1, 1, 1, 0.16)

        Text {
            id: hintPreviewText
            anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: Math.round(4 * grubMiniMonitor.ps) }
            text: grubMiniMonitor.hintText
            color: grubMiniMonitor.isLight ? "#1b2330" : Qt.rgba(0.86, 0.91, 0.97, 0.85)
            font.pixelSize: Math.max(6, Math.round(5.5 * grubMiniMonitor.ps))
            elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
        }
    }
}
