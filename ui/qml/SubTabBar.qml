import QtQuick

Rectangle {
    id: root
    property var tabs: [] // [{id: "...", label: "..."}]
    property string currentId: ""
    property real uiScale: StudioTheme.uiScale
    signal selected(string tabId)

    implicitHeight: Math.round(38 * Math.max(0.95, uiScale * 0.96))
    color: "transparent"

    Flickable {
        anchors.fill: parent
        contentWidth: tabRow.implicitWidth
        contentHeight: height
        clip: true
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds

        Row {
            id: tabRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
                model: root.tabs
                delegate: Rectangle {
                    required property var modelData
                    readonly property string tid: (typeof modelData === "object") ? String(modelData.id || "") : String(modelData || "")
                    readonly property string tlabel: (typeof modelData === "object") ? String(modelData.label || tid) : String(modelData || "")
                    readonly property bool active: tid === root.currentId

                    height: Math.round(30 * Math.max(0.95, root.uiScale * 0.96))
                    width: lbl.implicitWidth + 16
                    radius: StudioTheme.isCapsular ? Math.round(height / 2) : StudioTheme.radiusPill
                    color: active ? StudioTheme.accent : (ma.containsMouse ? StudioTheme.bgControlHover : StudioTheme.bgControl)
                    border.width: (!active && (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal)) ? 1 : 0
                    border.color: active ? StudioTheme.accent : StudioTheme.borderSubtle
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        id: lbl
                        anchors.centerIn: parent
                        text: tlabel
                        color: active ? StudioTheme.accentTextOn : StudioTheme.textSecondary
                        font.pixelSize: Math.round(11 * root.uiScale)
                        font.weight: active ? Font.DemiBold : Font.Medium
                    }

                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selected(tid)
                    }
                }
            }
        }
    }
}
