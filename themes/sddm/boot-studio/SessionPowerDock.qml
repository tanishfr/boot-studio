import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: dockRoot
    required property bool showPowerButtons
    required property bool showSessionSelector
    required property string powerStyle
    required property bool isPreviewMode
    required property bool isCorner
    required property bool isManga
    required property bool isQuad
    required property bool isLight
    required property bool isTerminal
    required property real rootWidth
    required property string fontMain
    required property color fgColor
    required property color accentColor
    required property color borderTintColor
    required property string currentSessionName
    required property bool sessionMenuOpen
    required property string suspendLabel
    required property string rebootLabel
    required property string shutdownLabel
    required property bool canSuspend
    required property bool canReboot
    required property bool canPowerOff

    signal triggerPower(string action)
    signal toggleSessionMenu()

    readonly property int dockAlign: (isCorner || isManga) ? Qt.AlignLeft : (isQuad ? Qt.AlignRight : Qt.AlignHCenter)

    visible: showPowerButtons || showSessionSelector
    spacing: 10

    // --- Variant 1: Round Icon Circles ---
    RowLayout {
        visible: dockRoot.showPowerButtons && dockRoot.powerStyle === "macos_pills"
        Layout.alignment: dockRoot.dockAlign
        spacing: dockRoot.isCorner ? 14 : Math.min(24, Math.max(10, Math.round(dockRoot.rootWidth * 0.025)))

        Repeater {
            model: [
                { icon: "bedtime", label: dockRoot.suspendLabel, capable: dockRoot.canSuspend, action: "suspend" },
                { icon: "restart_alt", label: dockRoot.rebootLabel, capable: dockRoot.canReboot, action: "reboot" },
                { icon: "power_settings_new", label: dockRoot.shutdownLabel, capable: dockRoot.canPowerOff, action: "poweroff" }
            ]
            delegate: Column {
                id: macPwrCol
                required property var modelData
                visible: dockRoot.isPreviewMode || Boolean(modelData.capable)
                spacing: 5
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: dockRoot.isCorner ? 38 : 44
                    height: dockRoot.isCorner ? 38 : 44
                    radius: width / 2
                    color: dockRoot.isLight
                        ? (pwrMacMa.containsMouse ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(1, 1, 1, 0.62))
                        : (pwrMacMa.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0.08, 0.10, 0.14, 0.54))
                    border.width: 1
                    border.color: dockRoot.isLight ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.18)
                    VectorIcon { anchors.centerIn: parent; size: dockRoot.isCorner ? 17 : 20; color: dockRoot.fgColor; name: macPwrCol.modelData.icon }
                    MouseArea {
                        id: pwrMacMa
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: dockRoot.triggerPower(macPwrCol.modelData.action)
                    }
                }
                Text {
                    visible: !dockRoot.isCorner
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.family: dockRoot.fontMain
                    font.pixelSize: 11
                    color: Qt.rgba(dockRoot.fgColor.r, dockRoot.fgColor.g, dockRoot.fgColor.b, 0.78)
                    text: macPwrCol.modelData.label
                }
            }
        }
    }

    // --- Variant 2: Cyber Tabs / Retro Keys / Minimal Text ---
    RowLayout {
        visible: (dockRoot.showPowerButtons || dockRoot.showSessionSelector) && dockRoot.powerStyle !== "macos_pills"
        Layout.alignment: dockRoot.dockAlign
        spacing: dockRoot.powerStyle === "minimal_text" ? 16 : 8

        Repeater {
            model: dockRoot.showPowerButtons ? [
                { tag: "SLP", key: "F1", label: dockRoot.suspendLabel, capable: dockRoot.canSuspend, action: "suspend" },
                { tag: "RST", key: "F2", label: dockRoot.rebootLabel, capable: dockRoot.canReboot, action: "reboot" },
                { tag: "PWR", key: "F3", label: dockRoot.shutdownLabel, capable: dockRoot.canPowerOff, action: "poweroff" }
            ] : []
            delegate: Rectangle {
                id: tabBtn
                required property var modelData
                visible: dockRoot.isPreviewMode || Boolean(modelData.capable)
                Layout.preferredWidth: pwrTabTxt.implicitWidth + (dockRoot.powerStyle === "minimal_text" ? 8 : 18)
                Layout.preferredHeight: 28
                radius: (dockRoot.powerStyle === "retro_keys" || dockRoot.isTerminal) ? 0 : (dockRoot.powerStyle === "cyber_tabs" ? 3 : 6)
                color: dockRoot.powerStyle === "minimal_text"
                    ? "transparent"
                    : (pwrTabMa.containsMouse
                        ? Qt.rgba(dockRoot.accentColor.r, dockRoot.accentColor.g, dockRoot.accentColor.b, 0.24)
                        : (dockRoot.isLight ? Qt.rgba(1, 1, 1, 0.65) : Qt.rgba(0.06, 0.08, 0.12, 0.70)))
                border.width: dockRoot.powerStyle === "minimal_text" ? 0 : 1
                border.color: pwrTabMa.containsMouse ? dockRoot.accentColor : Qt.rgba(dockRoot.borderTintColor.r, dockRoot.borderTintColor.g, dockRoot.borderTintColor.b, 0.26)

                Text {
                    id: pwrTabTxt
                    anchors.centerIn: parent
                    font.family: dockRoot.powerStyle === "minimal_text" ? dockRoot.fontMain : "monospace"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: pwrTabMa.containsMouse ? (dockRoot.powerStyle === "minimal_text" ? dockRoot.fgColor : dockRoot.accentColor) : Qt.rgba(dockRoot.fgColor.r, dockRoot.fgColor.g, dockRoot.fgColor.b, 0.78)
                    text: dockRoot.powerStyle === "cyber_tabs"
                        ? ("[ " + tabBtn.modelData.tag + " ]")
                        : (dockRoot.powerStyle === "retro_keys" ? ("[" + tabBtn.modelData.key + "] " + tabBtn.modelData.label) : tabBtn.modelData.label)
                }
                MouseArea {
                    id: pwrTabMa
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: dockRoot.triggerPower(tabBtn.modelData.action)
                }
            }
        }

        Rectangle {
            visible: dockRoot.showSessionSelector
            Layout.preferredWidth: sessTabTxt.implicitWidth + (dockRoot.powerStyle === "minimal_text" ? 12 : 20)
            Layout.preferredHeight: 28
            radius: (dockRoot.powerStyle === "retro_keys" || dockRoot.isTerminal) ? 0 : (dockRoot.powerStyle === "cyber_tabs" ? 3 : 6)
            color: dockRoot.powerStyle === "minimal_text"
                ? (sessTabMa.containsMouse ? Qt.rgba(dockRoot.fgColor.r, dockRoot.fgColor.g, dockRoot.fgColor.b, 0.12) : "transparent")
                : (sessTabMa.containsMouse || dockRoot.sessionMenuOpen
                    ? Qt.rgba(dockRoot.accentColor.r, dockRoot.accentColor.g, dockRoot.accentColor.b, 0.24)
                    : (dockRoot.isLight ? Qt.rgba(1, 1, 1, 0.65) : Qt.rgba(0.06, 0.08, 0.12, 0.70)))
            border.width: dockRoot.powerStyle === "minimal_text" ? 0 : 1
            border.color: dockRoot.accentColor

            Text {
                id: sessTabTxt
                anchors.centerIn: parent
                font.family: dockRoot.powerStyle === "minimal_text" ? dockRoot.fontMain : "monospace"
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: dockRoot.powerStyle === "minimal_text" ? dockRoot.fgColor : dockRoot.accentColor
                text: dockRoot.powerStyle === "cyber_tabs"
                    ? ("ENV: " + dockRoot.currentSessionName.toUpperCase() + " ▾")
                    : (dockRoot.currentSessionName + " ▾")
            }
            MouseArea {
                id: sessTabMa
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: dockRoot.toggleSessionMenu()
            }
        }
    }

    // --- Classic Session Pill ---
    Rectangle {
        id: sessionPill
        visible: dockRoot.showSessionSelector && dockRoot.powerStyle === "macos_pills"
        Layout.alignment: dockRoot.dockAlign
        implicitHeight: 32
        implicitWidth: sessionRow.implicitWidth + 26
        radius: 16
        color: dockRoot.isLight
            ? (sessionMa.containsMouse || dockRoot.sessionMenuOpen ? Qt.rgba(1, 1, 1, 0.90) : Qt.rgba(1, 1, 1, 0.68))
            : (sessionMa.containsMouse || dockRoot.sessionMenuOpen ? Qt.rgba(0.14, 0.17, 0.23, 0.82) : Qt.rgba(0.08, 0.10, 0.14, 0.58))
        border.width: 1
        border.color: dockRoot.isLight ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.20)

        RowLayout {
            id: sessionRow
            anchors.centerIn: parent
            spacing: 7
            VectorIcon { Layout.alignment: Qt.AlignVCenter; size: 15; color: dockRoot.fgColor; name: "desktop_windows" }
            Text {
                font.family: dockRoot.fontMain
                font.pixelSize: 12
                font.weight: Font.Medium
                color: dockRoot.fgColor
                text: dockRoot.currentSessionName
                Layout.maximumWidth: Math.max(110, Math.min(240, dockRoot.rootWidth - 120))
                elide: Text.ElideRight
            }
            VectorIcon {
                Layout.alignment: Qt.AlignVCenter
                size: 15
                color: Qt.rgba(dockRoot.fgColor.r, dockRoot.fgColor.g, dockRoot.fgColor.b, 0.74)
                name: dockRoot.sessionMenuOpen ? "expand_more" : "expand_less"
            }
        }

        MouseArea {
            id: sessionMa
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: dockRoot.toggleSessionMenu()
        }
    }
}
