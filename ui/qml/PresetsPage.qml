import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    property string searchQuery: ""
    property real uiScale: StudioTheme.uiScale
    property string selectedCategory: "All"
    property bool saveDrawerOpen: false

    signal openSddmEditor()
    signal askConfirm(string title, string message, string confirmLabel, var callback)

    readonly property string activeId: (studio.cfg && studio.cfg.activePreset) ? String(studio.cfg.activePreset) : "frosted-dark"
    readonly property var allPresets: studio.presets || []
    readonly property var activePresetObj: {
        for (let i = 0; i < allPresets.length; i++) {
            if (String(allPresets[i].id) === activeId) return allPresets[i];
        }
        return allPresets.length > 0 ? allPresets[0] : null;
    }

    readonly property var categories: [
        { id: "All", label: "All (" + allPresets.length + ")" },
        { id: "Custom", label: "Custom" },
        { id: "Classic", label: "Classic" },
        { id: "Editorial", label: "Editorial" },
        { id: "Split", label: "Split" },
        { id: "Observatory", label: "Observatory" },
        { id: "Minimal", label: "Minimal" },
        { id: "Terminal", label: "Terminal" },
        { id: "Light", label: "Light" },
        { id: "Video MP4", label: "Video MP4" }
    ]

    function prettyLayout(lm) {
        const m = {
            macos_center: "Centered", split_left: "Left Rail", split_right: "Right Rail",
            qylock_corner: "Corner", minimal_zen: "Zen", cyber_hud: "HUD Frame",
            pixel_retro: "CRT Frame", brutalist_card: "Offset Shadow", material_bento: "Bento Split",
            manga_editorial: "Editorial Ink", corners_quad: "4-Corner", terminal_osc: "Console",
            ephemeris_band: "Observatory"
        };
        return m[lm] || lm;
    }

    function prettyClock(ck) {
        const m = {
            stacked_sans: "Stacked Sans", vertical_hero: "Vertical Hero", editorial_giant: "Editorial",
            cyber_telemetry: "Telemetry", retro_crt: "CRT Box", minimal_line: "Hairline",
            pixel_stacked_duo: "Pixel Duo", orbital_ring: "Orbital Arc", tape_reel: "Tape Reels",
            terminal_prompt: "TTY Prompt", ephemeris_chart: "Vernier Clock"
        };
        return m[ck] || ck;
    }

    readonly property var filteredPresets: {
        const q = root.searchQuery.trim().toLowerCase();
        const cat = root.selectedCategory;
        const out = [];
        for (let i = 0; i < allPresets.length; i++) {
            const p = allPresets[i];
            if (cat === "Video MP4" && !p.hasVideo) continue;
            else if (cat === "Custom" && Boolean(p.builtin)) continue;
            else if (cat !== "All" && cat !== "Video MP4" && cat !== "Custom" && String(p.category || "") !== cat) continue;
            if (q) {
                const hay = (p.name + " " + p.category + " " + p.tagline + " " + p.layoutMode + " " + p.clockStyle + " " + p.inputStyle).toLowerCase();
                if (hay.indexOf(q) === -1) continue;
            }
            out.push(p);
        }
        return out;
    }

    readonly property int searchMatchCount: filteredPresets.length
    readonly property bool pageActive: StackLayout.isCurrentItem

    ColumnLayout {
        visible: root.pageActive
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        // =====================================================================
        // PINNED ACTIVE PRESET CONTEXT BAR & FILTERS
        // =====================================================================
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: topBarCol.implicitHeight + 24
            radius: StudioTheme.radiusCard
            color: StudioTheme.bgRowCard
            border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
            border.color: StudioTheme.borderSubtle

            ColumnLayout {
                id: topBarCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    // Active thumbnail miniature
                    Rectangle {
                        Layout.preferredWidth: 76
                        Layout.preferredHeight: 48
                        radius: StudioTheme.radiusControl
                        clip: true
                        color: StudioTheme.bgCode
                        border.width: 1
                        border.color: StudioTheme.borderStrong

                        Image {
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            source: root.activePresetObj ? ("image://studio/preset-thumb/" + root.activePresetObj.id + "?rev=" + studio.previewRev) : ""
                            cache: false
                            smooth: true
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            spacing: 8
                            Text {
                                text: root.activePresetObj ? String(root.activePresetObj.name) : root.activeId
                                color: StudioTheme.textPrimary
                                font.pixelSize: Math.round(14 * root.uiScale)
                                font.weight: Font.DemiBold
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.activePresetObj
                                  ? (prettyLayout(root.activePresetObj.layoutMode) + " · " + prettyClock(root.activePresetObj.clockStyle))
                                  : "Select any preset to load or apply"
                            color: StudioTheme.textSecondary
                            font.pixelSize: Math.round(11.5 * root.uiScale)
                            elide: Text.ElideRight
                        }
                    }

                    Row {
                        spacing: 8
                        PillButton {
                            label: "Customize"
                            iconName: "sliders"
                            uiScale: root.uiScale
                            onClicked: root.openSddmEditor()
                        }
                        PillButton {
                            label: root.saveDrawerOpen ? "Cancel" : "Save Preset"
                            iconName: "plus"
                            uiScale: root.uiScale
                            onClicked: root.saveDrawerOpen = !root.saveDrawerOpen
                        }
                        PillButton {
                            label: "Preview"
                            iconName: "eye"
                            primary: true
                            enabled: !studio.busy
                            uiScale: root.uiScale
                            onClicked: studio.testSddmGreeter()
                        }
                    }
                }

                // Expandable Save Snapshot Drawer
                Rectangle {
                    visible: root.saveDrawerOpen
                    Layout.fillWidth: true
                    implicitHeight: saveCol.implicitHeight + 18
                    radius: StudioTheme.radiusControl
                    color: StudioTheme.bgCardElevated
                    border.width: 1
                    border.color: StudioTheme.accentSoftBorder

                    ColumnLayout {
                        id: saveCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 9
                        spacing: 8

                        Text {
                            text: "Save current SDDM and GRUB settings as a custom preset"
                            color: StudioTheme.textPrimary
                            font.pixelSize: Math.round(12 * root.uiScale)
                            font.weight: Font.Medium
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TextField {
                                id: saveNameField
                                Layout.preferredWidth: 210
                                implicitHeight: 34
                                placeholderText: "Preset name (e.g. Dusk Orbital)"
                                placeholderTextColor: StudioTheme.textMuted
                                color: StudioTheme.textPrimary
                                font.pixelSize: Math.round(12 * root.uiScale)
                                leftPadding: 10
                                background: Rectangle {
                                    radius: StudioTheme.isCapsular ? 17 : StudioTheme.radiusControl
                                    color: StudioTheme.bgControl
                                    border.width: (saveNameField.activeFocus || StudioTheme.isLight) ? 1 : 0
                                    border.color: saveNameField.activeFocus ? StudioTheme.accent : StudioTheme.borderSubtle
                                }
                            }

                            TextField {
                                id: saveTagField
                                Layout.fillWidth: true
                                implicitHeight: 34
                                placeholderText: "Short note (optional)"
                                placeholderTextColor: StudioTheme.textMuted
                                color: StudioTheme.textPrimary
                                font.pixelSize: Math.round(12 * root.uiScale)
                                leftPadding: 10
                                background: Rectangle {
                                    radius: StudioTheme.isCapsular ? 17 : StudioTheme.radiusControl
                                    color: StudioTheme.bgControl
                                    border.width: (saveTagField.activeFocus || StudioTheme.isLight) ? 1 : 0
                                    border.color: saveTagField.activeFocus ? StudioTheme.accent : StudioTheme.borderSubtle
                                }
                            }

                            PillButton {
                                label: "Save Preset"
                                iconName: "check"
                                primary: true
                                uiScale: root.uiScale
                                onClicked: {
                                    studio.saveCurrentPreset(
                                        saveNameField.text || "Custom Boot Style",
                                        "Custom",
                                        saveTagField.text || "Saved SDDM + GRUB snapshot"
                                    );
                                    saveNameField.text = "";
                                    saveTagField.text = "";
                                    root.saveDrawerOpen = false;
                                }
                            }
                        }
                    }
                }

                // Single-row scrollable Category Tab Strip + Result count
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    SubTabBar {
                        Layout.fillWidth: true
                        tabs: root.categories
                        currentId: root.selectedCategory
                        uiScale: root.uiScale
                        onSelected: (tid) => root.selectedCategory = tid
                    }

                    Text {
                        text: root.filteredPresets.length + " shown"
                        color: StudioTheme.textMuted
                        font.pixelSize: Math.round(11 * root.uiScale)
                        font.family: StudioTheme.monoFont
                    }
                }
            }
        }

        // =====================================================================
        // SCROLLABLE PRESET CARDS GRID
        // =====================================================================
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: presetGrid.implicitHeight + 14
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: 8
            }

            // Empty search/filter state
            ColumnLayout {
                visible: root.filteredPresets.length === 0
                anchors.centerIn: parent
                spacing: 8

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No matching presets"
                    color: StudioTheme.textPrimary
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Try clearing the search query or switching back to All categories."
                    color: StudioTheme.textSecondary
                    font.pixelSize: 13
                }
                PillButton {
                    Layout.alignment: Qt.AlignHCenter
                    label: "Show All Presets"
                    onClicked: root.selectedCategory = "All"
                }
            }

            GridLayout {
                id: presetGrid
                width: flick.width - 12
                visible: root.filteredPresets.length > 0
                columns: Math.max(2, Math.floor((flick.width - 12) / 302))
                columnSpacing: 12
                rowSpacing: 12

                Repeater {
                    model: root.filteredPresets
                    delegate: Rectangle {
                        id: card
                        required property var modelData
                        readonly property bool isActive: String(modelData.id) === root.activeId
                        readonly property bool isLightPreset: String(modelData.glassMode) === "light"
                        readonly property string lm: String(modelData.layoutMode || "macos_center")

                        Layout.fillWidth: true
                        implicitHeight: 274
                        radius: StudioTheme.radiusCard
                        color: StudioTheme.bgRowCard
                        border.width: isActive ? 2 : ((StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal || cardMa.containsMouse) ? 1 : 0)
                        border.color: isActive ? StudioTheme.accent : (cardMa.containsMouse ? StudioTheme.borderStrong : StudioTheme.borderSubtle)
                        Behavior on border.color { ColorAnimation { duration: 110 } }

                        MouseArea {
                            id: cardMa
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 9

                            // Live 16:10 Artwork + Wireframe Thumbnail
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 144
                                radius: Math.max(4, StudioTheme.radiusControl)
                                clip: true
                                color: "#080b10"
                                border.width: 1
                                border.color: StudioTheme.borderSubtle

                                Image {
                                    anchors.fill: parent
                                    fillMode: Image.PreserveAspectCrop
                                    source: "image://studio/preset-thumb/" + card.modelData.id + "?rev=" + studio.previewRev
                                    cache: false
                                    smooth: true
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    color: card.isLightPreset ? "#f2f6ff" : "#07090e"
                                    opacity: card.isLightPreset ? 0.08 : 0.25
                                }

                                // 1. Split rail (including terminal_osc)
                                Rectangle {
                                    visible: card.lm === "split_left" || card.lm === "split_right" || card.lm === "terminal_osc"
                                    width: Math.round(parent.width * 0.36)
                                    height: parent.height
                                    x: card.lm === "split_right" ? (parent.width - width) : 0
                                    color: card.isLightPreset ? Qt.rgba(0.95, 0.97, 1.0, 0.78) : Qt.rgba(0.06, 0.08, 0.13, 0.78)
                                    Rectangle {
                                        width: card.lm === "terminal_osc" ? 2 : 1
                                        height: parent.height
                                        anchors.right: card.lm !== "split_right" ? parent.right : undefined
                                        anchors.left: card.lm === "split_right" ? parent.left : undefined
                                        color: String(card.modelData.accentColor || "#98c4ff")
                                    }
                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: card.lm === "terminal_osc" ? "> 09:41" : "9:41"; color: card.isLightPreset ? "#181d26" : "#f2f6fc"; font.pixelSize: 12; font.weight: Font.Bold }
                                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 44; height: 10; radius: card.lm === "terminal_osc" ? 0 : 5; color: Qt.rgba(card.isLightPreset ? 0 : 1, card.isLightPreset ? 0 : 1, card.isLightPreset ? 0 : 1, 0.18) }
                                    }
                                }

                                // 2. Corner
                                Item {
                                    anchors.fill: parent
                                    visible: card.lm === "qylock_corner"
                                    Text {
                                        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 10
                                        text: "9:41"; color: "#ffffff"; font.pixelSize: 18; font.weight: Font.Bold
                                    }
                                    Rectangle {
                                        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 10
                                        width: 66; height: 34; radius: 8
                                        color: Qt.rgba(0.08, 0.10, 0.15, 0.78)
                                        border.width: 1; border.color: String(card.modelData.accentColor || "#ff4769")
                                        Rectangle { anchors.centerIn: parent; width: 44; height: 8; radius: 4; color: Qt.rgba(1, 1, 1, 0.18) }
                                    }
                                }

                                // 2b. Ephemeris Band
                                Item {
                                    id: ephemerisThumb
                                    anchors.fill: parent
                                    visible: card.lm === "ephemeris_band"
                                    readonly property color ephAccent: String(card.modelData.accentColor || "#e4eaf2")
                                    readonly property bool hasCard: !card.modelData.sddm || card.modelData.sddm.showCard !== false

                                    Rectangle {
                                        x: 8; y: 5; width: parent.width - 16; height: 1
                                        color: Qt.rgba(1, 1, 1, 0.28)
                                    }
                                    Column {
                                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 9 }
                                        spacing: 2
                                        Rectangle {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: 46; height: 1; color: ephemerisThumb.ephAccent
                                        }
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: "09:41"
                                            color: "#ffffff"
                                            font.family: "monospace"
                                            font.pixelSize: 13
                                            font.weight: Font.Medium
                                        }
                                    }
                                    Rectangle {
                                        x: 8; y: Math.round(parent.height * 0.72); width: parent.width - 16; height: 1
                                        color: Qt.rgba(1, 1, 1, 0.28)
                                    }
                                    Rectangle {
                                        visible: ephemerisThumb.hasCard
                                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 7 }
                                        width: 58; height: 14; radius: 2
                                        color: Qt.rgba(0.06, 0.08, 0.12, 0.76)
                                        border.width: 1
                                        border.color: ephemerisThumb.ephAccent
                                        Rectangle { anchors.centerIn: parent; width: 34; height: 3; radius: 1; color: Qt.rgba(1, 1, 1, 0.45) }
                                    }
                                    Item {
                                        visible: !ephemerisThumb.hasCard
                                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 }
                                        width: 46; height: 10
                                        Rectangle {
                                            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
                                            width: 18; height: 2; radius: 1; color: Qt.rgba(1, 1, 1, 0.55)
                                        }
                                        Rectangle {
                                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                            height: 1; color: ephemerisThumb.ephAccent
                                        }
                                    }
                                }

                                // 3. Minimal Zen
                                Column {
                                    visible: card.lm === "minimal_zen"
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "09:41"; color: "#ffffff"; font.pixelSize: 20; font.weight: Font.Medium }
                                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 68; height: 12; radius: 6; color: Qt.rgba(0, 0, 0, 0.38); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35) }
                                }

                                // 4. Center / Cyber / Pixel / Brutalist
                                Item {
                                    anchors.fill: parent
                                    visible: card.lm === "macos_center" || card.lm === "cyber_hud" || card.lm === "pixel_retro" || card.lm === "brutalist_card"

                                    Text {
                                        anchors.top: parent.top; anchors.topMargin: 12; anchors.horizontalCenter: parent.horizontalCenter
                                        text: "09:41"; color: card.isLightPreset ? "#181d26" : "#f4f8ff"; font.pixelSize: 16; font.weight: Font.Bold
                                    }
                                    Rectangle {
                                        visible: card.lm === "pixel_retro" || card.lm === "brutalist_card"
                                        anchors.centerIn: parent; anchors.horizontalCenterOffset: 3; anchors.verticalCenterOffset: 17
                                        width: 74; height: 50; radius: card.lm === "brutalist_card" ? 6 : 0; color: "#090a0d"
                                    }
                                    Rectangle {
                                        anchors.centerIn: parent; anchors.verticalCenterOffset: 14
                                        width: 74; height: 50
                                        radius: card.lm === "pixel_retro" ? 0 : (card.lm === "cyber_hud" ? 3 : (card.lm === "brutalist_card" ? 6 : 10))
                                        color: card.isLightPreset ? Qt.rgba(0.95, 0.97, 1.0, 0.86) : Qt.rgba(0.07, 0.09, 0.14, 0.78)
                                        border.width: (card.lm === "pixel_retro" || card.lm === "cyber_hud" || card.lm === "brutalist_card") ? 2 : 1
                                        border.color: String(card.modelData.accentColor || "#98c4ff")
                                        Rectangle { anchors.centerIn: parent; width: 48; height: 11; radius: card.lm === "pixel_retro" ? 0 : 5; color: Qt.rgba(card.isLightPreset ? 0 : 1, card.isLightPreset ? 0 : 1, card.isLightPreset ? 0 : 1, 0.22) }
                                    }
                                }

                                // 5. Material Bento
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 12
                                    visible: card.lm === "material_bento"
                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: -5
                                        Text { text: "09"; color: card.isLightPreset ? "#181d26" : "#f4f8ff"; font.pixelSize: 18; font.weight: Font.Bold }
                                        Text { text: "41"; color: String(card.modelData.accentColor || "#98c4ff"); font.pixelSize: 18; font.weight: Font.Bold }
                                    }
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 68; height: 48; radius: 12
                                        color: card.isLightPreset ? Qt.rgba(0.95, 0.97, 1.0, 0.85) : Qt.rgba(0.08, 0.10, 0.16, 0.80)
                                        border.width: 1; border.color: String(card.modelData.accentColor || "#98c4ff")
                                        Rectangle { anchors.centerIn: parent; width: 46; height: 10; radius: 5; color: Qt.rgba(1, 1, 1, 0.20) }
                                    }
                                }

                                // 6. Manga Ink
                                Column {
                                    visible: card.lm === "manga_editorial"
                                    anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; anchors.leftMargin: 12
                                    spacing: 4
                                    Text { text: "09:41"; color: "#f4efe0"; font.pixelSize: 16; font.weight: Font.Bold }
                                    Rectangle { width: 66; height: 2; color: "#f4efe0" }
                                    Rectangle { width: 72; height: 34; radius: 2; color: Qt.rgba(0.08, 0.07, 0.06, 0.78); border.width: 1; border.color: String(card.modelData.accentColor || "#b83a2e") }
                                }

                                // 7. Four-Corner
                                Item {
                                    anchors.fill: parent
                                    visible: card.lm === "corners_quad"
                                    Text { anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 10; text: "09:41"; color: "#f4f8ff"; font.pixelSize: 14; font.weight: Font.Light }
                                    Rectangle { anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 10; width: 70; height: 26; radius: 8; color: Qt.rgba(0.08, 0.10, 0.14, 0.78); border.width: 1; border.color: String(card.modelData.accentColor || "#98c4ff") }
                                }

                                // Delete action for custom user presets only
                                Rectangle {
                                    visible: !Boolean(card.modelData.builtin)
                                    anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 7
                                    width: 24; height: 24; radius: 12
                                    color: delMa.containsMouse ? "#cc42181f" : "#b8090d14"
                                    SvgGlyph { anchors.centerIn: parent; iconName: "trash"; size: 12; color: delMa.containsMouse ? "#ff9ca6" : "#d0d9e8" }
                                    MouseArea {
                                        id: delMa
                                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            const pName = String(card.modelData.name || "this preset");
                                            const pId = String(card.modelData.id);
                                            root.askConfirm(
                                                "Delete Custom Preset?",
                                                "Remove '" + pName + "' from your saved presets list? Wallpaper files on disk will not be deleted.",
                                                "Delete Preset",
                                                function() { studio.deleteCustomPreset(pId); }
                                            );
                                        }
                                    }
                                }
                            }

                            // Card Meta
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        text: String(card.modelData.name || "")
                                        color: StudioTheme.textPrimary
                                        font.pixelSize: Math.round(13.5 * root.uiScale)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: root.prettyLayout(card.lm) + (card.modelData.hasVideo ? " · Video" : "")
                                        color: StudioTheme.textMuted
                                        font.pixelSize: Math.round(10 * root.uiScale)
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: String(card.modelData.tagline || "")
                                    color: StudioTheme.textSecondary
                                    font.pixelSize: Math.round(11 * root.uiScale)
                                    elide: Text.ElideRight
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                PillButton {
                                    Layout.fillWidth: true
                                    label: card.isActive ? "Customize" : "Load"
                                    iconName: "sliders"
                                    uiScale: root.uiScale
                                    onClicked: {
                                        if (!card.isActive) studio.applyPreset(card.modelData.id, false);
                                        root.openSddmEditor();
                                    }
                                }

                                PillButton {
                                    label: "Apply"
                                    iconName: "apply"
                                    primary: card.isActive
                                    enabled: !studio.busy
                                    uiScale: root.uiScale
                                    onClicked: studio.applyPreset(card.modelData.id, true)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
