import QtQuick
import QtQuick.Layouts

Window {
    id: fullPreviewWindow
    required property string resolutionText
    required property int previewRev
    required property bool busy
    required property var scene
    signal rerenderRequested()
    signal applyRequested()

    property int selectedIndex: 0
    property int scrollOffset: 0
    property int remainingTimeout: 5
    property bool timerActive: false
    property string simNotice: ""

    readonly property var sc: scene || ({})
    readonly property int renderW: Math.max(640, Number(sc.renderW || 1920))
    readonly property int renderH: Math.max(400, Number(sc.renderH || 1080))
    readonly property var entries: (sc.entries && sc.entries.length !== undefined) ? sc.entries : []
    readonly property bool isBuiltin: Boolean(sc.isBuiltin)
    readonly property string presetName: String(sc.preset || "boot-studio")
    readonly property bool isVimix: Boolean(sc.isVimix)

    function px(v) {
        return Math.round(Number(v || 0) * stageCanvas.fitScale);
    }

    function iconSource(iconName) {
        const fn = String(iconName || "linux.png");
        if (isBuiltin) {
            return "image://studio/grub-builtin-icon/" + presetName + "/" + fn + "?v=" + previewRev;
        }
        return "image://studio/grub-icon/" + fn + "?v=" + previewRev;
    }

    function resetInteractionState() {
        selectedIndex = 0;
        scrollOffset = 0;
        const t = Number(sc.timeout !== undefined ? sc.timeout : 5);
        remainingTimeout = Math.max(0, Math.round(t));
        timerActive = Boolean(sc.showTimeoutLabel) && remainingTimeout > 0;
        simNotice = "";
    }

    function ensureVisible(idx) {
        const ih = Number(sc.itemHeight || 64);
        const sp = Number(sc.itemSpacing || 10);
        const padSum = (Number(sc.cardSlice || 0) + Number(sc.itemPadding || 14)) * 2;
        const availH = Math.max(ih, Number(sc.ch || 400) - padSum);
        const rowTop = idx * (ih + sp);
        const rowBot = rowTop + ih;
        if (rowTop < scrollOffset) {
            scrollOffset = rowTop;
        } else if (rowBot > scrollOffset + availH) {
            scrollOffset = Math.max(0, rowBot - availH);
        }
    }

    function selectEntry(idx) {
        if (entries.length <= 0) return;
        const clamped = Math.max(0, Math.min(entries.length - 1, idx));
        selectedIndex = clamped;
        timerActive = false;
        ensureVisible(clamped);
    }

    function moveSelection(delta) {
        if (entries.length <= 0) return;
        selectEntry(selectedIndex + delta);
    }

    function triggerSimulatedAction(text) {
        timerActive = false;
        simNotice = text;
        noticeTimer.restart();
    }

    function openFullscreen() {
        resetInteractionState();
        visible = true;
        showFullScreen();
        raise();
        requestActivate();
        keyCatcher.forceActiveFocus();
    }

    onPreviewRevChanged: {
        if (visible) {
            resetInteractionState();
            keyCatcher.forceActiveFocus();
        }
    }

    width: 1280
    height: 800
    minimumWidth: 720
    minimumHeight: 450
    flags: Qt.Window | Qt.FramelessWindowHint
    title: "GRUB2 Interactive Preview — Boot Studio"
    color: "#05070b"
    visible: false

    Timer {
        interval: 1000
        repeat: true
        running: fullPreviewWindow.visible && fullPreviewWindow.timerActive && fullPreviewWindow.remainingTimeout > 0
        onTriggered: {
            if (fullPreviewWindow.remainingTimeout > 1) {
                fullPreviewWindow.remainingTimeout -= 1;
            } else {
                fullPreviewWindow.remainingTimeout = 0;
                fullPreviewWindow.timerActive = false;
            }
        }
    }

    Timer {
        id: noticeTimer
        interval: 2800
        repeat: false
        onTriggered: fullPreviewWindow.simNotice = ""
    }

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
    Shortcut {
        sequence: "Up"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.moveSelection(-1)
    }
    Shortcut {
        sequence: "Down"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.moveSelection(1)
    }
    Shortcut {
        sequence: "W"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.moveSelection(-1)
    }
    Shortcut {
        sequence: "S"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.moveSelection(1)
    }
    Shortcut {
        sequence: "K"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.moveSelection(-1)
    }
    Shortcut {
        sequence: "J"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.moveSelection(1)
    }
    Shortcut {
        sequence: "Home"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.selectEntry(0)
    }
    Shortcut {
        sequence: "End"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.selectEntry(fullPreviewWindow.entries.length - 1)
    }
    Shortcut {
        sequence: "Return"
        context: Qt.WindowShortcut
        onActivated: {
            const entry = fullPreviewWindow.entries[fullPreviewWindow.selectedIndex];
            const label = entry ? String(entry.label || "Boot Entry") : "Boot Entry";
            fullPreviewWindow.triggerSimulatedAction("Simulated boot: " + label);
        }
    }
    Shortcut {
        sequence: "Enter"
        context: Qt.WindowShortcut
        onActivated: {
            const entry = fullPreviewWindow.entries[fullPreviewWindow.selectedIndex];
            const label = entry ? String(entry.label || "Boot Entry") : "Boot Entry";
            fullPreviewWindow.triggerSimulatedAction("Simulated boot: " + label);
        }
    }
    Shortcut {
        sequence: "E"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.triggerSimulatedAction("GRUB kernel parameter editor ('E') is simulated in preview")
    }
    Shortcut {
        sequence: "C"
        context: Qt.WindowShortcut
        onActivated: fullPreviewWindow.triggerSimulatedAction("GRUB rescue/command console ('C') is simulated in preview")
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        // Aspect-locked GRUB2 canvas centered edge-to-edge
        Item {
            id: stageCanvas
            readonly property real fitScale: Math.min(
                parent.width / fullPreviewWindow.renderW,
                parent.height / fullPreviewWindow.renderH
            )
            width: Math.round(fullPreviewWindow.renderW * fitScale)
            height: Math.round(fullPreviewWindow.renderH * fitScale)
            anchors.centerIn: parent

            Image {
                anchors.fill: parent
                fillMode: Image.Stretch
                source: fullPreviewWindow.isBuiltin
                    ? ("image://studio/grub-builtin-bg/" + fullPreviewWindow.presetName + "?v=" + fullPreviewWindow.previewRev)
                    : ("image://studio/grub-staged-bg?v=" + fullPreviewWindow.previewRev)
                cache: false
                smooth: true
            }

            // Card border (glass fill + sheen already baked onto grub-staged-bg)
            Rectangle {
                visible: !fullPreviewWindow.isBuiltin && Boolean(fullPreviewWindow.sc.showCard)
                x: fullPreviewWindow.px(fullPreviewWindow.sc.cx)
                y: fullPreviewWindow.px(fullPreviewWindow.sc.cy)
                width: fullPreviewWindow.px(fullPreviewWindow.sc.cw)
                height: fullPreviewWindow.px(fullPreviewWindow.sc.ch)
                radius: fullPreviewWindow.px(fullPreviewWindow.sc.cardRadius)
                color: "transparent"
                border.width: Number(fullPreviewWindow.sc.borderOpacity || 0) > 0
                    ? Math.max(1, Math.round(2 * stageCanvas.fitScale * Number(fullPreviewWindow.sc.renderScale || 1)))
                    : 0
                border.color: {
                    const bc = Qt.color(String(fullPreviewWindow.sc.borderColor || "#ffffff"));
                    return Qt.rgba(bc.r, bc.g, bc.b, Number(fullPreviewWindow.sc.borderOpacity || 0.22));
                }
            }

            // Header Title Label
            Text {
                visible: Boolean(fullPreviewWindow.sc.showTitle) && String(fullPreviewWindow.sc.titleText || "").length > 0
                x: fullPreviewWindow.px(fullPreviewWindow.sc.cx)
                y: fullPreviewWindow.px(fullPreviewWindow.sc.titleY)
                width: fullPreviewWindow.px(fullPreviewWindow.sc.cw)
                horizontalAlignment: Text.AlignHCenter
                text: String(fullPreviewWindow.sc.titleText || "")
                color: String(fullPreviewWindow.sc.titleColor || "#eef3fb")
                font.family: String(fullPreviewWindow.sc.titleFont || "Space Grotesk")
                font.pixelSize: Math.max(10, fullPreviewWindow.px(fullPreviewWindow.sc.titleSize || 40))
                font.weight: Font.Medium
            }

            // Interactive Boot Menu Viewport
            Item {
                id: menuViewport
                readonly property int padLeftRight: fullPreviewWindow.px(
                    Number(fullPreviewWindow.sc.cardSlice || 0) + Number(fullPreviewWindow.sc.itemPadding || 14)
                )
                readonly property int rowH: Math.max(16, fullPreviewWindow.px(fullPreviewWindow.sc.itemHeight || 64))
                readonly property int rowSp: Math.max(1, fullPreviewWindow.px(fullPreviewWindow.sc.itemSpacing || 10))
                readonly property int iconSz: Math.max(12, fullPreviewWindow.px(fullPreviewWindow.sc.iconSize || 40))
                readonly property int iconSp: Math.max(8, fullPreviewWindow.px(fullPreviewWindow.sc.iconSpace || 22))
                readonly property int rowPadX: Math.max(8, Math.round(18 * Number(fullPreviewWindow.sc.renderScale || 1) * stageCanvas.fitScale))

                x: fullPreviewWindow.px(fullPreviewWindow.sc.cx) + padLeftRight
                y: fullPreviewWindow.px(fullPreviewWindow.sc.cy) + padLeftRight
                width: Math.max(120, fullPreviewWindow.px(fullPreviewWindow.sc.cw) - 2 * padLeftRight)
                height: Math.max(40, fullPreviewWindow.px(fullPreviewWindow.sc.ch) - 2 * padLeftRight)
                clip: true

                Item {
                    width: parent.width
                    height: entriesCol.implicitHeight
                    y: -Math.round(fullPreviewWindow.scrollOffset * stageCanvas.fitScale)
                    Behavior on y { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                    Column {
                        id: entriesCol
                        width: parent.width
                        spacing: menuViewport.rowSp

                        Repeater {
                            model: fullPreviewWindow.entries
                            delegate: Item {
                                id: entryDelegate
                                required property var modelData
                                required property int index
                                readonly property bool isSelected: index === fullPreviewWindow.selectedIndex

                                width: menuViewport.width
                                height: menuViewport.rowH

                                // Staged GRUB2 3-slice selection bar
                                Item {
                                    visible: entryDelegate.isSelected && !fullPreviewWindow.isBuiltin
                                    anchors.fill: parent

                                    Image {
                                        id: selLeft
                                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                                        width: Math.max(4, Math.round(sourceSize.width * parent.height / Math.max(1, sourceSize.height)))
                                        fillMode: Image.Stretch
                                        source: "image://studio/grub-select/select_w.png?v=" + fullPreviewWindow.previewRev
                                        cache: false
                                    }
                                    Image {
                                        anchors {
                                            left: selLeft.right
                                            right: selRight.left
                                            top: parent.top
                                            bottom: parent.bottom
                                        }
                                        fillMode: Image.Stretch
                                        source: "image://studio/grub-select/select_c.png?v=" + fullPreviewWindow.previewRev
                                        cache: false
                                    }
                                    Image {
                                        id: selRight
                                        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                                        width: Math.max(4, Math.round(sourceSize.width * parent.height / Math.max(1, sourceSize.height)))
                                        fillMode: Image.Stretch
                                        source: "image://studio/grub-select/select_e.png?v=" + fullPreviewWindow.previewRev
                                        cache: false
                                    }
                                }

                                // Fallback selection highlight for built-in Tela / Vimix themes
                                Rectangle {
                                    visible: entryDelegate.isSelected && fullPreviewWindow.isBuiltin
                                    anchors.fill: parent
                                    radius: fullPreviewWindow.isVimix ? 4 : 6
                                    color: fullPreviewWindow.isVimix ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.16)
                                    border.width: 1
                                    border.color: fullPreviewWindow.isVimix ? "#2c3442" : "#6c84a8"
                                }

                                // Subtle hover tint on inactive rows
                                Rectangle {
                                    visible: !entryDelegate.isSelected && rowMa.containsMouse
                                    anchors.fill: parent
                                    radius: 4
                                    color: fullPreviewWindow.isVimix ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.06)
                                }

                                RowLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: menuViewport.rowPadX
                                        rightMargin: menuViewport.rowPadX
                                    }
                                    spacing: menuViewport.iconSp

                                    Image {
                                        visible: Boolean(fullPreviewWindow.sc.showIcons)
                                        Layout.preferredWidth: menuViewport.iconSz
                                        Layout.preferredHeight: menuViewport.iconSz
                                        Layout.alignment: Qt.AlignVCenter
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        source: fullPreviewWindow.iconSource(entryDelegate.modelData.icon)
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        elide: Text.ElideRight
                                        text: String(entryDelegate.modelData.label || "")
                                        font.family: String(fullPreviewWindow.sc.itemFont || "Readex Pro")
                                        font.pixelSize: Math.max(10, fullPreviewWindow.px(fullPreviewWindow.sc.itemFontSize || 26))
                                        color: entryDelegate.isSelected
                                            ? String(fullPreviewWindow.sc.selectedItemColor || "#ffffff")
                                            : String(fullPreviewWindow.sc.itemColor || "#b8c4d8")
                                    }
                                }

                                MouseArea {
                                    id: rowMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        fullPreviewWindow.selectEntry(entryDelegate.index);
                                        keyCatcher.forceActiveFocus();
                                    }
                                    onDoubleClicked: {
                                        fullPreviewWindow.selectEntry(entryDelegate.index);
                                        fullPreviewWindow.triggerSimulatedAction(
                                            "Simulated boot: " + String(entryDelegate.modelData.label || "Boot Entry")
                                        );
                                        keyCatcher.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }
                }

                // Minimal scrollbar indicator when menu overflows card height
                Rectangle {
                    visible: Boolean(fullPreviewWindow.sc.showScrollbar) && entriesCol.implicitHeight > menuViewport.height
                    anchors {
                        right: parent.right
                        top: parent.top
                        bottom: parent.bottom
                    }
                    width: Math.max(3, fullPreviewWindow.px(6))
                    radius: width / 2
                    color: Qt.rgba(1, 1, 1, 0.12)

                    Rectangle {
                        readonly property real ratio: menuViewport.height / Math.max(1, entriesCol.implicitHeight)
                        readonly property real maxTravel: Math.max(1, parent.height - height)
                        readonly property real scrollFrac: (fullPreviewWindow.scrollOffset * stageCanvas.fitScale)
                            / Math.max(1, entriesCol.implicitHeight - menuViewport.height)
                        width: parent.width
                        height: Math.max(14, Math.round(parent.height * ratio))
                        y: Math.round(maxTravel * Math.max(0, Math.min(1, scrollFrac)))
                        radius: width / 2
                        color: fullPreviewWindow.sc.glassMode === "light" ? Qt.rgba(0.12, 0.16, 0.22, 0.45) : Qt.rgba(1, 1, 1, 0.42)
                    }
                }
            }

            // Live Countdown Label (pauses on Up/Down or click like GRUB2)
            Text {
                visible: Boolean(fullPreviewWindow.sc.showTimeoutLabel)
                    && String(fullPreviewWindow.sc.timeoutText || "").length > 0
                    && fullPreviewWindow.timerActive
                x: fullPreviewWindow.px(fullPreviewWindow.sc.timeoutX || 0)
                y: fullPreviewWindow.px(fullPreviewWindow.sc.timeoutY || 0)
                width: fullPreviewWindow.px(fullPreviewWindow.sc.timeoutW || fullPreviewWindow.renderW)
                horizontalAlignment: fullPreviewWindow.sc.timeoutCentered !== false ? Text.AlignHCenter : Text.AlignLeft
                font.family: "Space Grotesk"
                font.pixelSize: Math.max(9, fullPreviewWindow.px(fullPreviewWindow.sc.hintFontSize || 20))
                color: String(fullPreviewWindow.sc.timeoutColor || "#b4c3da")
                text: {
                    const tpl = String(fullPreviewWindow.sc.timeoutText || "Starting selected system in %d s");
                    const sec = String(fullPreviewWindow.remainingTimeout);
                    return tpl.indexOf("%d") !== -1 ? tpl.replace("%d", sec) : (tpl + " " + sec);
                }
            }

            // Bottom Hint Capsule Text
            Text {
                visible: !fullPreviewWindow.isBuiltin && Boolean(fullPreviewWindow.sc.showHintBar)
                    && String(fullPreviewWindow.sc.hintText || "").length > 0
                x: 0
                y: fullPreviewWindow.px(fullPreviewWindow.sc.hintY || 0)
                width: stageCanvas.width
                height: Math.max(18, fullPreviewWindow.px(fullPreviewWindow.sc.hintH || 52))
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.family: "Space Grotesk"
                font.pixelSize: Math.max(9, fullPreviewWindow.px(fullPreviewWindow.sc.hintFontSize || 20))
                color: String(fullPreviewWindow.sc.hintColor || "#d2ddef")
                text: String(fullPreviewWindow.sc.hintText || "")
            }
        }

        // Simulated key action toast (Enter / E / C)
        Rectangle {
            visible: fullPreviewWindow.simNotice.length > 0
            anchors {
                top: parent.top
                left: parent.left
                margins: 18
            }
            z: 10
            radius: 999
            implicitWidth: noticeLabel.implicitWidth + 28
            implicitHeight: 34
            color: "#d90c1018"
            border.width: 1
            border.color: "#44ffffff"

            Text {
                id: noticeLabel
                anchors.centerIn: parent
                text: fullPreviewWindow.simNotice
                color: "#eef3fb"
                font.pixelSize: 12
                font.weight: Font.Medium
            }
        }

        // Floating Top-Right Controls Pill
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
                    text: "GRUB2 · " + fullPreviewWindow.resolutionText + " · ↑↓ Select"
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
                    onClicked: {
                        fullPreviewWindow.rerenderRequested();
                        keyCatcher.forceActiveFocus();
                    }
                }

                PillButton {
                    label: "Apply to GRUB"
                    iconName: "apply"
                    primary: true
                    enabled: !fullPreviewWindow.busy
                    uiScale: 0.92
                    onClicked: {
                        fullPreviewWindow.applyRequested();
                        keyCatcher.forceActiveFocus();
                    }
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
