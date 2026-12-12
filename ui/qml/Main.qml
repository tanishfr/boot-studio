import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 1200
    height: 790
    minimumWidth: 900
    minimumHeight: 600
    visible: true
    title: "Boot Studio"
    color: StudioTheme.bgWindow

    property int currentPage: 0
    property string searchQuery: ""
    property bool appearanceOpen: false
    property bool toastVisible: false
    property bool toastOk: true
    property string toastText: ""

    readonly property var studioCfg: (studio.cfg && studio.cfg.studio) ? studio.cfg.studio : ({})
    readonly property string studioAppearance: String(studioCfg.appearance || "oled")
    readonly property string studioAccent: String(studioCfg.accent || "#cfd6e3")
    readonly property real uiScale: {
        const s = Number(studioCfg.uiScale);
        return (isNaN(s) || s < 0.85 || s > 1.30) ? 1.0 : s;
    }

    Binding { target: StudioTheme; property: "appearance"; value: win.studioAppearance }
    Binding { target: StudioTheme; property: "rawAccent"; value: win.studioAccent }
    Binding { target: StudioTheme; property: "uiScale"; value: win.uiScale }

    readonly property var sync: studio.syncState || ({})
    readonly property int pendingCount: Number(sync.pendingCount || 0)

    readonly property var pages: [
        { title: "Presets Gallery", subtitle: "Layout styles, wallpapers & saved presets", icon: "grid" },
        { title: "Login Screen (SDDM)", subtitle: "Greeter layout, clock typography, glass surface & media", icon: "login" },
        { title: "Boot Menu (GRUB2)", subtitle: "Bootloader layout, custom header, fonts & timeout", icon: "grub" },
        { title: "Hardware & Fixes", subtitle: "DRM backlight detection, greeter keys & Wayland NumLock", icon: "hardware" },
        { title: "Studio & CLI", subtitle: "Window appearance, backups & command-line tools", icon: "info" }
    ]

    readonly property var pageMatchCounts: [
        presetsPage.searchMatchCount,
        sddmPage.searchMatchCount,
        grubPage.searchMatchCount,
        hardwarePage.searchMatchCount,
        aboutPage.searchMatchCount
    ]

    function pageNeedsApply(idx) {
        if (idx === 1) return Boolean(sync.sddmDirty);
        if (idx === 2) return Boolean(sync.grubDirty);
        if (idx === 3) return Boolean(sync.hardwareDirty);
        return false;
    }

    function setScale(val) {
        const clamped = Math.max(0.85, Math.min(1.30, Number(val.toFixed(2))));
        studio.setOpt("studio", "uiScale", clamped);
    }

    // Shortcuts
    Shortcut { sequence: "Ctrl+F"; onActivated: { searchInput.forceActiveFocus(); searchInput.selectAll(); } }
    Shortcut { sequence: "Escape"; onActivated: { win.appearanceOpen = false; if (searchInput.text.length > 0) searchInput.text = ""; } }
    Shortcut { sequence: "Ctrl+1"; onActivated: win.currentPage = 0 }
    Shortcut { sequence: "Ctrl+2"; onActivated: win.currentPage = 1 }
    Shortcut { sequence: "Ctrl+3"; onActivated: win.currentPage = 2 }
    Shortcut { sequence: "Ctrl+4"; onActivated: win.currentPage = 3 }
    Shortcut { sequence: "Ctrl+5"; onActivated: win.currentPage = 4 }

    Timer {
        id: toastTimer
        interval: 4400
        repeat: false
        onTriggered: win.toastVisible = false
    }

    Connections {
        target: studio
        function onToastMessage(ok, msg) {
            win.toastOk = ok;
            win.toastText = msg;
            win.toastVisible = true;
            toastTimer.restart();
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: StudioTheme.isCapsular ? 10 : 0
        spacing: StudioTheme.isCapsular ? 10 : 0

        // =====================================================================
        // LEFT NAVIGATION SIDEBAR
        // =====================================================================
        Rectangle {
            Layout.preferredWidth: Math.round(244 * Math.max(0.94, win.uiScale * 0.96))
            Layout.fillHeight: true
            color: StudioTheme.bgSidebar

            // Crisp right border hairline (shown only in non-capsular framed modes)
            Rectangle {
                visible: !StudioTheme.isCapsular
                anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
                width: 1
                color: StudioTheme.borderSubtle
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: StudioTheme.isCapsular ? 8 : 14
                spacing: 12

                // App Brand Header (clean universal Linux identity)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.rightMargin: 4
                    Layout.topMargin: StudioTheme.isCapsular ? 2 : 0
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: StudioTheme.isCapsular ? 26 : 34
                        Layout.preferredHeight: StudioTheme.isCapsular ? 26 : 34
                        radius: StudioTheme.radiusControl
                        color: StudioTheme.isCapsular ? "transparent" : StudioTheme.accentSoftBg
                        border.width: StudioTheme.isCapsular ? 0 : 1
                        border.color: StudioTheme.accentSoftBorder

                        SvgGlyph {
                            anchors.centerIn: parent
                            iconName: "sliders"
                            size: StudioTheme.isCapsular ? 18 : 17
                            color: StudioTheme.isCapsular ? StudioTheme.textPrimary : StudioTheme.accent
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text: "Boot Studio"
                            color: StudioTheme.textPrimary
                            font.pixelSize: Math.round((StudioTheme.isCapsular ? 18 : 14) * win.uiScale)
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            visible: !StudioTheme.isCapsular
                            text: "Bootloader & Login Config"
                            color: StudioTheme.textMuted
                            font.pixelSize: Math.round(11 * win.uiScale)
                        }
                    }
                }

                // Global Cross-Page Search Input
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    radius: StudioTheme.isCapsular ? 19 : StudioTheme.radiusControl
                    color: StudioTheme.bgRowCard
                    border.width: (searchInput.activeFocus || StudioTheme.isLight) ? 1 : 0
                    border.color: searchInput.activeFocus ? StudioTheme.accent : StudioTheme.borderSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 8
                        spacing: 7

                        SvgGlyph {
                            iconName: "search"
                            size: 14
                            color: searchInput.activeFocus ? StudioTheme.accent : StudioTheme.textMuted
                        }

                        TextField {
                            id: searchInput
                            Layout.fillWidth: true
                            placeholderText: "Search settings (Ctrl+F)"
                            placeholderTextColor: StudioTheme.textMuted
                            color: StudioTheme.textPrimary
                            font.pixelSize: Math.round(12 * win.uiScale)
                            background: Item { }
                            onTextChanged: win.searchQuery = text
                        }

                        Rectangle {
                            visible: searchInput.text.length > 0
                            Layout.preferredWidth: 18; Layout.preferredHeight: 18; radius: 9
                            color: clrMa.containsMouse ? StudioTheme.bgControlHover : "transparent"
                            SvgGlyph {
                                anchors.centerIn: parent
                                iconName: "close"
                                size: 11
                                color: StudioTheme.textSecondary
                            }
                            MouseArea {
                                id: clrMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: searchInput.text = ""
                            }
                        }
                    }
                }

                // Grouped Navigation List
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: width
                    contentHeight: navCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: navCol
                        width: parent.width
                        spacing: 12

                        Repeater {
                            model: [
                                {
                                    group: StudioTheme.isCapsular ? "Presets" : "PRESETS",
                                    items: [
                                        { idx: 0, label: "Presets Gallery", icon: "grid" }
                                    ]
                                },
                                {
                                    group: StudioTheme.isCapsular ? "Boot Chain" : "BOOT CHAIN",
                                    items: [
                                        { idx: 1, label: "Login Screen (SDDM)", icon: "login" },
                                        { idx: 2, label: "Boot Menu (GRUB2)", icon: "grub" }
                                    ]
                                },
                                {
                                    group: StudioTheme.isCapsular ? "System" : "SYSTEM & PREFERENCES",
                                    items: [
                                        { idx: 3, label: "Hardware & Fixes", icon: "hardware" },
                                        { idx: 4, label: "Studio & CLI", icon: "info" }
                                    ]
                                }
                            ]
                            delegate: ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 4

                                Text {
                                    Layout.leftMargin: 12
                                    text: modelData.group
                                    color: StudioTheme.textMuted
                                    font.pixelSize: Math.round((StudioTheme.isCapsular ? 11 : 10) * win.uiScale)
                                    font.weight: StudioTheme.isCapsular ? Font.Medium : Font.Bold
                                    font.letterSpacing: StudioTheme.isCapsular ? 0.0 : 1.0
                                }

                                Repeater {
                                    model: modelData.items
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property int pIdx: modelData.idx
                                        readonly property bool selected: win.currentPage === pIdx
                                        readonly property int matchCount: Number(win.pageMatchCounts[pIdx] || 0)
                                        readonly property bool dirty: win.pageNeedsApply(pIdx)

                                        Layout.fillWidth: true
                                        height: Math.round(38 * Math.max(0.94, win.uiScale * 0.95))
                                        radius: StudioTheme.isCapsular ? Math.round(height / 2) : StudioTheme.radiusControl
                                        color: selected
                                               ? (StudioTheme.isCapsular ? StudioTheme.bgNavActive : StudioTheme.accentSoftBg)
                                               : (navMa.containsMouse ? StudioTheme.bgRowCard : "transparent")
                                        border.width: (!StudioTheme.isCapsular && selected) ? 1 : 0
                                        border.color: StudioTheme.accentSoftBorder
                                        Behavior on color { ColorAnimation { duration: 100 } }

                                        // Left active indicator bar (non-capsular themes only)
                                        Rectangle {
                                            visible: selected && !StudioTheme.isCapsular
                                            width: 3
                                            height: 18
                                            radius: 1.5
                                            anchors { left: parent.left; leftMargin: 3; verticalCenter: parent.verticalCenter }
                                            color: StudioTheme.accent
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 14
                                            anchors.rightMargin: 10
                                            spacing: 10

                                            SvgGlyph {
                                                iconName: modelData.icon
                                                size: 16
                                                color: selected ? (StudioTheme.isCapsular ? StudioTheme.textPrimary : StudioTheme.accent) : StudioTheme.textSecondary
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.label
                                                color: selected ? StudioTheme.textPrimary : StudioTheme.textSecondary
                                                font.pixelSize: Math.round(13 * win.uiScale)
                                                font.weight: selected ? Font.DemiBold : Font.Medium
                                                elide: Text.ElideRight
                                            }

                                            // Search hit count pill when searchQuery is non-empty
                                            Rectangle {
                                                visible: win.searchQuery.trim() !== ""
                                                Layout.preferredHeight: 18
                                                Layout.preferredWidth: Math.max(20, mTxt.implicitWidth + 10)
                                                radius: 9
                                                color: matchCount > 0 ? StudioTheme.accentSoftBg : StudioTheme.bgControl
                                                Text {
                                                    id: mTxt
                                                    anchors.centerIn: parent
                                                    text: String(matchCount)
                                                    color: matchCount > 0 ? StudioTheme.accent : StudioTheme.textMuted
                                                    font.pixelSize: 10
                                                    font.weight: Font.Bold
                                                }
                                            }
                                        }

                                        MouseArea {
                                            id: navMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.currentPage = pIdx
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Bottom Divider & Actions
                Rectangle {
                    visible: !StudioTheme.isCapsular
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: StudioTheme.divider
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        PillButton {
                            Layout.fillWidth: true
                            label: "Import"
                            iconName: "upload"
                            uiScale: win.uiScale
                            onClicked: studio.importConfig()
                        }
                        PillButton {
                            Layout.fillWidth: true
                            label: "Export"
                            iconName: "download"
                            uiScale: win.uiScale
                            onClicked: studio.exportConfig()
                        }
                    }

                    PillButton {
                        Layout.fillWidth: true
                        label: studio.busy ? "Applying..." : "Apply Changes"
                        iconName: "apply"
                        primary: true
                        enabled: !studio.busy
                        uiScale: win.uiScale
                        onClicked: studio.applyTarget("all")
                    }
                }
            }
        }

        // =====================================================================
        // RIGHT WORKSPACE PANE
        // =====================================================================
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: StudioTheme.isCapsular ? StudioTheme.radiusWorkspace : 0
            color: StudioTheme.bgWorkspace
            border.width: (!StudioTheme.isCapsular && StudioTheme.isLight) ? 1 : 0
            border.color: StudioTheme.borderSubtle

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Top Studio Header Bar
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(66 * Math.max(0.94, win.uiScale * 0.96))
                    color: "transparent"

                    Rectangle {
                        visible: !StudioTheme.isCapsular
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 1
                        color: StudioTheme.borderSubtle
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 22
                        anchors.rightMargin: 22
                        spacing: 12

                        Rectangle {
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36
                            radius: StudioTheme.isCapsular ? 11 : StudioTheme.radiusControl
                            color: StudioTheme.bgRowCard
                            border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
                            border.color: StudioTheme.borderSubtle

                            SvgGlyph {
                                anchors.centerIn: parent
                                iconName: win.pages[win.currentPage].icon
                                size: 18
                                color: StudioTheme.isCapsular ? StudioTheme.textPrimary : StudioTheme.accent
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: win.pages[win.currentPage].title
                                color: StudioTheme.textPrimary
                                font.pixelSize: Math.round(16 * win.uiScale)
                                font.weight: Font.Bold
                            }
                            Text {
                                text: win.pages[win.currentPage].subtitle
                                color: StudioTheme.textSecondary
                                font.pixelSize: Math.round(11.5 * win.uiScale)
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        // App UI Theme Quick Popover Trigger
                        Rectangle {
                            id: appThemeBtn
                            Layout.preferredHeight: 32
                            Layout.preferredWidth: appThemeRow.implicitWidth + 20
                            radius: StudioTheme.isCapsular ? 16 : StudioTheme.radiusControl
                            color: win.appearanceOpen || appThemeMa.containsMouse ? StudioTheme.bgControlHover : StudioTheme.bgRowCard
                            border.width: (win.appearanceOpen || StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
                            border.color: win.appearanceOpen ? StudioTheme.accent : StudioTheme.borderSubtle

                            Row {
                                id: appThemeRow
                                anchors.centerIn: parent
                                spacing: 6
                                SvgGlyph {
                                    anchors.verticalCenter: parent.verticalCenter
                                    iconName: StudioTheme.isLight ? "sun" : "palette"
                                    size: 14
                                    color: StudioTheme.accent
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Appearance"
                                    color: StudioTheme.textPrimary
                                    font.pixelSize: Math.round(11.5 * win.uiScale)
                                    font.weight: Font.Medium
                                }
                            }
                            MouseArea {
                                id: appThemeMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.appearanceOpen = !win.appearanceOpen
                            }
                        }

                        // Quick UI Scale Stepper
                        Rectangle {
                            Layout.preferredHeight: 32
                            Layout.preferredWidth: scaleRow.implicitWidth + 20
                            radius: StudioTheme.isCapsular ? 16 : StudioTheme.radiusControl
                            color: StudioTheme.bgRowCard
                            border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
                            border.color: StudioTheme.borderSubtle

                            Row {
                                id: scaleRow
                                anchors.centerIn: parent
                                spacing: 8

                                Text {
                                    text: "−"
                                    color: win.uiScale > 0.86 ? StudioTheme.textPrimary : StudioTheme.textMuted
                                    font.pixelSize: 14
                                    font.weight: Font.Bold
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.setScale(win.uiScale - 0.05)
                                    }
                                }
                                Text {
                                    text: Math.round(win.uiScale * 100) + "%"
                                    color: StudioTheme.textPrimary
                                    font.family: StudioTheme.monoFont
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    text: "+"
                                    color: win.uiScale < 1.29 ? StudioTheme.textPrimary : StudioTheme.textMuted
                                    font.pixelSize: 14
                                    font.weight: Font.Bold
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.setScale(win.uiScale + 0.05)
                                    }
                                }
                            }
                        }
                    }
                }

                // Active Page Content Area
                StackLayout {
                    id: pageStack
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    currentIndex: win.currentPage

                    PresetsPage {
                        id: presetsPage
                        searchQuery: win.searchQuery
                        uiScale: win.uiScale
                        onOpenSddmEditor: win.currentPage = 1
                        onAskConfirm: (t, msg, lbl, cb) => win.triggerConfirm(t, msg, lbl, cb)
                    }
                    SddmPage {
                        id: sddmPage
                        searchQuery: win.searchQuery
                        uiScale: win.uiScale
                        onClearSearch: searchInput.text = ""
                        onAskConfirm: (t, msg, lbl, cb) => win.triggerConfirm(t, msg, lbl, cb)
                    }
                    GrubPage {
                        id: grubPage
                        searchQuery: win.searchQuery
                        uiScale: win.uiScale
                        onClearSearch: searchInput.text = ""
                        onAskConfirm: (t, msg, lbl, cb) => win.triggerConfirm(t, msg, lbl, cb)
                    }
                    HardwarePage {
                        id: hardwarePage
                        searchQuery: win.searchQuery
                        uiScale: win.uiScale
                        onClearSearch: searchInput.text = ""
                    }
                    AboutPage {
                        id: aboutPage
                        searchQuery: win.searchQuery
                        uiScale: win.uiScale
                        onClearSearch: searchInput.text = ""
                        onAskConfirm: (t, msg, lbl, cb) => win.triggerConfirm(t, msg, lbl, cb)
                    }
                }
            }
        }
    }

    // Dismiss Popover Overlay
    MouseArea {
        anchors.fill: parent
        visible: win.appearanceOpen
        z: 90
        onClicked: win.appearanceOpen = false
    }

    // Quick Studio Appearance Switcher Popover (App UI only)
    Rectangle {
        visible: win.appearanceOpen
        z: 95
        width: 316
        implicitHeight: popCol.implicitHeight + 28
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 68
        anchors.rightMargin: 22
        radius: StudioTheme.radiusCard
        color: StudioTheme.bgCard
        border.width: 1
        border.color: StudioTheme.borderStrong

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: popCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: "Window Appearance"
                        color: StudioTheme.textPrimary
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "Surface palette and accent color"
                        color: StudioTheme.textMuted
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: "Surface"
                    color: StudioTheme.textMuted
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 6
                    rowSpacing: 6
                    Repeater {
                        model: [
                            { id: "oled", label: "OLED Matte" },
                            { id: "slate", label: "Slate Dark" },
                            { id: "daylight", label: "Daylight Paper" },
                            { id: "editorial", label: "Editorial Sharp" },
                            { id: "terminal", label: "Terminal Carbon" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool active: win.studioAppearance === modelData.id
                            Layout.fillWidth: true
                            height: 32
                            radius: StudioTheme.isCapsular ? 16 : StudioTheme.radiusControl
                            color: active ? StudioTheme.accent : (skMa.containsMouse ? StudioTheme.bgControlHover : StudioTheme.bgControl)
                            border.width: (!active && StudioTheme.isLight) ? 1 : 0
                            border.color: active ? StudioTheme.accent : StudioTheme.borderSubtle

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: active ? StudioTheme.accentTextOn : StudioTheme.textPrimary
                                font.pixelSize: 12
                                font.weight: active ? Font.DemiBold : Font.Medium
                            }
                            MouseArea {
                                id: skMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: studio.setOpt("studio", "appearance", modelData.id)
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: "Accent"
                    color: StudioTheme.textMuted
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
                RowLayout {
                    spacing: 8
                    Repeater {
                        model: ["#cfd6e3", "#5b8def", "#3ec98c", "#eb6a8b", "#e8a248", "#a48bf5"]
                        delegate: Rectangle {
                            required property string modelData
                            readonly property bool active: modelData.toLowerCase() === win.studioAccent.toLowerCase()
                            width: 24; height: 24; radius: 12
                            color: modelData
                            border.width: active ? 2 : 1
                            border.color: active ? StudioTheme.textPrimary : StudioTheme.borderStrong
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: studio.setOpt("studio", "accent", modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    // Shared Confirmation Modal (safe resets & destructive deletes)
    property var _pendingConfirmAction: null
    function triggerConfirm(t, msg, lbl, cb) {
        _pendingConfirmAction = cb;
        globalConfirm.ask(t, msg, lbl, true);
    }

    ConfirmModal {
        id: globalConfirm
        onConfirmed: {
            if (typeof win._pendingConfirmAction === "function") {
                const fn = win._pendingConfirmAction;
                win._pendingConfirmAction = null;
                fn();
            }
        }
    }

    // Floating Toast Banner
    Rectangle {
        visible: win.toastVisible
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 20
        z: 150
        height: 38
        width: Math.min(win.width - 80, toastRow.implicitWidth + 28)
        radius: StudioTheme.radiusPill
        color: StudioTheme.bgCard
        border.width: 1
        border.color: win.toastOk
                      ? Qt.rgba(StudioTheme.success.r, StudioTheme.success.g, StudioTheme.success.b, 0.55)
                      : Qt.rgba(StudioTheme.danger.r, StudioTheme.danger.g, StudioTheme.danger.b, 0.55)

        RowLayout {
            id: toastRow
            anchors.centerIn: parent
            spacing: 8

            SvgGlyph {
                iconName: win.toastOk ? "check" : "info"
                size: 15
                color: win.toastOk ? StudioTheme.success : StudioTheme.danger
            }

            Text {
                text: win.toastText
                color: StudioTheme.textPrimary
                font.pixelSize: 13
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        }
    }
}
