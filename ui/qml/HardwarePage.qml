import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    property string searchQuery: ""
    property real uiScale: StudioTheme.uiScale
    signal clearSearch()

    readonly property var hw: (studio.cfg && studio.cfg.hardware) ? studio.cfg.hardware : ({})
    readonly property var info: studio.hardwareInfo || ({})
    readonly property string daemonState: String(info.daemonState || "inactive")
    readonly property bool daemonRunning: daemonState === "active"
    readonly property string keybindSnippet: "bindel = , XF86MonBrightnessUp, exec, /usr/local/libexec/boot-studio-brightness-ctl step-up 5"

    readonly property int searchMatchCount: cardEnv.visibleRowCount + cardAuto.visibleRowCount + cardDiag.visibleRowCount

    function opt(key, fallbackVal) {
        const v = hw[key];
        return (v === undefined || v === null) ? fallbackVal : v;
    }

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
            // DETECTED ENVIRONMENT & HARDWARE SUMMARY GRID
            // =================================================================
            SettingCard {
                id: cardEnv
                title: "Detected System & Boot Environment"
                subtitle: "Live hardware inventory probed from SDDM, DRM backlight nodes, systemd, and GRUB"
                uiScale: root.uiScale
                searchQuery: root.searchQuery

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: envCol.implicitHeight + 18
                    radius: StudioTheme.radiusRow
                    color: StudioTheme.bgRowCard
                    border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
                    border.color: StudioTheme.borderSubtle
                    readonly property string hay: ("sddm backend compositor grub root panel resolution daemon brightness helper " + String(root.info.sddmBackend || "") + " " + String(root.info.grubDir || "")).toLowerCase()
                    readonly property bool matchesSearch: !root.searchQuery.trim() || hay.indexOf(root.searchQuery.trim().toLowerCase()) !== -1
                    readonly property bool isSettingRow: true
                    readonly property bool isMatch: matchesSearch
                    visible: isMatch

                    ColumnLayout {
                        id: envCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Text {
                                Layout.fillWidth: true
                                text: "System display, greeter & daemon status"
                                color: StudioTheme.textSecondary
                                font.pixelSize: Math.round(12 * root.uiScale)
                                font.weight: Font.Medium
                            }

                            PillButton {
                                label: "Refresh Probe"
                                iconName: "reset"
                                enabled: !studio.busy
                                uiScale: root.uiScale
                                onClicked: studio.refreshHardware()
                            }

                            PillButton {
                                label: studio.busy ? "Applying..." : "Apply Hardware Fixes"
                                iconName: "apply"
                                primary: true
                                enabled: !studio.busy
                                uiScale: root.uiScale
                                onClicked: studio.applyTarget("hardware")
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: flick.width > 720 ? 2 : 1
                            columnSpacing: 10
                            rowSpacing: 10

                            Repeater {
                                model: [
                                    { label: "Display & Panel", val: String(root.info.resolution || "1920x1080") + " · " + String(root.info.sddmBackend || "Detecting..."), sub: Boolean(root.info.hasBacklight) ? "Internal laptop backlight present" : "External / desktop monitor (no internal backlight)" },
                                    { label: "Login Manager", val: String(root.info.dmActive || "unknown").toUpperCase() + (Number(root.info.greeterQt || 0) === 6 ? " · SDDM Qt6 Ready" : (Number(root.info.greeterQt || 0) === 5 ? " · Qt5 SDDM Only" : "")), sub: String(root.info.dmUnit || "No active systemd display-manager link") },
                                    { label: "Bootloader", val: String(root.info.bootloaderType || "unknown").toUpperCase(), sub: Boolean(root.info.isGrub2) ? (String(root.info.grubCfgPath || "") + " · " + String(root.info.grubMkconfig || "grub2-mkconfig")) : String(root.info.bootloaderReason || "GRUB2 unavailable") },
                                    { label: "Brightness Daemon", val: Boolean(root.info.hasBacklight) ? (root.daemonRunning ? "Active (systemd running)" : ("Status: " + root.daemonState)) : "Skipped (Desktop Display)", sub: root.info.helperInstalled ? "Polkit helper installed (/usr/local/libexec)" : "Repo Local Mode (writes via Polkit pkexec)" }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: tileCol.implicitHeight + 18
                                    radius: StudioTheme.isCapsular ? 12 : StudioTheme.radiusControl
                                    color: StudioTheme.bgControl
                                    border.width: StudioTheme.isLight ? 1 : 0
                                    border.color: StudioTheme.borderSubtle

                                    ColumnLayout {
                                        id: tileCol
                                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                        anchors.margins: 10
                                        spacing: 3

                                        Text {
                                            text: modelData.label
                                            color: StudioTheme.textMuted
                                            font.pixelSize: Math.round(11 * root.uiScale)
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.val
                                            color: StudioTheme.textPrimary
                                            font.pixelSize: Math.round(13 * root.uiScale)
                                            font.weight: Font.DemiBold
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.sub
                                            color: StudioTheme.textSecondary
                                            font.pixelSize: Math.round(11 * root.uiScale)
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // SYSTEM CONFIGURATION ACTIONS (REQUIRES ELEVATED APPLY)
            // =================================================================
            SettingCard {
                id: cardAuto
                title: "Greeter & Input System Fixes"
                subtitle: "Changes modify systemd services or /etc/sddm.conf.d only after clicking 'Apply Hardware Fixes'"
                uiScale: root.uiScale
                searchQuery: root.searchQuery

                SwitchRow {
                    iconName: "hardware"
                    title: "Enable SDDM greeter brightness keys daemon (boot-studio-brightness.service)"
                    description: Boolean(root.info.hasBacklight)
                                 ? "Listens for XF86MonBrightnessUp/Down evdev events while SDDM is displayed and routes them to the active backlight node"
                                 : "No internal /sys/class/backlight device detected (automatically skipped on desktop systems)"
                    keywords: "brightness keys daemon systemd sddm backlight"
                    searchQuery: root.searchQuery
                    checked: Boolean(root.info.hasBacklight) && Boolean(root.opt("installBrightnessDaemon", true))
                    enabled: Boolean(root.info.hasBacklight)
                    uiScale: root.uiScale
                    onToggled: (v) => studio.setOpt("hardware", "installBrightnessDaemon", v)
                }

                ActionRow {
                    featureEnabled: String(root.info.previousDm || "").length > 0
                    iconName: "login"
                    title: "Restore previous login manager (" + String(root.info.previousDm || "") + ")"
                    description: "Revert display-manager.service back to your original login screen on the next reboot"
                    keywords: "gdm lightdm restore login display manager"
                    searchQuery: root.searchQuery
                    buttonLabel: "Restore DM"
                    buttonIcon: "reset"
                    uiScale: root.uiScale
                    onPrimaryClicked: studio.switchDisplayManager("restore")
                }

                SwitchRow {
                    iconName: "shield"
                    title: "Force Wayland NumLock via SDDM kcminputrc"
                    description: "Writes [Keyboard] NumLock=0 for sddm's kwin_wayland session so numeric PINs type immediately at login"
                    keywords: "numlock wayland kwin kcminputrc pin"
                    searchQuery: root.searchQuery
                    checked: Boolean(root.opt("enforceWaylandNumLock", true))
                    uiScale: root.uiScale
                    onToggled: (v) => studio.setOpt("hardware", "enforceWaylandNumLock", v)
                }
            }

            // =================================================================
            // DIAGNOSTIC CONSOLE & COMPOSITOR KEYBIND SNIPPET
            // =================================================================
            SettingCard {
                id: cardDiag
                title: "Live DRM Connector & Backlight Scoring (Diagnostics)"
                subtitle: "Mode-agnostic controller ranking across Hybrid, iGPU, and discrete NVIDIA MUX sessions"
                uiScale: root.uiScale
                searchQuery: root.searchQuery

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: diagCol.implicitHeight + 20
                    radius: StudioTheme.radiusRow
                    color: StudioTheme.bgRowCard
                    border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
                    border.color: StudioTheme.borderSubtle
                    readonly property string hay: ("drm connector backlight scoring nvidia intel amdgpu diagnostic hyprland keybind " + String(root.info.backlightDiag || "")).toLowerCase()
                    readonly property bool matchesSearch: !root.searchQuery.trim() || hay.indexOf(root.searchQuery.trim().toLowerCase()) !== -1
                    readonly property bool isSettingRow: true
                    readonly property bool isMatch: matchesSearch
                    visible: isMatch

                    ColumnLayout {
                        id: diagCol
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Text {
                                Layout.fillWidth: true
                                text: "Hybrid Optimus laptops often expose stale backlight interfaces (such as nvidia_0) alongside the live internal display controller (intel_backlight or amdgpu_bl1). boot-studio-brightness-ctl inspects /sys/class/drm internal connectors dynamically."
                                color: StudioTheme.textSecondary
                                font.pixelSize: Math.round(11.5 * root.uiScale)
                                wrapMode: Text.WordWrap
                            }

                            PillButton {
                                label: "Copy Output"
                                iconName: "copy"
                                uiScale: root.uiScale
                                onClicked: studio.copyText(String(root.info.backlightDiag || ""))
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: diagText.implicitHeight + 22
                            radius: StudioTheme.isCapsular ? 12 : StudioTheme.radiusControl
                            color: StudioTheme.bgCode
                            border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
                            border.color: StudioTheme.borderSubtle

                            TextEdit {
                                id: diagText
                                anchors.fill: parent
                                anchors.margins: 11
                                readOnly: true
                                selectByMouse: true
                                text: String(root.info.backlightDiag || "Click 'Refresh Probe' to inspect active DRM backlight devices...")
                                color: StudioTheme.codeText
                                font.family: StudioTheme.monoFont
                                font.pixelSize: Math.round(11.5 * root.uiScale)
                                wrapMode: TextEdit.Wrap
                            }
                        }

                        // Copyable Compositor Keybind Row
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: kbRow.implicitHeight + 14
                            radius: StudioTheme.isCapsular ? 12 : StudioTheme.radiusControl
                            color: StudioTheme.bgControl
                            border.width: (StudioTheme.isLight || StudioTheme.isEditorial || StudioTheme.isTerminal) ? 1 : 0
                            border.color: StudioTheme.borderSubtle

                            RowLayout {
                                id: kbRow
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 8
                                spacing: 10

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: "Compositor Keybind Example (Hyprland / Sway / Niri)"
                                        color: StudioTheme.textMuted
                                        font.pixelSize: Math.round(10.5 * root.uiScale)
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: root.keybindSnippet
                                        color: StudioTheme.textPrimary
                                        font.family: StudioTheme.monoFont
                                        font.pixelSize: Math.round(11 * root.uiScale)
                                        elide: Text.ElideMiddle
                                    }
                                }

                                PillButton {
                                    label: "Copy Bind"
                                    iconName: "copy"
                                    subtle: true
                                    uiScale: root.uiScale
                                    onClicked: studio.copyText(root.keybindSnippet)
                                }
                            }
                        }
                    }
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
