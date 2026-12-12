import QtQuick
import QtQuick.Layouts

Window {
    id: fullPreviewWindow
    required property string resolutionText
    required property int previewRev
    required property bool busy
    signal rerenderRequested()
    signal applyRequested()

    width: 1120
    height: 740
    minimumWidth: 680
    minimumHeight: 460
    title: "GRUB2 Full-Resolution Preview — Boot Studio"
    color: StudioTheme.bgWindow
    visible: false

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                Layout.fillWidth: true
                text: "Exact Rendered Composite Preview (" + fullPreviewWindow.resolutionText + " scaled)"
                color: StudioTheme.textPrimary
                font.pixelSize: 14
                font.weight: Font.Medium
            }

            PillButton {
                label: "Re-render Preview"
                iconName: "reset"
                enabled: !fullPreviewWindow.busy
                uiScale: 1.0
                onClicked: fullPreviewWindow.rerenderRequested()
            }

            PillButton {
                label: "Apply to GRUB"
                iconName: "apply"
                primary: true
                enabled: !fullPreviewWindow.busy
                uiScale: 1.0
                onClicked: fullPreviewWindow.applyRequested()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: StudioTheme.radiusCard
            color: "#05070b"
            border.width: 1
            border.color: StudioTheme.borderSubtle
            clip: true

            Image {
                anchors.fill: parent
                anchors.margins: 4
                fillMode: Image.PreserveAspectFit
                source: "image://studio/grub-preview?v=" + fullPreviewWindow.previewRev
                cache: false
                smooth: true
            }
        }
    }
}
