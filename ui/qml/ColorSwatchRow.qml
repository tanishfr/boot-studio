import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

SettingRowFrame {
    id: root
    property string value: "#98c4ff"
    property var swatches: ["#98c4ff", "#eef3fb", "#b89bff", "#79e3c6", "#ff9bb6", "#ffcf7d"]
    signal picked(string hexColor)

    RowLayout {
        spacing: 7

        Repeater {
            model: root.swatches
            delegate: Rectangle {
                required property string modelData
                readonly property bool selected: modelData.toLowerCase() === root.value.toLowerCase()
                width: 22
                height: 22
                radius: 11
                color: modelData
                border.width: selected ? 2 : 1
                border.color: selected ? StudioTheme.textPrimary : StudioTheme.borderStrong
                scale: swMa.containsMouse ? 1.12 : 1.0
                Behavior on scale { NumberAnimation { duration: 90 } }

                MouseArea {
                    id: swMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(modelData)
                }
            }
        }

        TextField {
            id: hexField
            implicitWidth: 84
            implicitHeight: 32
            text: root.value
            color: StudioTheme.textPrimary
            font.pixelSize: Math.round(11.5 * root.uiScale)
            font.family: StudioTheme.monoFont
            horizontalAlignment: Text.AlignHCenter

            Binding {
                when: !hexField.activeFocus
                target: hexField
                property: "text"
                value: root.value
            }

            onTextEdited: {
                if (/^#[0-9a-fA-F]{6}$/.test(text.trim())) {
                    root.picked(text.trim().toLowerCase());
                }
            }
            onEditingFinished: {
                let s = text.trim();
                if (s && s[0] !== "#") s = "#" + s;
                if (/^#[0-9a-fA-F]{6}$/.test(s)) {
                    root.picked(s.toLowerCase());
                } else {
                    hexField.text = root.value;
                }
            }

            background: Rectangle {
                radius: StudioTheme.isCapsular ? 17 : StudioTheme.radiusControl
                color: StudioTheme.bgControl
                border.width: (hexField.activeFocus || StudioTheme.isLight) ? 1 : 0
                border.color: hexField.activeFocus ? StudioTheme.accent : StudioTheme.borderSubtle
            }
        }
    }
}
