import QtQuick
import QtQuick.Layouts

Window {
    id: fullPreviewWindow
    required property string resolutionText
    required property int previewRev
    required property bool busy
    signal rerenderRequested()
    signal applyRequested()

    function openFullscreen() {
        visible = true;
        showFullScreen();
        raise();
        requestActivate();
        keyCatcher.forceActiveFocus();
    }

    width: 1280
    height: 800
    minimumWidth: 720
    minimumHeight: 450
    flags: Qt.Window | Qt.FramelessWindowHint
    title: "GRUB2 Preview — Boot Studio"
    color: "#05070b"
    visible: false

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.close()
    }
    Shortcut {
        sequence: "Q"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.close()
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: fullPreviewWindow.close()

        Image {
            anchors.fill: parent
            fillMode: Image.PreserveAspectFit
            source: "image://studio/grub-preview?v=" + fullPreviewWindow.previewRev
            cache: false
            smooth: true
        }

        // Subtle edge-to-edge click background safety & floating controls pill
        Rectangle {
            id: hudBar
            anchors {
                top: parent.top
                right: parent.right
                margins: 18
            }
            z: 10
            radius: 999
            implicitWidth: hudRow.implicitWidth + 20
            implicitHeight: hudRow.implicitHeight + 12
            color: "#d90c1018"
            border.width: 1
            border.color: "#38ffffff"

            RowLayout {
                id: hudRow
                anchors.centerIn: parent
                spacing: 10

                Text {
                    text: "GRUB2 · " + fullPreviewWindow.resolutionText
                    color: "#e6edf7"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    leftPadding: 6
                    rightPadding: 4
                }

                PillButton {
                    label: fullPreviewWindow.busy ? "Rendering..." : "Re-render"
                    iconName: "reset"
                    enabled: !fullPreviewWindow.busy
                    uiScale: 0.92
                    onClicked: fullPreviewWindow.rerenderRequested()
                }

                PillButton {
                    label: "Apply to GRUB"
                    iconName: "apply"
                    primary: true
                    enabled: !fullPreviewWindow.busy
                    uiScale: 0.92
                    onClicked: fullPreviewWindow.applyRequested()
                }

                PillButton {
                    label: "Close (Esc)"
                    iconName: "close"
                    uiScale: 0.92
                    onClicked: fullPreviewWindow.close()
                }
            }
        }
    }
}
