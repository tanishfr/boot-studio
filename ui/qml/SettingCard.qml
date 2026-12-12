import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string title: ""
    property string subtitle: ""
    property string searchQuery: ""
    property real uiScale: StudioTheme.uiScale
    default property alias content: innerCol.data

    readonly property int visibleRowCount: {
        let count = 0;
        for (let i = 0; i < innerCol.children.length; i++) {
            const c = innerCol.children[i];
            if (c && c.isMatch === true) {
                count += 1;
            }
        }
        return count;
    }

    visible: visibleRowCount > 0
    Layout.fillWidth: true
    spacing: Math.round(7 * uiScale)

    ColumnLayout {
        visible: root.title.length > 0
        Layout.fillWidth: true
        Layout.leftMargin: 2
        Layout.topMargin: 4
        spacing: 1

        Text {
            text: root.title
            color: StudioTheme.textPrimary
            font.pixelSize: Math.round(13.5 * root.uiScale)
            font.weight: Font.DemiBold
        }
        Text {
            visible: root.subtitle.length > 0
            text: root.subtitle
            color: StudioTheme.textMuted
            font.pixelSize: Math.round(11 * root.uiScale)
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }

    ColumnLayout {
        id: innerCol
        Layout.fillWidth: true
        spacing: Math.round(5 * root.uiScale)
    }
}
