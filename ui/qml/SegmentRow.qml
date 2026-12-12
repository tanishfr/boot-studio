import QtQuick

SettingRowFrame {
    id: root
    property var options: [] // [{id: "...", label: "..."}]
    property string currentId: ""
    signal selected(string optionId)

    Rectangle {
        radius: StudioTheme.isCapsular ? 18 : StudioTheme.radiusControl
        color: StudioTheme.bgControl
        border.width: StudioTheme.isLight ? 1 : 0
        border.color: StudioTheme.borderSubtle
        implicitWidth: segRow.implicitWidth + 6
        implicitHeight: 36

        Row {
            id: segRow
            anchors.centerIn: parent
            spacing: 3

            Repeater {
                model: root.options
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool active: modelData.id === root.currentId
                    radius: StudioTheme.isCapsular ? 15 : Math.max(2, StudioTheme.radiusControl - 2)
                    implicitWidth: lbl.implicitWidth + 18
                    height: 30
                    color: active ? StudioTheme.accent : (segMa.containsMouse ? StudioTheme.bgControlHover : "transparent")
                    Behavior on color { ColorAnimation { duration: 110 } }

                    Text {
                        id: lbl
                        anchors.centerIn: parent
                        text: modelData.label
                        color: active ? StudioTheme.accentTextOn : StudioTheme.textSecondary
                        font.pixelSize: Math.round(12 * root.uiScale)
                        font.weight: active ? Font.DemiBold : Font.Medium
                    }

                    MouseArea {
                        id: segMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selected(modelData.id)
                    }
                }
            }
        }
    }
}
