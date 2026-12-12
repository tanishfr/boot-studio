import QtQuick

SettingRowFrame {
    id: root
    property bool checked: false
    signal toggled(bool value)

    color: rowMa.containsMouse ? StudioTheme.bgRowHover : StudioTheme.bgRowCard
    Behavior on color { ColorAnimation { duration: 100 } }

    // Matte Material 3 outline/fill toggle matching modern Linux Settings apps
    Rectangle {
        id: track
        width: 46
        height: 26
        radius: 13
        color: root.checked ? StudioTheme.accent : "transparent"
        border.width: root.checked ? 0 : 2
        border.color: root.checked ? "transparent" : (StudioTheme.isLight ? "#7f8694" : "#80838d")
        Behavior on color { ColorAnimation { duration: 140 } }

        Rectangle {
            width: root.checked ? 19 : 14
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? 23 : 6
            color: root.checked ? StudioTheme.accentTextOn : (StudioTheme.isLight ? "#6d7482" : "#9599a3")
            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
    }

    MouseArea {
        id: rowMa
        parent: root
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
