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

    readonly property var s: (studio.cfg && studio.cfg.sddm) ? studio.cfg.sddm : ({})
    readonly property var hwInfo: studio.hardwareInfo || ({})
    readonly property string dmActive: String(hwInfo.dmActive || "sddm")
    readonly property bool sddmReady: hwInfo.sddmReady === undefined ? true : Boolean(hwInfo.sddmReady)
    readonly property int greeterQt: Number(hwInfo.greeterQt || 6)
    readonly property string previousDm: String(hwInfo.previousDm || "")
    readonly property real panelAspect: {
        const rw = Number(hwInfo.resW || 1920);
        const rh = Number(hwInfo.resH || 1080);
        return Math.max(1.2, Math.min(2.4, rw / Math.max(1, rh)));
    }
    readonly property string avUrl: studio.resolveMediaUrl("avatar", String(studio.previewRev))
    readonly property bool isGifAvatar: avUrl.toLowerCase().endsWith(".gif")
    readonly property int previewBlurPx: Math.round(Number(opt("backgroundBlur", 0.28)) * 18)
    readonly property string lm: String(opt("layoutMode", "macos_center"))
    readonly property string clkSt: String(opt("clockStyle", "stacked_sans"))
    readonly property string inpSt: String(opt("inputStyle", "capsule"))
    readonly property string avSt: String(opt("avatarStyle", "circle"))
    readonly property bool isSplitLeft: lm === "split_left"
    readonly property bool isSplitRight: lm === "split_right"
    readonly property bool isTerminal: lm === "terminal_osc"
    readonly property bool isManga: lm === "manga_editorial"
    readonly property bool isSplit: isSplitLeft || isSplitRight
    readonly property bool isFullSplit: isSplit || isTerminal
    readonly property bool isCorner: lm === "qylock_corner"
    readonly property bool isQuad: lm === "corners_quad"
    readonly property bool isMinimal: lm === "minimal_zen"
    readonly property bool isCyber: lm === "cyber_hud"
    readonly property bool isPixel: lm === "pixel_retro"
    readonly property bool isBrutalist: lm === "brutalist_card"
    readonly property bool isBento: lm === "material_bento"
    readonly property bool isMinimalBar: inpSt === "minimal_bar"
    readonly property bool isLight: String(opt("glassMode", "dark")) === "light"
    readonly property color accentCol: String(opt("accentColor", "#98c4ff"))
    readonly property color cardTintCol: String(opt("cardTint", isLight ? "#f4f7fc" : "#141820"))
    readonly property color fgCol: String(opt("textColor", isLight ? "#161c26" : "#f4f7fc"))
    readonly property color borderCol: String(opt("borderColor", "#ffffff"))
    readonly property bool isVideoWp: studio.isVideoFile(String(opt("wallpaperPath", "")))

    readonly property int searchMatchCount: cardLayout.visibleRowCount + cardColors.visibleRowCount + cardMedia.visibleRowCount + cardClock.visibleRowCount + cardWidgets.visibleRowCount + cardSystem.visibleRowCount

    function opt(key, fallbackVal) {
        const v = s[key];
        return (v === undefined || v === null) ? fallbackVal : v;
    }

    function fileBasename(p) {
        if (!p) return "Built-in Aurora (default)";
        const clean = String(p).split("/");
        return clean[clean.length - 1] || p;
    }

    function tabOn(id) {
        return activeTab === "all" || activeTab === id;
    }

    function prettyLayoutName(v) {
        const m = {
            macos_center: "Centered Card", split_left: "Left Rail", split_right: "Right Rail",
            qylock_corner: "Corner", minimal_zen: "Minimal Cardless", cyber_hud: "HUD Frame",
            pixel_retro: "CRT Window", brutalist_card: "Offset Shadow", material_bento: "Bento Split",
            manga_editorial: "Editorial Ink", corners_quad: "4-Corner", terminal_osc: "Console Rail"
        };
        return m[v] || String(v).replace(/_/g, " ");
    }

    function prettyClockName(v) {
        const m = {
            stacked_sans: "Stacked Sans", vertical_hero: "Vertical Hero", editorial_giant: "Editorial",
            cyber_telemetry: "Telemetry", retro_crt: "CRT Box", minimal_line: "Hairline",
            pixel_stacked_duo: "Two-Tone Duo", orbital_ring: "Orbital Arc", tape_reel: "Tape Reels",
            terminal_prompt: "TTY Prompt"
        };
        return m[v] || String(v).replace(/_/g, " ");
    }

    function prettyInputName(v) {
        const m = {
            capsule: "Capsule", pill_glow: "Soft Pill", underlined: "Underline", underline: "Underline",
            brutalist_keycap: "Offset Keycap", terminal_line: "TTY Prompt",
            cyber_bracket: "Bracket Bar", retro_bevel: "Terminal + OK",
            stacked_astronaut: "Stacked Sign-In", minimal_bar: "Slim Bar",
            glass_box: "Glass Box", retro_block: "Retro Block",
            brutal_outline: "Hard Border", cyber_auth: "HUD Bar",
            terminal_cursor: "TTY Prompt", split_pill: "Split Pill"
        };
        return m[v] || String(v).replace(/_/g, " ");
    }

    readonly property bool pageActive: StackLayout.isCurrentItem

    ColumnLayout {
        visible: root.pageActive
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        // =====================================================================
        // PINNED LIVE PREVIEW & QUICK ACTIONS BAR (Never scrolls out of view!)
        // =====================================================================
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: topHeroCol.implicitHeight + 22
            radius: StudioTheme.radiusCard
            color: StudioTheme.bgRowCard
            border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
            border.color: StudioTheme.borderSubtle

            ColumnLayout {
                id: topHeroCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 11
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 20

                    // Interactive live SDDM monitor preview mirroring configured layout
                    SddmMiniPreview {
                        panelAspect: root.panelAspect
                        maxAvailWidth: topHeroCol.width
                        lm: root.lm
                        clkSt: root.clkSt
                        inpSt: root.inpSt
                        avSt: root.avSt
                        avUrl: root.avUrl
                        isGifAvatar: root.isGifAvatar
                        previewBlurPx: root.previewBlurPx
                        previewRev: studio.previewRev
                        backgroundDim: Number(root.opt("backgroundDim", 0.35))
                        hudBrackets: Boolean(root.opt("hudBrackets", false))
                        showClock: Boolean(root.opt("showClock", true))
                        showDate: Boolean(root.opt("showDate", true))
                        clock24h: Boolean(root.opt("clock24h", false))
                        showSeconds: Boolean(root.opt("showSeconds", false))
                        clockSize: Number(root.opt("clockSize", 84))
                        fontFamily: String(root.opt("fontFamily", "Readex Pro"))
                        clockFontFamily: String(root.opt("clockFontFamily", "Space Grotesk"))
                        hardShadow: Boolean(root.opt("hardShadow", false))
                        showCard: Boolean(root.opt("showCard", true))
                        cardWidth: Number(root.opt("cardWidth", 350))
                        cardRadius: Number(root.opt("cardRadius", 28))
                        cardOpacity: Number(root.opt("cardOpacity", 0.56))
                        borderWidth: Number(root.opt("borderWidth", 1))
                        borderOpacity: Number(root.opt("borderOpacity", 0.14))
                        showAvatar: Boolean(root.opt("showAvatar", true))
                        showUserName: Boolean(root.opt("showUserName", true))
                        greetingText: String(root.opt("greetingText", ""))
                        useShapePasswordChars: Boolean(root.opt("useShapePasswordChars", true))
                        isLight: root.isLight
                        accentCol: root.accentCol
                        cardTintCol: root.cardTintCol
                        fgCol: root.fgCol
                        borderCol: root.borderCol
                    }

                    // Preview Status & Primary SDDM Actions
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                text: "SDDM Login Screen · " + root.prettyLayoutName(root.lm)
                                color: StudioTheme.textPrimary
                                font.pixelSize: Math.round(14 * root.uiScale)
                                font.weight: Font.DemiBold
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.prettyClockName(root.clkSt) + " · " + root.prettyInputName(root.inpSt) + " · " + (root.isLight ? "Daylight" : "Dark") + (root.isVideoWp ? " · Video" : "")
                            color: StudioTheme.textSecondary
                            font.pixelSize: Math.round(11.5 * root.uiScale)
                            wrapMode: Text.WordWrap
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 8

                            PillButton {
                                label: "Preview"
                                iconName: "eye"
                                enabled: !studio.busy
                                uiScale: root.uiScale
                                onClicked: studio.testSddmGreeter()
                            }

                            PillButton {
                                label: studio.busy ? "Applying..." : "Apply"
                                iconName: "apply"
                                primary: true
                                enabled: !studio.busy && root.sddmReady
                                uiScale: root.uiScale
                                onClicked: studio.applyTarget("sddm")
                            }

                            PillButton {
                                label: "Reset"
                                iconName: "reset"
                                enabled: !studio.busy
                                uiScale: root.uiScale
                                onClicked: root.askConfirm(
                                    "Reset SDDM Settings?",
                                    "Restore all Login Screen (SDDM) layout, wallpaper, clock, and widget options back to factory defaults?",
                                    "Reset SDDM",
                                    function() { studio.resetSection("sddm"); }
                                )
                            }
                        }
                    }
                }

                // Contextual Login Manager Compatibility Notice (hidden when native SDDM Qt6 is already active)
                Rectangle {
                    visible: !root.sddmReady || root.dmActive !== "sddm" || root.previousDm.length > 0
                    Layout.fillWidth: true
                    implicitHeight: dmNoticeRow.implicitHeight + 14
                    radius: StudioTheme.isCapsular ? 12 : StudioTheme.radiusControl
                    color: StudioTheme.bgControl
                    border.width: StudioTheme.isLight ? 1 : 0
                    border.color: StudioTheme.borderSubtle

                    RowLayout {
                        id: dmNoticeRow
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 10

                        SvgGlyph {
                            iconName: root.sddmReady ? "info" : "warning"
                            size: 16
                            color: root.sddmReady ? StudioTheme.accent : StudioTheme.warning
                        }

                        Text {
                            Layout.fillWidth: true
                            color: StudioTheme.textPrimary
                            font.pixelSize: Math.round(12 * root.uiScale)
                            wrapMode: Text.WordWrap
                            text: {
                                if (!root.sddmReady) {
                                    return root.greeterQt === 5
                                        ? "SDDM Qt5 detected without sddm-greeter-qt6. Install SDDM with Qt6 support before applying these themes at boot."
                                        : "SDDM (Qt6) is not installed on this device. Install SDDM Qt6 before switching the login manager.";
                                }
                                if (root.dmActive !== "sddm") {
                                    return "Active login manager is " + root.dmActive.toUpperCase() + ". Apply prepares SDDM files, and switching display-manager enables them at boot.";
                                }
                                return "Switched to SDDM from " + root.previousDm.replace(".service", "").toUpperCase() + ".";
                            }
                        }

                        PillButton {
                            visible: root.sddmReady && root.dmActive !== "sddm"
                            label: "Switch to SDDM"
                            iconName: "login"
                            primary: true
                            enabled: !studio.busy
                            uiScale: root.uiScale
                            onClicked: root.askConfirm(
                                "Switch Login Manager to SDDM?",
                                "This enables sddm.service for future boots (your current session will keep running) and saves " + root.dmActive.toUpperCase() + " so you can restore it anytime.",
                                "Enable SDDM",
                                function() { studio.switchDisplayManager("sddm"); }
                            )
                        }

                        PillButton {
                            visible: root.dmActive === "sddm" && root.previousDm.length > 0
                            label: "Restore " + root.previousDm.replace(".service", "").toUpperCase()
                            iconName: "reset"
                            enabled: !studio.busy
                            uiScale: root.uiScale
                            onClicked: root.askConfirm(
                                "Restore Previous Login Manager?",
                                "Switch display-manager back to " + root.previousDm + " for future boots?",
                                "Restore",
                                function() { studio.switchDisplayManager("restore"); }
                            )
                        }
                    }
                }

                Rectangle {
                    visible: !StudioTheme.isCapsular
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: StudioTheme.divider
                }

                // Category Section Sub-Tabs (keeps groups scannable with minimal scrolling)
                SubTabBar {
                    Layout.fillWidth: true
                    tabs: [
                        { id: "all", label: "All Sections" },
                        { id: "layout", label: "Layout & Style" },
                        { id: "surface", label: "Colors & Card" },
                        { id: "media", label: "Media & Profile" },
                        { id: "clock", label: "Clock & Widgets" },
                        { id: "system", label: "Display & Input" }
                    ]
                    currentId: root.activeTab
                    uiScale: root.uiScale
                    onSelected: (tid) => root.activeTab = tid
                }
            }
        }

        // =====================================================================
        // SCROLLABLE SETTINGS GROUPS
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
                    id: cardLayout
                    title: "Layout Architecture & Interactive Effects"
                    subtitle: "Choose geometry, clock structure, input field style, and optional Canvas shaders"
                    uiScale: root.uiScale
                    searchQuery: root.searchQuery

                    PickerRow {
                        iconName: "layout"
                        tabActive: root.tabOn("layout")
                        title: "Greeter layout architecture"
                        description: "Repositions clock, card, session dock, and canvas spacing"
                        keywords: "layout architecture corner split cyber pixel minimal brutalist bento editorial terminal"
                        searchQuery: root.searchQuery
                        choices: [
                            { id: "macos_center", label: "Centered Frosted Card" },
                            { id: "split_left", label: "Split Left Sidebar" },
                            { id: "split_right", label: "Split Right Sidebar" },
                            { id: "qylock_corner", label: "Editorial Corner" },
                            { id: "brutalist_card", label: "Bold Offset Shadow" },
                            { id: "material_bento", label: "Two-Column Split" },
                            { id: "manga_editorial", label: "Editorial Ink Panel" },
                            { id: "corners_quad", label: "Four-Corner Open Panorama" },
                            { id: "terminal_osc", label: "Split Console Rail" },
                            { id: "ephemeris_band", label: "Observatory Ephemeris Band" },
                            { id: "cyber_hud", label: "HUD Corner Frame" },
                            { id: "pixel_retro", label: "Retro Framed Window" },
                            { id: "minimal_zen", label: "Minimal Cardless" }
                        ]
                        currentValue: String(root.opt("layoutMode", "macos_center"))
                        uiScale: root.uiScale
                        onPicked: (v) => studio.setOpt("sddm", "layoutMode", v)
                    }

                    PickerRow {
                        iconName: "clock"
                        tabActive: root.tabOn("layout")
                        title: "Clock & date engine"
                        description: "Controls time presentation across horology, pixel, telemetry, and tape styles"
                        keywords: "clock style vertical hero editorial telemetry retro pixel orbital tape terminal"
                        searchQuery: root.searchQuery
                        choices: [
                            { id: "stacked_sans", label: "Stacked Sans (Standard)" },
                            { id: "vertical_hero", label: "Vertical Hour / Min Hero" },
                            { id: "pixel_stacked_duo", label: "Material Two-Tone Pixel Duo" },
                            { id: "editorial_giant", label: "Editorial Giant + Rule" },
                            { id: "orbital_ring", label: "Horology Orbital Planet Arc" },
                            { id: "tape_reel", label: "Mechanical Tape Film Reels" },
                            { id: "terminal_prompt", label: "TTY / Wired Live Prompt" },
                            { id: "ephemeris_chart", label: "Observatory Vernier Chart" },
                            { id: "cyber_telemetry", label: "Cyber Monospace Telemetry" },
                            { id: "retro_crt", label: "90s CRT Digital Box" },
                            { id: "minimal_line", label: "Minimal Airy Hairline" }
                        ]
                        currentValue: String(root.opt("clockStyle", "stacked_sans"))
                        uiScale: root.uiScale
                        onPicked: (v) => studio.setOpt("sddm", "clockStyle", v)
                    }

                    PickerRow {
                        iconName: "sliders"
                        tabActive: root.tabOn("layout")
                        title: "Password entry geometry"
                        description: "Mix and match oval pills, keycaps, underlines, Cyber AUTH bars, or terminal prompts"
                        keywords: "password box input underline retro bracket bar keycap terminal"
                        searchQuery: root.searchQuery
                        choices: [
                            { id: "capsule", label: "Oval Pill Capsule" },
                            { id: "brutalist_keycap", label: "Offset Hard Keycap" },
                            { id: "terminal_line", label: "TTY Console pass> Line" },
                            { id: "underline", label: "Minimalist Hairline Underline" },
                            { id: "cyber_bracket", label: "Bracket Input + Action Bar" },
                            { id: "retro_bevel", label: "Terminal > + [OK] Button" },
                            { id: "stacked_astronaut", label: "Stacked Input + Sign In" },
                            { id: "minimal_bar", label: "Slim Horizontal Bar" }
                        ]
                        currentValue: String(root.opt("inputStyle", "capsule"))
                        uiScale: root.uiScale
                        onPicked: (v) => studio.setOpt("sddm", "inputStyle", v)
                    }

                    PickerRow {
                        iconName: "login"
                        tabActive: root.tabOn("layout")
                        title: "User identity & avatar frame"
                        keywords: "avatar badge circle square chip hidden"
                        searchQuery: root.searchQuery
                        choices: [
                            { id: "circle", label: "Round Portrait Circle" },
                            { id: "square_badge", label: "Side-by-Side Avatar + Name" },
                            { id: "inline_chip", label: "Compact Avatar + Name Row" },
                            { id: "hidden", label: "Text Only (No Avatar)" }
                        ]
                        currentValue: String(root.opt("avatarStyle", "circle"))
                        uiScale: root.uiScale
                        onPicked: (v) => studio.setOpt("sddm", "avatarStyle", v)
                    }

                    PickerRow {
                        tabActive: root.tabOn("layout")
                        title: "Power & session dock style"
                        keywords: "power buttons session dock cyber tabs retro keys"
                        searchQuery: root.searchQuery
                        choices: [
                            { id: "macos_pills", label: "Round Icon Buttons" },
                            { id: "minimal_text", label: "Minimal Borderless Text Links" },
                            { id: "cyber_tabs", label: "Cyber Brackets [SLP] [ENV]" },
                            { id: "retro_keys", label: "Retro F1-F3 Shortcut Keys" }
                        ]
                        currentValue: String(root.opt("powerStyle", "macos_pills"))
                        uiScale: root.uiScale
                        onPicked: (v) => studio.setOpt("sddm", "powerStyle", v)
                    }

                    SwitchRow {
                        iconName: "terminal"
                        tabActive: root.tabOn("layout")
                        title: "Cyberpunk HUD L-corner brackets"
                        keywords: "cyber hud brackets corners"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("hudBrackets", false))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "hudBrackets", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("layout")
                        title: "CRT / Retro horizontal scanlines"
                        keywords: "scanlines crt retro pixel"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("scanlines", false))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "scanlines", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("layout")
                        title: "Animated Matrix digital rain overlay"
                        keywords: "matrix digital rain canvas hacker"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("matrixRain", false))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "matrixRain", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("layout")
                        title: "Live oscilloscope signal waveform"
                        keywords: "oscilloscope wave telemetry canvas"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("oscilloscope", false))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "oscilloscope", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("layout")
                        title: "Neo-Brutalist hard offset card shadow"
                        keywords: "brutalist shadow drop ink frame"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("hardShadow", false))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "hardShadow", v)
                    }

                    TextRow {
                        tabActive: root.tabOn("layout")
                        title: "HUD / Terminal header tag label"
                        description: "Optional monospaced status line above avatar (e.g. SYS://AUTH_LINK)"
                        keywords: "header tag badge terminal hud"
                        searchQuery: root.searchQuery
                        value: String(root.opt("headerTagText", ""))
                        placeholder: "e.g. SYS://AUTH_LINK [SEAT-0]"
                        uiScale: root.uiScale
                        onEdited: (v) => studio.setOpt("sddm", "headerTagText", v)
                    }
                }

                SettingCard {
                    id: cardColors
                    title: "Colors, Frosted Card & Borders"
                    subtitle: "Customize glass surface polarity, custom colors, blur radius, and border geometry"
                    uiScale: root.uiScale
                    searchQuery: root.searchQuery

                    SegmentRow {
                        iconName: "palette"
                        tabActive: root.tabOn("surface")
                        title: "Surface glass & ink polarity"
                        description: "Automatically adapts baseline card tint, text ink, and borders"
                        keywords: "light dark glass theme mode"
                        searchQuery: root.searchQuery
                        options: [
                            { id: "dark", label: "Dark Frosted" },
                            { id: "light", label: "Daylight Acrylic" }
                        ]
                        currentId: String(root.opt("glassMode", "dark"))
                        uiScale: root.uiScale
                        onSelected: (v) => {
                            if (v === "light") {
                                studio.setOpts("sddm", {
                                    glassMode: v,
                                    cardTint: "#f4f7fc",
                                    textColor: "#161c26",
                                    borderColor: "#ffffff",
                                    borderOpacity: 0.65
                                });
                            } else {
                                studio.setOpts("sddm", {
                                    glassMode: v,
                                    cardTint: "#141820",
                                    textColor: "#f4f7fc",
                                    borderColor: "#ffffff",
                                    borderOpacity: 0.16
                                });
                            }
                        }
                    }

                    ColorSwatchRow {
                        tabActive: root.tabOn("surface")
                        title: "Accent & highlight color"
                        keywords: "accent color theme highlight hex"
                        searchQuery: root.searchQuery
                        value: String(root.opt("accentColor", "#98c4ff"))
                        swatches: ["#98c4ff", "#00e5ff", "#ff4769", "#ff5ea8", "#b89bff", "#79e3c6", "#ffcf7d"]
                        uiScale: root.uiScale
                        onPicked: (c) => studio.setOpt("sddm", "accentColor", c)
                    }

                    ColorSwatchRow {
                        tabActive: root.tabOn("surface")
                        title: "Card surface tint"
                        keywords: "card tint background color"
                        searchQuery: root.searchQuery
                        value: String(root.opt("cardTint", "#141820"))
                        swatches: ["#141820", "#090d16", "#180b10", "#120c1a", "#f4f7fc", "#ffffff"]
                        uiScale: root.uiScale
                        onPicked: (c) => studio.setOpt("sddm", "cardTint", c)
                    }

                    ColorSwatchRow {
                        tabActive: root.tabOn("surface")
                        title: "Primary text ink color"
                        keywords: "text color font foreground"
                        searchQuery: root.searchQuery
                        value: String(root.opt("textColor", "#f4f7fc"))
                        swatches: ["#f4f7fc", "#eefaff", "#f7e8ff", "#161c26", "#222936", "#ffcf7d"]
                        uiScale: root.uiScale
                        onPicked: (c) => studio.setOpt("sddm", "textColor", c)
                    }

                    ColorSwatchRow {
                        tabActive: root.tabOn("surface")
                        title: "Card border color"
                        keywords: "border color glow line"
                        searchQuery: root.searchQuery
                        value: String(root.opt("borderColor", "#ffffff"))
                        swatches: ["#ffffff", "#00e5ff", "#ff4769", "#6cf2ff", "#98c4ff", "#121214"]
                        uiScale: root.uiScale
                        onPicked: (c) => studio.setOpt("sddm", "borderColor", c)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("surface")
                        title: "Show login card / sidebar backdrop"
                        description: "Disable for floating clock and inputs directly over your wallpaper"
                        keywords: "card frost box panel glass"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("showCard", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "showCard", v)
                    }

                    StepperRow {
                        tabActive: root.tabOn("surface")
                        title: "Card or split sidebar width"
                        keywords: "card width size"
                        searchQuery: root.searchQuery
                        value: Number(root.opt("cardWidth", 350))
                        from: 270; to: 500; stepSize: 10; suffix: "px"
                        uiScale: root.uiScale
                        onStepped: (v) => studio.setOpt("sddm", "cardWidth", v)
                    }

                    StepperRow {
                        tabActive: root.tabOn("surface")
                        title: "Card corner radius"
                        keywords: "radius corners rounded"
                        searchQuery: root.searchQuery
                        value: Number(root.opt("cardRadius", 28))
                        from: 0; to: 48; stepSize: 2; suffix: "px"
                        uiScale: root.uiScale
                        onStepped: (v) => studio.setOpt("sddm", "cardRadius", v)
                    }

                    SliderRow {
                        tabActive: root.tabOn("surface")
                        title: "Card frosted glass blur"
                        keywords: "card blur frost glass"
                        searchQuery: root.searchQuery
                        from: 0.0; to: 1.0; stepSize: 0.05; decimals: 2
                        value: Number(root.opt("cardBlur", 0.95))
                        uiScale: root.uiScale
                        onMoved: (v) => studio.setOpt("sddm", "cardBlur", v)
                    }

                    SliderRow {
                        tabActive: root.tabOn("surface")
                        title: "Card background opacity"
                        keywords: "opacity tint alpha"
                        searchQuery: root.searchQuery
                        from: 0.10; to: 0.95; stepSize: 0.02; decimals: 2
                        value: Number(root.opt("cardOpacity", 0.56))
                        uiScale: root.uiScale
                        onMoved: (v) => studio.setOpt("sddm", "cardOpacity", v)
                    }

                    SliderRow {
                        tabActive: root.tabOn("surface")
                        title: "Card border opacity"
                        keywords: "border opacity alpha frame"
                        searchQuery: root.searchQuery
                        from: 0.0; to: 1.0; stepSize: 0.05; decimals: 2
                        value: Number(root.opt("borderOpacity", 0.14))
                        uiScale: root.uiScale
                        onMoved: (v) => studio.setOpt("sddm", "borderOpacity", v)
                    }

                    StepperRow {
                        tabActive: root.tabOn("surface")
                        title: "Card border thickness"
                        keywords: "border width pixels"
                        searchQuery: root.searchQuery
                        value: Number(root.opt("borderWidth", 1))
                        from: 0; to: 4; stepSize: 1; suffix: "px"
                        uiScale: root.uiScale
                        onStepped: (v) => studio.setOpt("sddm", "borderWidth", v)
                    }
                }

                SettingCard {
                    id: cardMedia
                    title: "Wallpaper, Video & User Identity"
                    subtitle: "Configure static/MP4 wallpapers, dim contrast scrim, and user avatar portrait"
                    uiScale: root.uiScale
                    searchQuery: root.searchQuery

                    ActionRow {
                        iconName: "folder"
                        tabActive: root.tabOn("media")
                        title: "Wallpaper image or looping video (.mp4 / .gif)"
                        description: "Current: " + root.fileBasename(root.opt("wallpaperPath", ""))
                        keywords: "wallpaper background photo video mp4 gif"
                        searchQuery: root.searchQuery
                        buttonLabel: "Choose Media..."
                        buttonIcon: "folder"
                        secondaryLabel: root.opt("wallpaperPath", "") ? "Use Default" : ""
                        secondaryIcon: "reset"
                        uiScale: root.uiScale
                        onPrimaryClicked: {
                            const picked = studio.pickMediaFile("Choose SDDM Wallpaper or Video (.mp4)", "", true);
                            if (picked) studio.setOpt("sddm", "wallpaperPath", picked);
                        }
                        onSecondaryClicked: studio.setOpt("sddm", "wallpaperPath", "")
                    }

                    SliderRow {
                        tabActive: root.tabOn("media")
                        featureEnabled: root.isVideoWp
                        title: "Live video playback speed"
                        description: "Looping speed multiplier in the QtMultimedia player"
                        keywords: "video speed playback rate"
                        searchQuery: root.searchQuery
                        from: 0.25; to: 2.0; stepSize: 0.05; decimals: 2; suffix: "x"
                        value: Number(root.opt("videoSpeed", 1.0))
                        uiScale: root.uiScale
                        onMoved: (v) => studio.setOpt("sddm", "videoSpeed", v)
                    }

                    SliderRow {
                        tabActive: root.tabOn("media")
                        title: "Wallpaper blur strength"
                        description: "Ambient background soften behind clock and card"
                        keywords: "blur backdrop softness"
                        searchQuery: root.searchQuery
                        from: 0.0; to: 1.0; stepSize: 0.02; decimals: 2
                        value: Number(root.opt("backgroundBlur", 0.28))
                        uiScale: root.uiScale
                        onMoved: (v) => studio.setOpt("sddm", "backgroundBlur", v)
                    }

                    SliderRow {
                        tabActive: root.tabOn("media")
                        title: "Wallpaper dim scrim"
                        description: "Improves text contrast over detailed artwork"
                        keywords: "dim dark overlay contrast"
                        searchQuery: root.searchQuery
                        from: 0.0; to: 0.85; stepSize: 0.02; decimals: 2
                        value: Number(root.opt("backgroundDim", 0.35))
                        uiScale: root.uiScale
                        onMoved: (v) => studio.setOpt("sddm", "backgroundDim", v)
                    }

                    SwitchRow {
                        iconName: "login"
                        tabActive: root.tabOn("media")
                        title: "Show circular user avatar"
                        description: "Supports static PNG/JPG/WebP and animated GIF portraits"
                        keywords: "avatar photo picture gif profile"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("showAvatar", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "showAvatar", v)
                    }

                    ActionRow {
                        tabActive: root.tabOn("media")
                        title: "Custom avatar photo or GIF"
                        description: "Current: " + (root.opt("avatarPath", "") ? root.fileBasename(root.opt("avatarPath", "")) : "System AccountsService / Default")
                        keywords: "avatar photo gif pick browse"
                        searchQuery: root.searchQuery
                        buttonLabel: "Choose Avatar..."
                        buttonIcon: "folder"
                        secondaryLabel: root.opt("avatarPath", "") ? "Reset" : ""
                        secondaryIcon: "reset"
                        uiScale: root.uiScale
                        onPrimaryClicked: {
                            const picked = studio.pickMediaFile("Choose SDDM Avatar Photo or GIF", "", false);
                            if (picked) studio.setOpt("sddm", "avatarPath", picked);
                        }
                        onSecondaryClicked: studio.setOpt("sddm", "avatarPath", "")
                    }

                    SwitchRow {
                        tabActive: root.tabOn("media")
                        title: "Prefer custom avatar over AccountsService icon"
                        keywords: "avatar accountsservice custom"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("useCustomAvatar", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "useCustomAvatar", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("media")
                        title: "Show username label"
                        keywords: "username name label"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("showUserName", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "showUserName", v)
                    }

                    TextRow {
                        tabActive: root.tabOn("media")
                        title: "Custom greeting subtitle"
                        keywords: "greeting welcome text title"
                        searchQuery: root.searchQuery
                        value: String(root.opt("greetingText", ""))
                        placeholder: "e.g. Welcome back"
                        uiScale: root.uiScale
                        onEdited: (v) => studio.setOpt("sddm", "greetingText", v)
                    }
                }

                SettingCard {
                    id: cardClock
                    title: "Clock & Typography"
                    uiScale: root.uiScale
                    searchQuery: root.searchQuery

                    SwitchRow {
                        iconName: "clock"
                        tabActive: root.tabOn("clock")
                        title: "Show login clock"
                        keywords: "clock time header"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("showClock", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "showClock", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("clock")
                        title: "Show full date line"
                        keywords: "date day calendar"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("showDate", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "showDate", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("clock")
                        title: "Use 24-hour clock format"
                        keywords: "24h clock format time"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("clock24h", false))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "clock24h", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("clock")
                        title: "Show seconds on clock"
                        keywords: "seconds clock tick"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("showSeconds", false))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "showSeconds", v)
                    }

                    StepperRow {
                        tabActive: root.tabOn("clock")
                        title: "Clock font size"
                        keywords: "clock size pixels font"
                        searchQuery: root.searchQuery
                        value: Number(root.opt("clockSize", 84))
                        from: 42; to: 128; stepSize: 4; suffix: "px"
                        uiScale: root.uiScale
                        onStepped: (v) => studio.setOpt("sddm", "clockSize", v)
                    }

                    PickerRow {
                        iconName: "type"
                        tabActive: root.tabOn("clock")
                        title: "Clock display font"
                        keywords: "clock font typography"
                        searchQuery: root.searchQuery
                        choices: studio.fontChoices
                        currentValue: String(root.opt("clockFontFamily", "Space Grotesk"))
                        uiScale: root.uiScale
                        onPicked: (v) => studio.setOpt("sddm", "clockFontFamily", v)
                    }

                    PickerRow {
                        tabActive: root.tabOn("clock")
                        title: "UI body font"
                        keywords: "ui font family text"
                        searchQuery: root.searchQuery
                        choices: studio.fontChoices
                        currentValue: String(root.opt("fontFamily", "Readex Pro"))
                        uiScale: root.uiScale
                        onPicked: (v) => studio.setOpt("sddm", "fontFamily", v)
                    }
                }

                SettingCard {
                    id: cardWidgets
                    title: "Password Input & Greeter Widgets"
                    uiScale: root.uiScale
                    searchQuery: root.searchQuery

                    SwitchRow {
                        iconName: "shield"
                        tabActive: root.tabOn("clock")
                        title: "Material geometric password shapes"
                        description: "Replaces standard masking dots with cycling geometric vector glyphs"
                        keywords: "password dots material shapes security"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("useShapePasswordChars", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "useShapePasswordChars", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("clock")
                        title: "Show session / desktop switcher"
                        keywords: "session dock desktop switcher"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("showSessionSelector", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "showSessionSelector", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("clock")
                        title: "Show Sleep / Reboot / Shutdown actions"
                        keywords: "power shutdown reboot sleep dock"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("showPowerButtons", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "showPowerButtons", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("clock")
                        title: "Show keyboard layout badge"
                        keywords: "keyboard layout language"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("showKeyboardLayout", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "showKeyboardLayout", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("clock")
                        title: "Show Caps Lock indicator pill"
                        keywords: "capslock warning pill"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("showCapsLock", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "showCapsLock", v)
                    }
                }

                SettingCard {
                    id: cardSystem
                    title: "Display Server, Cursor & Input Behavior"
                    subtitle: "Written to SDDM system configuration when Apply SDDM runs"
                    uiScale: root.uiScale
                    searchQuery: root.searchQuery

                    PickerRow {
                        iconName: "monitor"
                        tabActive: root.tabOn("system")
                        title: "Greeter mouse cursor theme"
                        keywords: "cursor mouse theme bibata breeze"
                        searchQuery: root.searchQuery
                        choices: studio.cursorChoices
                        currentValue: String(root.opt("cursorTheme", "default"))
                        uiScale: root.uiScale
                        onPicked: (v) => studio.setOpt("sddm", "cursorTheme", v)
                    }

                    SwitchRow {
                        tabActive: root.tabOn("system")
                        title: "Enable HiDPI scaling on greeter"
                        keywords: "hidpi scale 2x retina"
                        searchQuery: root.searchQuery
                        checked: Boolean(root.opt("enableHiDPI", true))
                        uiScale: root.uiScale
                        onToggled: (v) => studio.setOpt("sddm", "enableHiDPI", v)
                    }

                    SegmentRow {
                        tabActive: root.tabOn("system")
                        title: "Initial NumLock state on boot"
                        keywords: "numlock pin keyboard"
                        searchQuery: root.searchQuery
                        options: [
                            { id: "on", label: "On" },
                            { id: "off", label: "Off" },
                            { id: "none", label: "Unchanged" }
                        ]
                        currentId: String(root.opt("numlock", "on"))
                        uiScale: root.uiScale
                        onSelected: (v) => studio.setOpt("sddm", "numlock", v)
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
