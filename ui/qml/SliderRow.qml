import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string title: ""
    property string description: ""
    property string keywords: ""
    property string searchQuery: ""
    property string iconName: ""
    property bool featureEnabled: true
    property bool tabActive: true
    property real value: 0.5
    property real from: 0.0
    property real to: 1.0
    property real stepSize: 0.05
    property int decimals: 2
    property string suffix: ""
    property real uiScale: StudioTheme.uiScale
    signal moved(real newValue)

    readonly property bool matchesSearch: {
        const q = searchQuery.trim().toLowerCase();
        if (!q) return true;
        return (title + " " + description + " " + keywords).toLowerCase().indexOf(q) !== -1;
    }
    readonly property bool isMatch: featureEnabled && matchesSearch && (searchQuery.trim() !== "" || tabActive)
    visible: isMatch

    readonly property bool isSettingRow: true

    Layout.fillWidth: true
    implicitHeight: Math.round(colLayout.implicitHeight + 20)
    radius: StudioTheme.radiusRow
    color: hoverMa.containsMouse ? StudioTheme.bgRowHover : StudioTheme.bgRowCard
    border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
    border.color: StudioTheme.borderSubtle
    Behavior on color { ColorAnimation { duration: 100 } }

    MouseArea {
        id: hoverMa
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    function normalizedRatio() {
        if (to <= from) return 0;
        return Math.max(0, Math.min(1, (value - from) / (to - from)));
    }

    function updateFromX(mouseXPos, trackW) {
        if (trackW <= 0) return;
        const ratio = Math.max(0, Math.min(1, mouseXPos / trackW));
        let raw = from + ratio * (to - from);
        if (stepSize > 0) {
            raw = from + Math.round((raw - from) / stepSize) * stepSize;
        }
        raw = Math.max(from, Math.min(to, raw));
        raw = Number(raw.toFixed(decimals));
        root.moved(raw);
    }

    ColumnLayout {
        id: colLayout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            SvgGlyph {
                visible: root.iconName.length > 0
                Layout.alignment: Qt.AlignVCenter
                iconName: root.iconName
                size: 16
                color: StudioTheme.textSecondary
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: root.title
                    color: StudioTheme.textPrimary
                    font.pixelSize: Math.round(13 * root.uiScale)
                    font.weight: Font.Medium
                    wrapMode: Text.WordWrap
                }
                Text {
                    visible: root.description.length > 0
                    Layout.fillWidth: true
                    text: root.description
                    color: StudioTheme.textSecondary
                    font.pixelSize: Math.round(11.5 * root.uiScale)
                    wrapMode: Text.WordWrap
                }
            }

            Rectangle {
                radius: StudioTheme.isCapsular ? 13 : StudioTheme.radiusControl
                color: StudioTheme.bgControl
                border.width: 1
                border.color: StudioTheme.borderSubtle
                implicitWidth: valText.implicitWidth + 16
                implicitHeight: 26

                Text {
                    id: valText
                    anchors.centerIn: parent
                    text: (root.decimals > 0 ? root.value.toFixed(root.decimals) : Math.round(root.value)) + root.suffix
                    color: StudioTheme.textPrimary
                    font.family: StudioTheme.monoFont
                    font.pixelSize: Math.round(11.5 * root.uiScale)
                    font.weight: Font.DemiBold
                }
            }
        }

        Item {
            id: sliderBox
            Layout.fillWidth: true
            Layout.leftMargin: root.iconName.length > 0 ? 30 : 0
            Layout.preferredHeight: 20

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 5
                radius: 2.5
                color: StudioTheme.bgControl

                Rectangle {
                    height: parent.height
                    radius: 2.5
                    width: Math.max(5, parent.width * root.normalizedRatio())
                    color: StudioTheme.accent
                }
            }

            Rectangle {
                id: knob
                width: 15
                height: 15
                radius: 7.5
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(sliderBox.width - width, (sliderBox.width - width) * root.normalizedRatio()))
                color: StudioTheme.isLight ? "#ffffff" : "#f4f6fa"
                border.width: 2
                border.color: StudioTheme.accent
                scale: dragMa.pressed ? 1.15 : (dragMa.containsMouse ? 1.07 : 1.0)
                Behavior on scale { NumberAnimation { duration: 90 } }
            }

            MouseArea {
                id: dragMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: (mouse) => root.updateFromX(mouse.x, sliderBox.width)
                onPositionChanged: (mouse) => {
                    if (pressed) root.updateFromX(mouse.x, sliderBox.width);
                }
            }
        }
    }
}
