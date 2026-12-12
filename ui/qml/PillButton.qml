import QtQuick

Rectangle {
    id: root
    property string label: ""
    property string iconName: ""
    property bool primary: false
    property bool subtle: false
    property bool danger: false
    property real uiScale: StudioTheme.uiScale
    signal clicked()

    implicitWidth: row.implicitWidth + 28
    implicitHeight: Math.round(35 * Math.max(0.92, uiScale * 0.96))
    radius: StudioTheme.isCapsular ? Math.round(implicitHeight / 2) : StudioTheme.radiusPill
    opacity: enabled ? 1.0 : 0.45

    color: {
        if (primary) {
            if (btnMa.pressed) return Qt.darker(StudioTheme.accent, 1.12);
            if (btnMa.containsMouse) return Qt.lighter(StudioTheme.accent, 1.06);
            return StudioTheme.accent;
        }
        if (danger) {
            return btnMa.pressed ? StudioTheme.dangerBg : (btnMa.containsMouse ? Qt.rgba(StudioTheme.danger.r, StudioTheme.danger.g, StudioTheme.danger.b, 0.22) : StudioTheme.dangerBg);
        }
        if (subtle) {
            return btnMa.pressed ? StudioTheme.bgControlHover : (btnMa.containsMouse ? StudioTheme.bgControl : "transparent");
        }
        return btnMa.pressed ? StudioTheme.bgControlHover : (btnMa.containsMouse ? StudioTheme.bgControlHover : StudioTheme.bgControl);
    }

    border.width: danger ? 1 : (primary || subtle ? 0 : (StudioTheme.isLight ? 1 : 0))
    border.color: danger ? Qt.rgba(StudioTheme.danger.r, StudioTheme.danger.g, StudioTheme.danger.b, 0.45) : StudioTheme.borderSubtle

    Behavior on color { ColorAnimation { duration: 100 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7

        SvgGlyph {
            visible: root.iconName.length > 0
            anchors.verticalCenter: parent.verticalCenter
            iconName: root.iconName
            size: 14
            color: root.primary ? StudioTheme.accentTextOn : (root.danger ? StudioTheme.danger : StudioTheme.textPrimary)
        }

        Text {
            visible: root.label.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.primary ? StudioTheme.accentTextOn : (root.danger ? StudioTheme.danger : StudioTheme.textPrimary)
            font.pixelSize: Math.round(12.5 * root.uiScale)
            font.weight: root.primary ? Font.DemiBold : Font.Medium
        }
    }

    MouseArea {
        id: btnMa
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}
