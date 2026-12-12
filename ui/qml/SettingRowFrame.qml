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
    property bool interactiveHover: false
    property real uiScale: StudioTheme.uiScale
    property int extraBottomPadding: 0
    default property alias rightSlot: rightBox.data

    readonly property bool matchesSearch: {
        const q = searchQuery.trim().toLowerCase();
        if (!q) return true;
        return (title + " " + description + " " + keywords).toLowerCase().indexOf(q) !== -1;
    }

    readonly property bool isMatch: featureEnabled && matchesSearch && (searchQuery.trim() !== "" || tabActive)
    visible: isMatch

    readonly property bool isSettingRow: true

    Layout.fillWidth: true
    implicitHeight: Math.round(Math.max(54, rowLayout.implicitHeight + 18 + extraBottomPadding) * Math.max(0.92, uiScale * 0.96))
    radius: StudioTheme.radiusRow
    color: StudioTheme.bgRowCard
    border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
    border.color: StudioTheme.borderSubtle

    RowLayout {
        id: rowLayout
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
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
            Layout.alignment: Qt.AlignVCenter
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

        RowLayout {
            id: rightBox
            Layout.alignment: Qt.AlignVCenter
            spacing: 8
        }
    }
}
