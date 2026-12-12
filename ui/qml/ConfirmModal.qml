import QtQuick
import QtQuick.Layouts

Item {
    id: root
    anchors.fill: parent
    visible: open
    z: 200

    property bool open: false
    property string title: "Confirm Action"
    property string message: ""
    property string confirmLabel: "Confirm"
    property bool destructive: true
    signal confirmed()

    function ask(t, msg, btnText, isDanger) {
        title = t;
        message = msg;
        confirmLabel = btnText || "Confirm";
        destructive = (isDanger !== undefined) ? isDanger : true;
        open = true;
    }

    Rectangle {
        anchors.fill: parent
        color: StudioTheme.bgScrim

        MouseArea {
            anchors.fill: parent
            onClicked: root.open = false
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 430)
        implicitHeight: modalCol.implicitHeight + 32
        radius: StudioTheme.radiusCard
        color: StudioTheme.bgCard
        border.width: 1
        border.color: StudioTheme.borderStrong

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: modalCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 18
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    radius: StudioTheme.radiusControl
                    color: root.destructive ? StudioTheme.dangerBg : StudioTheme.accentSoftBg
                    border.width: 1
                    border.color: root.destructive ? Qt.rgba(StudioTheme.danger.r, StudioTheme.danger.g, StudioTheme.danger.b, 0.40) : StudioTheme.accentSoftBorder

                    SvgGlyph {
                        anchors.centerIn: parent
                        iconName: root.destructive ? "warning" : "info"
                        size: 16
                        color: root.destructive ? StudioTheme.danger : StudioTheme.accent
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: root.title
                    color: StudioTheme.textPrimary
                    font.pixelSize: Math.round(14.5 * StudioTheme.uiScale)
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.message
                color: StudioTheme.textSecondary
                font.pixelSize: Math.round(12.5 * StudioTheme.uiScale)
                wrapMode: Text.WordWrap
                lineHeight: 1.35
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8

                Item { Layout.fillWidth: true }

                PillButton {
                    label: "Cancel"
                    onClicked: root.open = false
                }

                PillButton {
                    label: root.confirmLabel
                    danger: root.destructive
                    primary: !root.destructive
                    onClicked: {
                        root.open = false;
                        root.confirmed();
                    }
                }
            }
        }
    }
}
