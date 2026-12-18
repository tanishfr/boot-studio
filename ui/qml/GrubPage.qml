import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    property string searchQuery: ""
    property real uiScale: StudioTheme.uiScale
    property string activeTab: "all"

    signal askConfirm(string title, string message, string confirmLabel, var callback)
    signal clearSearch()

    readonly property var g: (studio.cfg && studio.cfg.grub) ? studio.cfg.grub : ({})
    readonly property var hwInfo: studio.hardwareInfo || ({})
    readonly property bool isGrub2: hwInfo.isGrub2 === undefined ? true : Boolean(hwInfo.isGrub2)
    readonly property string bootloaderType: String(hwInfo.bootloaderType || "grub2")
    readonly property string bootloaderReason: String(hwInfo.bootloaderReason || "")
    readonly property int detectedW: Number(hwInfo.resW || 1920)
    readonly property int detectedH: Number(hwInfo.resH || 1080)
    readonly property var grubDims: {
        const raw = String(opt("gfxMode", "auto")).trim();
        if (raw && raw.toLowerCase() !== "auto") {
            const parts = raw.split(",");
            for (let i = 0; i < parts.length; i++) {
                const m = /^(\d{3,4})x(\d{3,4})$/i.exec(parts[i].trim());
                if (m) {
                    const w = Number(m[1]), h = Number(m[2]);
                    if (w >= 800 && h >= 600) return { w: w, h: h };
                }
            }
        }
        return { w: detectedW, h: detectedH };
    }
    readonly property real grubAspect: Math.max(1.2, Math.min(2.4, grubDims.w / Math.max(1, grubDims.h)))
    readonly property bool isFrosted: {
        const pt = String(opt("presetTheme", "boot-studio"));
        return pt === "boot-studio" || pt === "macos-frosted";
    }
    readonly property int previewBlurPx: Math.min(20, Math.round(Number(opt("backgroundBlur", 4)) * 0.8))
    readonly property string gStyle: String(opt("layoutStyle", "frosted_glass"))
    readonly property bool isLight: String(opt("glassMode", "dark")) === "light"
    readonly property color tintCol: String(opt("cardTint", isLight ? "#f2f5fb" : "#121720"))
    readonly property color borderCol: String(opt("borderColor", "#ffffff"))
    readonly property color accentCol: String(opt("accentColor", "#98c4ff"))

    readonly property int searchMatchCount: cardPreset.visibleRowCount
        + (isFrosted ? (cardArch.visibleRowCount + cardTitles.visibleRowCount + cardBackdrop.visibleRowCount + cardCard.visibleRowCount + cardSelection.visibleRowCount) : 0)
        + cardGrubSys.visibleRowCount

    function opt(key, fallbackVal) {
        const v = g[key];
        return (v === undefined || v === null) ? fallbackVal : v;
    }

    function tabOn(id) {
        return activeTab === "all" || activeTab === id;
    }

    function timeoutPreviewText() {
        const tpl = String(opt("timeoutText", "Starting selected system in %d s"));
        const sec = String(opt("timeout", 5));
        return tpl.indexOf("%d") !== -1 ? tpl.replace("%d", sec) : tpl + " " + sec;
    }

    GrubFullPreviewWindow {
        id: fullPreviewWindow
        resolutionText: String(root.hwInfo.resolution || "1920x1080")
        previewRev: studio.previewRev
        busy: studio.busy
        onRerenderRequested: studio.renderGrubPreview(false)
        onApplyRequested: studio.applyTarget("grub")
    }

    Connections {
        target: studio
        function onFullGrubPreviewReady() {
            fullPreviewWindow.show();
            fullPreviewWindow.raise();
            fullPreviewWindow.requestActivate();
        }
    }

    readonly property bool pageActive: StackLayout.isCurrentItem

    ColumnLayout {
        visible: root.pageActive
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        // =====================================================================
        // PINNED LIVE PREVIEW & QUICK ACTIONS BAR
        // =====================================================================
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: topBarCol.implicitHeight + 22
            radius: StudioTheme.radiusCard
            color: StudioTheme.bgRowCard
            border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
            border.color: StudioTheme.borderSubtle

            ColumnLayout {
                id: topBarCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 11
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 20

                    // Interactive live GRUB monitor preview
                    GrubMiniPreview {
                        grubAspect: root.grubAspect
                        maxAvailWidth: topBarCol.width
                        isFrosted: root.isFrosted
                        presetTheme: String(root.opt("presetTheme", "boot-studio"))
                        previewBlurPx: root.previewBlurPx
                        previewRev: studio.previewRev
                        gStyle: root.gStyle
                        isLight: root.isLight
                        backgroundDim: Number(root.opt("backgroundDim", 0.34))
                        hudBrackets: Boolean(root.opt("hudBrackets", false))
                        showTitle: Boolean(root.opt("showTitle", true))
                        titleText: String(root.opt("titleText", "Boot Manager"))
                        titleColor: String(root.opt("titleColor", "#eef3fb"))
                        titleFont: String(root.opt("titleFont", "Space Grotesk"))
                        titleSize: Number(root.opt("titleSize", 40))
                        showCard: Boolean(root.opt("showCard", true))
                        cardTopPct: Number(root.opt("cardTopPct", 31))
                        cardWidthPct: Number(root.opt("cardWidthPct", 50))
                        cardHeightPct: Number(root.opt("cardHeightPct", 35))
                        cardRadius: Number(root.opt("cardRadius", 28))
                        cardOpacity: Number(root.opt("cardOpacity", 0.60))
                        borderOpacity: Number(root.opt("borderOpacity", 0.22))
                        tintCol: root.tintCol
                        borderCol: root.borderCol
                        accentCol: root.accentCol
                        itemSpacing: Number(root.opt("itemSpacing", 10))
                        itemHeight: Number(root.opt("itemHeight", 64))
                        selectionStyle: String(root.opt("selectionStyle", "glass_accent"))
                        showAccentBar: Boolean(root.opt("showAccentBar", true))
                        showIcons: Boolean(root.opt("showIcons", true))
                        itemFont: String(root.opt("itemFont", "Readex Pro"))
                        itemFontSize: Number(root.opt("itemFontSize", 26))
                        selectedItemColor: String(root.opt("selectedItemColor", "#ffffff"))
                        itemColor: String(root.opt("itemColor", "#b8c4d8"))
                        showTimeoutLabel: Boolean(root.opt("showTimeoutLabel", true))
                        timeoutText: root.timeoutPreviewText()
                        showHintBar: Boolean(root.opt("showHintBar", true))
                        hintText: String(root.opt("hintText", "↑↓ Select • Enter Boot"))
                    }

                    // Right Preview Info & Primary Actions
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                text: root.isFrosted
                                      ? ("GRUB2 Menu · " + root.grubDims.w + "×" + root.grubDims.h)
                                      : ("GRUB2 Theme · " + String(root.opt("presetTheme", "")))
                                color: StudioTheme.textPrimary
                                font.pixelSize: Math.round(14 * root.uiScale)
                                font.weight: Font.DemiBold
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Customize boot title text, card geometry, fonts, wallpaper blur, and dual-boot timeout."
                            color: StudioTheme.textSecondary
                            font.pixelSize: Math.round(11.5 * root.uiScale)
                            wrapMode: Text.WordWrap
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 8

                            PillButton {
                                label: studio.busy ? "Rendering..." : "Render Full Preview"
                                iconName: "eye"
                                enabled: !studio.busy
                                uiScale: root.uiScale
                                onClicked: studio.renderGrubPreview(true)
                            }

                            PillButton {
                                label: studio.busy ? "Applying..." : "Apply to GRUB"
                                iconName: "apply"
                                primary: true
                                enabled: !studio.busy && root.isGrub2
                                uiScale: root.uiScale
                                onClicked: studio.applyTarget("grub")
                            }

                            PillButton {
                                label: "Reset"
                                iconName: "reset"
                                enabled: !studio.busy
                                uiScale: root.uiScale
                                onClicked: root.askConfirm(
                                    "Reset GRUB2 Settings?",
                                    "Restore all Boot Menu (GRUB2) layout, card geometry, fonts, and timeout options back to defaults?",
                                    "Reset GRUB2",
                                    function() { studio.resetSection("grub"); }
                                )
                            }
                        }
                    }
                }

                // Non-GRUB / Immutable OS Notice
                Rectangle {
                    visible: !root.isGrub2
                    Layout.fillWidth: true
                    implicitHeight: grubWarnRow.implicitHeight + 14
                    radius: StudioTheme.isCapsular ? 12 : StudioTheme.radiusControl
                    color: StudioTheme.bgControl
                    border.width: StudioTheme.isLight ? 1 : 0
                    border.color: StudioTheme.borderSubtle

                    RowLayout {
                        id: grubWarnRow
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10

                        SvgGlyph {
                            iconName: "warning"
                            size: 16
                            color: StudioTheme.warning
                        }

                        Text {
                            Layout.fillWidth: true
                            color: StudioTheme.textPrimary
                            font.pixelSize: Math.round(12 * root.uiScale)
                            wrapMode: Text.WordWrap
                            text: root.bootloaderReason || ("Detected bootloader '" + root.bootloaderType + "'; GRUB2 apply is disabled to keep boot entries safe.")
                        }
                    }
                }

                Rectangle {
                    visible: !StudioTheme.isCapsular
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: StudioTheme.divider
                }

                SubTabBar {
                    Layout.fillWidth: true
                    tabs: [
                        { id: "all", label: "All Sections" },
                        { id: "style", label: "Preset & Style" },
                        { id: "titles", label: "Titles & Hints" },
                        { id: "backdrop", label: "Backdrop & Card" },
                        { id: "entries", label: "Entries & Icons" },
                        { id: "system", label: "System & Safety" }
                    ]
                    currentId: root.activeTab
                    uiScale: root.uiScale
                    onSelected: (tid) => root.activeTab = tid
                }
            }
        }

        // =====================================================================
        // SCROLLABLE GRUB SETTINGS GROUPS
        // =====================================================================
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: mainCol.implicitHeight + 16
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: 8
            }

            ColumnLayout {
                id: mainCol
                width: flick.width - 12
                spacing: Math.round(14 * root.uiScale)

                SettingCard {
                    id: cardPreset
                    title: "Active Bootloader Theme"
                    subtitle: "Switch between Studio's generated theme or installed third-party GRUB themes"
                    uiScale: root.uiScale
                    searchQuery: root.searchQuery

                    SegmentRow {
                        iconName: "palette"
                        tabActive: root.tabOn("style")
                        title: "GRUB theme generator or system preset"
                        description: "Use Studio Theme for live layout/typography customization, or select installed system themes"
                        keywords: "preset theme tela vimix frosted"
                        searchQuery: root.searchQuery
                        options: studio.grubPresets
                        currentId: {
                            const pt = String(root.opt("presetTheme", "boot-studio"));
                            return pt === "macos-frosted" ? "boot-studio" : pt;
                        }
                        uiScale: root.uiScale
                        onSelected: (v) => studio.setOpt("grub", "presetTheme", v)
                    }
                }

                // Visual Generator Options (Shown when Studio Theme is active)
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.isFrosted
                    spacing: Math.round(14 * root.uiScale)

                    SettingCard {
                        id: cardArch
                        title: "Layout Architecture & Baked Visual Effects"
                        uiScale: root.uiScale
                        searchQuery: root.searchQuery

                        PickerRow {
                            iconName: "layout"
                            tabActive: root.tabOn("style")
                            title: "GRUB card alignment & frame style"
                            description: "Aligns boot menu centered, split left/right, Cyber HUD, CRT Pixel, or cardless floating"
                            keywords: "layout alignment split cyber pixel hud"
                            searchQuery: root.searchQuery
                            choices: [
                                { id: "frosted_glass", label: "Centered Frosted Glass" },
                                { id: "split_left", label: "Split Left Column" },
                                { id: "split_right", label: "Split Right Column" },
                                { id: "cyber_hud", label: "Cyberpunk 2099 HUD" },
                                { id: "pixel_crt", label: "90s CRT Pixel Terminal" },
                                { id: "ephemeris_band", label: "Observatory Ephemeris Band" },
                                { id: "minimal_floating", label: "Minimal Cardless Floating" }
                            ]
                            currentValue: String(root.opt("layoutStyle", "frosted_glass"))
                            uiScale: root.uiScale
                            onPicked: (v) => studio.setOpt("grub", "layoutStyle", v)
                        }

                        SegmentRow {
                            tabActive: root.tabOn("style")
                            title: "Surface glass mode"
                            description: "Adapts icon & hint contrast for dark vs daylight wallpapers"
                            keywords: "light dark daylight mode glass"
                            searchQuery: root.searchQuery
                            options: [
                                { id: "dark", label: "Dark Glass" },
                                { id: "light", label: "Daylight Acrylic" }
                            ]
                            currentId: String(root.opt("glassMode", "dark"))
                            uiScale: root.uiScale
                            onSelected: (v) => {
                                studio.setOpts("grub", {
                                    glassMode: v,
                                    cardTint: v === "light" ? "#f2f5fb" : "#121720",
                                    itemColor: v === "light" ? "#364154" : "#b8c4d8",
                                    titleColor: v === "light" ? "#161c26" : "#eef3fb"
                                });
                            }
                        }

                        SwitchRow {
                            iconName: "terminal"
                            tabActive: root.tabOn("style")
                            title: "Bake Cyberpunk HUD corner L-brackets"
                            keywords: "hud brackets corners cyber"
                            searchQuery: root.searchQuery
                            checked: Boolean(root.opt("hudBrackets", false))
                            uiScale: root.uiScale
                            onToggled: (v) => studio.setOpt("grub", "hudBrackets", v)
                        }

                        SwitchRow {
                            tabActive: root.tabOn("style")
                            title: "Bake subtle CRT horizontal scanlines"
                            keywords: "scanlines crt retro"
                            searchQuery: root.searchQuery
                            checked: Boolean(root.opt("scanlines", false))
                            uiScale: root.uiScale
                            onToggled: (v) => studio.setOpt("grub", "scanlines", v)
                        }
                    }

                    SettingCard {
                        id: cardTitles
                        title: "Title, Countdown & Key Hints"
                        uiScale: root.uiScale
                        searchQuery: root.searchQuery

                        SwitchRow {
                            iconName: "type"
                            tabActive: root.tabOn("titles")
                            title: "Show header title above boot menu"
                            keywords: "title header text label"
                            searchQuery: root.searchQuery
                            checked: Boolean(root.opt("showTitle", true))
                            uiScale: root.uiScale
                            onToggled: (v) => studio.setOpt("grub", "showTitle", v)
                        }

                        TextRow {
                            tabActive: root.tabOn("titles")
                            title: "Header title text"
                            description: "Custom heading displayed above the menu card"
                            keywords: "boot manager title header text"
                            searchQuery: root.searchQuery
                            value: String(root.opt("titleText", "Boot Manager"))
                            placeholder: "Boot Manager"
                            uiScale: root.uiScale
                            onEdited: (v) => studio.setOpt("grub", "titleText", v)
                        }

                        PickerRow {
                            tabActive: root.tabOn("titles")
                            title: "Header title font"
                            keywords: "title font typography"
                            searchQuery: root.searchQuery
                            choices: studio.fontChoices
                            currentValue: String(root.opt("titleFont", "Space Grotesk"))
                            uiScale: root.uiScale
                            onPicked: (v) => studio.setOpt("grub", "titleFont", v)
                        }

                        StepperRow {
                            tabActive: root.tabOn("titles")
                            title: "Header title size"
                            keywords: "title size font px"
                            searchQuery: root.searchQuery
                            value: Number(root.opt("titleSize", 40))
                            from: 20; to: 72; stepSize: 2; suffix: "px"
                            uiScale: root.uiScale
                            onStepped: (v) => studio.setOpt("grub", "titleSize", v)
                        }

                        ColorSwatchRow {
                            tabActive: root.tabOn("titles")
                            title: "Header title color"
                            keywords: "title color hex"
                            searchQuery: root.searchQuery
                            value: String(root.opt("titleColor", "#eef3fb"))
                            swatches: ["#eef3fb", "#00e5ff", "#ff96aa", "#6cf2ff", "#161c26", "#ffd35a"]
                            uiScale: root.uiScale
                            onPicked: (v) => studio.setOpt("grub", "titleColor", v)
                        }

                        SwitchRow {
                            iconName: "clock"
                            tabActive: root.tabOn("titles")
                            title: "Show countdown line below card"
                            keywords: "countdown progress timer text"
                            searchQuery: root.searchQuery
                            checked: Boolean(root.opt("showTimeoutLabel", true))
                            uiScale: root.uiScale
                            onToggled: (v) => studio.setOpt("grub", "showTimeoutLabel", v)
                        }

                        TextRow {
                            tabActive: root.tabOn("titles")
                            title: "Countdown label format"
                            description: "Include %d where remaining seconds appear"
                            keywords: "countdown format seconds"
                            searchQuery: root.searchQuery
                            value: String(root.opt("timeoutText", "Starting selected system in %d s"))
                            uiScale: root.uiScale
                            onEdited: (v) => studio.setOpt("grub", "timeoutText", v)
                        }

                        SwitchRow {
                            tabActive: root.tabOn("titles")
                            title: "Show bottom keyboard hint capsule"
                            keywords: "hint pill shortcuts bottom"
                            searchQuery: root.searchQuery
                            checked: Boolean(root.opt("showHintBar", true))
                            uiScale: root.uiScale
                            onToggled: (v) => studio.setOpt("grub", "showHintBar", v)
                        }

                        TextRow {
                            tabActive: root.tabOn("titles")
                            title: "Bottom keyboard hint text"
                            keywords: "hint text keys shortcuts"
                            searchQuery: root.searchQuery
                            value: String(root.opt("hintText", "↑↓  Select    •    Enter  Boot    •    E  Edit    •    C  Console"))
                            uiScale: root.uiScale
                            onEdited: (v) => studio.setOpt("grub", "hintText", v)
                        }
                    }

                    SettingCard {
                        id: cardBackdrop
                        title: "Backdrop Wallpaper & Glass Card Geometry"
                        uiScale: root.uiScale
                        searchQuery: root.searchQuery

                        SegmentRow {
                            iconName: "folder"
                            tabActive: root.tabOn("backdrop")
                            title: "GRUB wallpaper source"
                            description: "Extracts a crisp static frame if SDDM uses an .mp4 video"
                            keywords: "wallpaper source sddm custom aurora"
                            searchQuery: root.searchQuery
                            options: [
                                { id: "same", label: "Match SDDM" },
                                { id: "default", label: "Built-in Aurora" },
                                { id: "custom", label: "Custom Image" }
                            ]
                            currentId: String(root.opt("wallpaperMode", "same"))
                            uiScale: root.uiScale
                            onSelected: (v) => studio.setOpt("grub", "wallpaperMode", v)
                        }

                        ActionRow {
                            tabActive: root.tabOn("backdrop")
                            featureEnabled: String(root.opt("wallpaperMode", "same")) === "custom"
                            title: "Custom GRUB wallpaper image"
                            description: String(root.opt("customWallpaperPath", "")) || "No file chosen yet (falling back to Aurora)"
                            keywords: "custom wallpaper file browse"
                            searchQuery: root.searchQuery
                            buttonLabel: "Choose Image..."
                            buttonIcon: "folder"
                            uiScale: root.uiScale
                            onPrimaryClicked: {
                                const picked = studio.pickMediaFile("Choose Custom GRUB Wallpaper", "", true);
                                if (picked) studio.setOpt("grub", "customWallpaperPath", picked);
                            }
                        }

                        SliderRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Background blur radius"
                            keywords: "background blur gaussian"
                            searchQuery: root.searchQuery
                            from: 0; to: 32; stepSize: 1; decimals: 0; suffix: " px"
                            value: Number(root.opt("backgroundBlur", 4))
                            uiScale: root.uiScale
                            onMoved: (v) => studio.setOpt("grub", "backgroundBlur", v)
                        }

                        SliderRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Background dim scrim"
                            keywords: "background dim dark opacity"
                            searchQuery: root.searchQuery
                            from: 0.0; to: 0.85; stepSize: 0.02; decimals: 2
                            value: Number(root.opt("backgroundDim", 0.34))
                            uiScale: root.uiScale
                            onMoved: (v) => studio.setOpt("grub", "backgroundDim", v)
                        }
                    }

                    SettingCard {
                        id: cardCard
                        title: "Menu Card Appearance & Placement"
                        uiScale: root.uiScale
                        searchQuery: root.searchQuery

                        SwitchRow {
                            iconName: "layout"
                            tabActive: root.tabOn("backdrop")
                            title: "Show frosted menu panel"
                            keywords: "frosted glass panel card"
                            searchQuery: root.searchQuery
                            checked: Boolean(root.opt("showCard", true))
                            uiScale: root.uiScale
                            onToggled: (v) => studio.setOpt("grub", "showCard", v)
                        }

                        ColorSwatchRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Card backdrop tint color"
                            keywords: "card tint color hex"
                            searchQuery: root.searchQuery
                            value: String(root.opt("cardTint", "#121720"))
                            swatches: ["#121720", "#090d16", "#180b10", "#120c1f", "#f2f5fb"]
                            uiScale: root.uiScale
                            onPicked: (v) => studio.setOpt("grub", "cardTint", v)
                        }

                        ColorSwatchRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Card border accent color"
                            keywords: "card border color hex"
                            searchQuery: root.searchQuery
                            value: String(root.opt("borderColor", "#ffffff"))
                            swatches: ["#ffffff", "#00e5ff", "#ff5ea8", "#ff7a92", "#98c4ff"]
                            uiScale: root.uiScale
                            onPicked: (v) => studio.setOpt("grub", "borderColor", v)
                        }

                        StepperRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Baked glass blur intensity"
                            keywords: "card blur frost glass"
                            searchQuery: root.searchQuery
                            value: Number(root.opt("cardBlur", 34))
                            from: 0; to: 80; stepSize: 2; suffix: "px"
                            uiScale: root.uiScale
                            onStepped: (v) => studio.setOpt("grub", "cardBlur", v)
                        }

                        SliderRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Card glass opacity"
                            keywords: "card opacity tint"
                            searchQuery: root.searchQuery
                            from: 0.15; to: 0.90; stepSize: 0.02; decimals: 2
                            value: Number(root.opt("cardOpacity", 0.60))
                            uiScale: root.uiScale
                            onMoved: (v) => studio.setOpt("grub", "cardOpacity", v)
                        }

                        StepperRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Card corner radius"
                            keywords: "radius corners card"
                            searchQuery: root.searchQuery
                            value: Number(root.opt("cardRadius", 28))
                            from: 0; to: 48; stepSize: 2; suffix: "px"
                            uiScale: root.uiScale
                            onStepped: (v) => studio.setOpt("grub", "cardRadius", v)
                        }

                        SliderRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Card width (% of screen)"
                            keywords: "width geometry menu"
                            searchQuery: root.searchQuery
                            from: 35; to: 75; stepSize: 1; decimals: 0; suffix: "%"
                            value: Number(root.opt("cardWidthPct", 50))
                            uiScale: root.uiScale
                            onMoved: (v) => studio.setOpt("grub", "cardWidthPct", Math.round(v))
                        }

                        SliderRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Card height (% of screen)"
                            keywords: "height geometry menu"
                            searchQuery: root.searchQuery
                            from: 18; to: 62; stepSize: 1; decimals: 0; suffix: "%"
                            value: Number(root.opt("cardHeightPct", 35))
                            uiScale: root.uiScale
                            onMoved: (v) => studio.setOpt("grub", "cardHeightPct", Math.round(v))
                        }

                        SliderRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Card vertical position (% from top)"
                            keywords: "top offset position"
                            searchQuery: root.searchQuery
                            from: 6; to: 68; stepSize: 1; decimals: 0; suffix: "%"
                            value: Number(root.opt("cardTopPct", 31))
                            uiScale: root.uiScale
                            onMoved: (v) => studio.setOpt("grub", "cardTopPct", Math.round(v))
                        }

                        SliderRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Card border opacity"
                            keywords: "border highlight outline"
                            searchQuery: root.searchQuery
                            from: 0.0; to: 0.90; stepSize: 0.02; decimals: 2
                            value: Number(root.opt("borderOpacity", 0.22))
                            uiScale: root.uiScale
                            onMoved: (v) => studio.setOpt("grub", "borderOpacity", v)
                        }

                        SwitchRow {
                            tabActive: root.tabOn("backdrop")
                            title: "Soft ambient card drop shadow"
                            keywords: "shadow depth"
                            searchQuery: root.searchQuery
                            checked: Boolean(root.opt("cardShadow", true))
                            uiScale: root.uiScale
                            onToggled: (v) => studio.setOpt("grub", "cardShadow", v)
                        }
                    }

                    SettingCard {
                        id: cardSelection
                        title: "Selection Pill, Typography & OS Icons"
                        uiScale: root.uiScale
                        searchQuery: root.searchQuery

                        SegmentRow {
                            iconName: "palette"
                            tabActive: root.tabOn("entries")
                            title: "Selected row highlight style"
                            keywords: "selection pill highlight accent"
                            searchQuery: root.searchQuery
                            options: [
                                { id: "glass_accent", label: "Frosted Accent" },
                                { id: "solid_accent", label: "Solid Accent" },
                                { id: "glass_neutral", label: "Neutral Glass" },
                                { id: "outline_glow", label: "Outline Glow" }
                            ]
                            currentId: String(root.opt("selectionStyle", "glass_accent"))
                            uiScale: root.uiScale
                            onSelected: (v) => studio.setOpt("grub", "selectionStyle", v)
                        }

                        ColorSwatchRow {
                            tabActive: root.tabOn("entries")
                            title: "Selection accent color"
                            keywords: "accent color swatch hex"
                            searchQuery: root.searchQuery
                            value: String(root.opt("accentColor", "#98c4ff"))
                            swatches: ["#98c4ff", "#00e5ff", "#ff4769", "#ff5ea8", "#4f7df3", "#ffd35a"]
                            uiScale: root.uiScale
                            onPicked: (v) => studio.setOpt("grub", "accentColor", v)
                        }

                        SwitchRow {
                            tabActive: root.tabOn("entries")
                            title: "Show left accent indicator bar"
                            keywords: "accent bar indicator"
                            searchQuery: root.searchQuery
                            checked: Boolean(root.opt("showAccentBar", true))
                            uiScale: root.uiScale
                            onToggled: (v) => studio.setOpt("grub", "showAccentBar", v)
                        }

                        PickerRow {
                            iconName: "type"
                            tabActive: root.tabOn("entries")
                            title: "Boot entry font"
                            keywords: "entry font family"
                            searchQuery: root.searchQuery
                            choices: studio.fontChoices
                            currentValue: String(root.opt("itemFont", "Readex Pro"))
                            uiScale: root.uiScale
                            onPicked: (v) => studio.setOpt("grub", "itemFont", v)
                        }

                        StepperRow {
                            tabActive: root.tabOn("entries")
                            title: "Boot entry font size"
                            keywords: "entry font size px"
                            searchQuery: root.searchQuery
                            value: Number(root.opt("itemFontSize", 26))
                            from: 16; to: 40; stepSize: 2; suffix: "px"
                            uiScale: root.uiScale
                            onStepped: (v) => studio.setOpt("grub", "itemFontSize", v)
                        }

                        ColorSwatchRow {
                            tabActive: root.tabOn("entries")
                            title: "Unselected entry text color"
                            keywords: "item color unselected"
                            searchQuery: root.searchQuery
                            value: String(root.opt("itemColor", "#b8c4d8"))
                            swatches: ["#b8c4d8", "#9aa8be", "#d8e0ec", "#364154"]
                            uiScale: root.uiScale
                            onPicked: (v) => studio.setOpt("grub", "itemColor", v)
                        }

                        ColorSwatchRow {
                            tabActive: root.tabOn("entries")
                            title: "Selected entry text color"
                            keywords: "selected color text"
                            searchQuery: root.searchQuery
                            value: String(root.opt("selectedItemColor", "#ffffff"))
                            swatches: ["#ffffff", "#f0f5ff", "#0c0714"]
                            uiScale: root.uiScale
                            onPicked: (v) => studio.setOpt("grub", "selectedItemColor", v)
                        }

                        StepperRow {
                            tabActive: root.tabOn("entries")
                            title: "Entry row height"
                            keywords: "row height spacing"
                            searchQuery: root.searchQuery
                            value: Number(root.opt("itemHeight", 64))
                            from: 40; to: 96; stepSize: 4; suffix: "px"
                            uiScale: root.uiScale
                            onStepped: (v) => studio.setOpt("grub", "itemHeight", v)
                        }

                        StepperRow {
                            tabActive: root.tabOn("entries")
                            title: "Gap between boot entries"
                            keywords: "item spacing gap"
                            searchQuery: root.searchQuery
                            value: Number(root.opt("itemSpacing", 10))
                            from: 2; to: 28; stepSize: 2; suffix: "px"
                            uiScale: root.uiScale
                            onStepped: (v) => studio.setOpt("grub", "itemSpacing", v)
                        }

                        SwitchRow {
                            tabActive: root.tabOn("entries")
                            title: "Show OS & firmware icons"
                            keywords: "icons linux windows uefi"
                            searchQuery: root.searchQuery
                            checked: Boolean(root.opt("showIcons", true))
                            uiScale: root.uiScale
                            onToggled: (v) => studio.setOpt("grub", "showIcons", v)
                        }

                        StepperRow {
                            tabActive: root.tabOn("entries")
                            title: "OS icon size"
                            keywords: "icon size"
                            searchQuery: root.searchQuery
                            value: Number(root.opt("iconSize", 40))
                            from: 24; to: 64; stepSize: 4; suffix: "px"
                            uiScale: root.uiScale
                            onStepped: (v) => studio.setOpt("grub", "iconSize", v)
                        }

                        SwitchRow {
                            tabActive: root.tabOn("entries")
                            title: "Show minimal scrollbar when menu overflows"
                            keywords: "scrollbar"
                            searchQuery: root.searchQuery
                            checked: Boolean(root.opt("showScrollbar", true))
                            uiScale: root.uiScale
                            onToggled: (v) => studio.setOpt("grub", "showScrollbar", v)
                        }
                    }
                }

                SettingCard {
                    id: cardGrubSys
                    title: "GRUB2 System & Boot Safety Options (/etc/default/grub)"
                    subtitle: "Safe bootloader variables written with timestamped config backup before regenerating grub.cfg"
                    uiScale: root.uiScale
                    searchQuery: root.searchQuery

                    StepperRow {
                        iconName: "clock"
                        tabActive: root.tabOn("system")
                        title: "Boot menu countdown timeout"
                        description: "Seconds before booting default OS"
                        keywords: "timeout seconds countdown"
                        searchQuery: root.searchQuery
                        value: Number(root.opt("timeout", 5))
                        from: 0; to: 60; stepSize: 1; suffix: "s"
                        uiScale: root.uiScale
                        onStepped: (v) => studio.setOpt("grub", "timeout", v)
                    }

                    SegmentRow {
                        tabActive: root.tabOn("system")
                        title: "Timeout display mode"
                        keywords: "timeout style menu hidden countdown"
                        searchQuery: root.searchQuery
                        options: [
                            { id: "menu", label: "Show Menu" },
                            { id: "countdown", label: "Countdown" },
                            { id: "hidden", label: "Hidden" }
                        ]
                        currentId: String(root.opt("timeoutStyle", "menu"))
                        uiScale: root.uiScale
                        onSelected: (v) => studio.setOpt("grub", "timeoutStyle", v)
                    }

                    PickerRow {
                        iconName: "monitor"
                        tabActive: root.tabOn("system")
                        title: "UEFI framebuffer resolution (GRUB_GFXMODE)"
                        description: "Auto matches your display natively; explicit chains protect non-standard UEFI panels"
                        keywords: "resolution gfxmode display"
                        searchQuery: root.searchQuery
                        choices: {
                            const det = root.detectedW + "x" + root.detectedH + ",auto";
                            const base = [
                                "auto",
                                det,
                                "1920x1080,1280x720,auto",
                                "2560x1600,1920x1200,auto",
                                "2560x1440,1920x1080,auto",
                                "3440x1440,2560x1440,1920x1080,auto",
                                "1366x768,1280x720,auto",
                                "3840x2400,2560x1600,auto"
                            ];
                            return base.filter((v, i, a) => a.indexOf(v) === i);
                        }
                        currentValue: String(root.opt("gfxMode", "auto"))
                        uiScale: root.uiScale
                        onPicked: (v) => studio.setOpt("grub", "gfxMode", v)
                    }

                    SwitchRow {
                        iconName: "shield"
                        tabActive: root.tabOn("system")
                        title: "Detect Windows & dual-boot OS entries (os-prober)"
                        keywords: "windows dualboot os-prober"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("osProber", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("grub", "osProber", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("system")
                        title: "Remember last booted OS across reboots"
                        keywords: "savedefault remember last entry"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("rememberLastEntry", false))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("grub", "rememberLastEntry", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("system")
                        title: "Fedora menu auto-hide in single-OS mode"
                        description: "Sets menu_auto_hide in grubenv (Fedora GRUB2 patch; use Timeout Style = Hidden on other distros)"
                        keywords: "auto hide fedora grubenv"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("menuAutoHide", false))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("grub", "menuAutoHide", v)
                    }
                }

                EmptySearchHint {
                    query: root.searchQuery
                    matchCount: root.searchMatchCount
                    uiScale: root.uiScale
                    onClearRequested: root.clearSearch()
                }
            }
        }
    }
}
