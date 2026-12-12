import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    property string searchQuery: ""
    property real uiScale: StudioTheme.uiScale

    signal askConfirm(string title, string message, string confirmLabel, var callback)
    signal clearSearch()

    readonly property var st: (studio.cfg && studio.cfg.studio) ? studio.cfg.studio : ({})
    readonly property int searchMatchCount: cardAppUi.visibleRowCount + cardStorage.visibleRowCount + cardCli.visibleRowCount + cardInfo.visibleRowCount

    readonly property bool pageActive: StackLayout.isCurrentItem

    Flickable {
        id: flick
        visible: root.pageActive
        anchors.fill: parent
        anchors.margins: 20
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

            // =================================================================
            // 1. STUDIO APPLICATION APPEARANCE (Decoupled from SDDM & GRUB!)
            // =================================================================
            SettingCard {
                id: cardAppUi
                title: "Window Appearance"
                subtitle: "Theme palette and font scale for this settings window"
                uiScale: root.uiScale
                searchQuery: root.searchQuery

                PickerRow {
                    iconName: "palette"
                    title: "Interface surface"
                    description: "Choose between OLED dark, slate, daylight, sharp editorial, or terminal carbon"
                    keywords: "studio theme dark light daylight material editorial terminal appearance"
                    searchQuery: root.searchQuery
                    choices: [
                        { id: "oled", label: "OLED Charcoal (Zero-Frost)" },
                        { id: "slate", label: "Slate Graphite" },
                        { id: "daylight", label: "Daylight Paper (Light Mode)" },
                        { id: "editorial", label: "Editorial Sharp Ink" },
                        { id: "terminal", label: "Terminal Carbon" }
                    ]
                    currentValue: String(root.st.appearance || "oled")
                    uiScale: root.uiScale
                    onPicked: (v) => studio.setOpt("studio", "appearance", v)
                }

                ColorSwatchRow {
                    title: "Application UI accent color"
                    description: "Highlights navigation, active tabs, switches, and primary controls inside Studio"
                    keywords: "studio accent color highlight"
                    searchQuery: root.searchQuery
                    value: String(root.st.accent || "#cfd6e3")
                    swatches: ["#cfd6e3", "#5b8def", "#3ec98c", "#eb6a8b", "#e8a248", "#a48bf5"]
                    uiScale: root.uiScale
                    onPicked: (c) => studio.setOpt("studio", "accent", c)
                }

                StepperRow {
                    iconName: "monitor"
                    title: "Application interface scale"
                    description: "Adjusts font sizing and control spacing across all Studio pages"
                    keywords: "scale zoom dpi size font"
                    searchQuery: root.searchQuery
                    value: Math.round((Number(root.st.uiScale || 1.0)) * 100)
                    from: 85; to: 130; stepSize: 5; suffix: "%"
                    uiScale: root.uiScale
                    onStepped: (pct) => studio.setOpt("studio", "uiScale", Number((pct / 100.0).toFixed(2)))
                }
            }

            // =================================================================
            // 2. CONFIGURATION MANAGEMENT, PATHS & RESET SAFETY
            // =================================================================
            SettingCard {
                id: cardStorage
                title: "Backup & Reset"
                subtitle: "Configuration file location, import/export, and factory reset"
                uiScale: root.uiScale
                searchQuery: root.searchQuery

                ActionRow {
                    iconName: "folder"
                    title: "Active configuration file (settings.json)"
                    description: studio.configPath
                    keywords: "config path xdg json file location"
                    searchQuery: root.searchQuery
                    buttonLabel: "Copy Path"
                    buttonIcon: "copy"
                    uiScale: root.uiScale
                    onPrimaryClicked: studio.copyText(studio.configPath)
                }

                ActionRow {
                    iconName: "upload"
                    title: "Import or Export configuration snapshot"
                    description: "Share SDDM, GRUB2, and hardware settings cleanly across Linux setups"
                    keywords: "import export backup json share"
                    searchQuery: root.searchQuery
                    buttonLabel: "Import JSON"
                    buttonIcon: "upload"
                    secondaryLabel: "Export JSON"
                    secondaryIcon: "download"
                    uiScale: root.uiScale
                    onPrimaryClicked: studio.importConfig()
                    onSecondaryClicked: studio.exportConfig()
                }

                ActionRow {
                    iconName: "warning"
                    title: "Factory reset SDDM, GRUB2 & hardware options"
                    description: "Restores all boot-chain options to defaults (keeps Studio UI preferences intact)"
                    keywords: "factory reset defaults wipe"
                    searchQuery: root.searchQuery
                    buttonLabel: "Reset All..."
                    buttonIcon: "reset"
                    uiScale: root.uiScale
                    onPrimaryClicked: root.askConfirm(
                        "Factory Reset Boot & Greeter Settings?",
                        "This restores every SDDM, GRUB2, and Hardware option to factory defaults. Saved custom presets are not deleted.",
                        "Reset Everything",
                        function() { studio.resetSection("all"); }
                    )
                }
            }

            // =================================================================
            // 3. CLI COMMANDS QUICK REFERENCE
            // =================================================================
            SettingCard {
                id: cardCli
                title: "Command-Line Interface Reference"
                subtitle: "Automation-friendly commands for scripts, keybinds, and headless system apply"
                uiScale: root.uiScale
                searchQuery: root.searchQuery

                Repeater {
                    model: [
                        { cmd: "boot-studio", desc: "Launch the graphical Boot Studio window" },
                        { cmd: "boot-studio --preview-sddm", desc: "Launch live sddm-greeter-qt6 --test-mode preview" },
                        { cmd: "boot-studio --preview-grub --open", desc: "Render and open native-resolution GRUB2 composite image" },
                        { cmd: "boot-studio --apply all", desc: "Stage assets and apply SDDM + GRUB2 + Hardware fixes via pkexec" },
                        { cmd: "boot-studio --diagnose", desc: "Print active DRM connector scoring, DM status, GRUB bootloader, and panel info" }
                    ]
                    delegate: ActionRow {
                        required property var modelData
                        iconName: "terminal"
                        title: modelData.cmd
                        description: modelData.desc
                        keywords: "cli command terminal " + modelData.cmd + " " + modelData.desc
                        searchQuery: root.searchQuery
                        buttonLabel: "Copy"
                        buttonIcon: "copy"
                        uiScale: root.uiScale
                        onPrimaryClicked: studio.copyText(modelData.cmd)
                    }
                }
            }

            // =================================================================
            // 4. PROJECT METADATA & OPEN SOURCE LICENSING
            // =================================================================
            SettingCard {
                id: cardInfo
                title: "About Boot Studio"
                uiScale: root.uiScale
                searchQuery: root.searchQuery

                ActionRow {
                    iconName: "info"
                    title: "Bootloader & Login Screen Customizer for Linux"
                    description: "Built with PySide6 + QtQuick for Wayland & X11 desktops, SDDM (Qt6), and GRUB2."
                    keywords: "about license hyprland fedora arch qt6 wayland x11"
                    searchQuery: root.searchQuery
                    buttonLabel: "Copy Repo URL"
                    buttonIcon: "copy"
                    uiScale: root.uiScale
                    onPrimaryClicked: studio.copyText("https://github.com/tanishfr/boot-studio")
                }

                SettingRowFrame {
                    title: "Open Source Licenses"
                    description: "GPL-3.0-or-later for application code and bundled GRUB OS icons; Apache-2.0 for bundled geometric password glyphs."
                    keywords: "license gpl apache"
                    searchQuery: root.searchQuery
                    uiScale: root.uiScale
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
