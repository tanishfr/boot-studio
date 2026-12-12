import QtQuick

SettingRowFrame {
    id: root
    property int value: 0
    property int from: 0
    property int to: 100
    property int stepSize: 1
    property string suffix: ""
    signal stepped(int newValue)

    Row {
        spacing: 10

        Text {
            visible: root.suffix.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.suffix
            color: StudioTheme.textMuted
            font.pixelSize: Math.round(11 * root.uiScale)
            font.weight: Font.Medium
        }

        Rectangle {
            implicitWidth: innerStepper.implicitWidth + 8
            height: 34
            radius: StudioTheme.isCapsular ? 17 : StudioTheme.radiusControl
            color: StudioTheme.bgControl
            border.width: StudioTheme.isLight ? 1 : 0
            border.color: StudioTheme.borderSubtle

            Row {
                id: innerStepper
                anchors.centerIn: parent
                spacing: 4

                Rectangle {
                    width: 28
                    height: 28
                    radius: StudioTheme.isCapsular ? 14 : Math.max(2, StudioTheme.radiusControl - 2)
                    color: decMa.containsMouse ? StudioTheme.bgControlHover : "transparent"
                    opacity: root.value > root.from ? 1.0 : 0.32

                    SvgGlyph {
                        anchors.centerIn: parent
                        iconName: "minus"
                        size: 13
                        color: StudioTheme.textPrimary
                    }
                    MouseArea {
                        id: decMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: root.value > root.from
                        onClicked: root.stepped(Math.max(root.from, root.value - root.stepSize))
                    }
                }

                Item {
                    implicitWidth: Math.max(30, valLbl.implicitWidth + 8)
                    height: 28

                    Text {
                        id: valLbl
                        anchors.centerIn: parent
                        text: root.value.toString()
                        color: StudioTheme.textPrimary
                        font.family: StudioTheme.monoFont
                        font.pixelSize: Math.round(13 * root.uiScale)
                        font.weight: Font.Medium
                    }
                }

                Rectangle {
                    width: 28
                    height: 28
                    radius: StudioTheme.isCapsular ? 14 : Math.max(2, StudioTheme.radiusControl - 2)
                    color: incMa.containsMouse ? StudioTheme.bgControlHover : "transparent"
                    opacity: root.value < root.to ? 1.0 : 0.32

                    SvgGlyph {
                        anchors.centerIn: parent
                        iconName: "plus"
                        size: 13
                        color: StudioTheme.textPrimary
                    }
                    MouseArea {
                        id: incMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: root.value < root.to
                        onClicked: root.stepped(Math.min(root.to, root.value + root.stepSize))
                    }
                }
            }
        }
    }
}
