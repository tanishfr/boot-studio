import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string query: ""
    property int matchCount: 0
    property real uiScale: StudioTheme.uiScale
    signal clearRequested()

    visible: query.trim() !== "" && matchCount === 0
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 36
    radius: StudioTheme.radiusCard
    color: StudioTheme.bgCard
    border.width: 1
    border.color: StudioTheme.borderSubtle

    ColumnLayout {
        id: col
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 460)
        spacing: 8

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "No matching settings on this page"
            color: StudioTheme.textPrimary
            font.pixelSize: Math.round(14 * root.uiScale)
            font.weight: Font.DemiBold
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Nothing matched \"" + root.query.trim() + "\" here. Check the match badges in the left sidebar or clear your search filter."
            color: StudioTheme.textSecondary
            font.pixelSize: Math.round(12 * root.uiScale)
            wrapMode: Text.WordWrap
        }

        PillButton {
            Layout.alignment: Qt.AlignHCenter
            label: "Clear Search"
            iconName: "close"
            uiScale: root.uiScale
            onClicked: root.clearRequested()
        }
    }
}
