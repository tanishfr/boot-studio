import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: root.isLight ? "#eef2f8" : "#090b0f"

    TextConstants { id: textConstants }

    function cfgBool(val, defVal) {
        if (val === undefined || val === null || val === "") return defVal;
        return String(val).toLowerCase() === "true";
    }
    function cfgNum(val, defVal, minVal, maxVal) {
        const n = Number(val);
        if (isNaN(n)) return defVal;
        return Math.max(minVal, Math.min(maxVal, n));
    }

    readonly property string layoutMode: config.LayoutMode || "macos_center"
    readonly property string clockStyle: config.ClockStyle || "stacked_sans"
    readonly property string inputStyle: config.InputStyle || "capsule"
    readonly property string avatarStyle: config.AvatarStyle || "circle"
    readonly property string powerStyle: config.PowerStyle || "macos_pills"

    readonly property bool isSplitLeft: layoutMode === "split_left"
    readonly property bool isSplitRight: layoutMode === "split_right"
    readonly property bool isTerminal: layoutMode === "terminal_osc"
    readonly property bool isManga: layoutMode === "manga_editorial"
    readonly property bool isSplit: isSplitLeft || isSplitRight
    readonly property bool isFullSplit: isSplit || isTerminal
    readonly property bool isCorner: layoutMode === "qylock_corner"
    readonly property bool isQuad: layoutMode === "corners_quad"
    readonly property bool isMinimal: layoutMode === "minimal_zen"
    readonly property bool isCyber: layoutMode === "cyber_hud"
    readonly property bool isPixel: layoutMode === "pixel_retro"
    readonly property bool isBrutalist: layoutMode === "brutalist_card"
    readonly property bool isBento: layoutMode === "material_bento"
    readonly property bool isEphemeris: layoutMode === "ephemeris_band"
    readonly property bool isPortrait: root.height > root.width
    readonly property bool isNarrow: root.width < 900 || isPortrait
    readonly property bool isBentoSplit: isBento && !isNarrow
    readonly property bool isMinimalBar: inputStyle === "minimal_bar"
    readonly property bool isLight: String(config.GlassMode || "dark").toLowerCase() === "light"

    readonly property string fontMain: config.FontFamily || "Readex Pro"
    readonly property string fontClock: config.ClockFontFamily || "Space Grotesk"

    readonly property color accentColor: config.AccentColor || "#98c4ff"
    readonly property color cardTintColor: config.CardTint || (isLight ? "#f4f7fc" : "#141820")
    readonly property color fgColor: config.TextColor || (isLight ? "#161c26" : "#f4f7fc")
    readonly property color borderTintColor: config.BorderColor || "#ffffff"
    readonly property real borderOpacity: cfgNum(config.BorderOpacity, 0.14, 0.0, 1.0)
    readonly property int borderWidth: Math.round(cfgNum(config.BorderWidth, 1, 0, 4))

    readonly property string bgSource: config.Background ? String(config.Background) : "background.jpg"
    readonly property string bgPoster: config.BackgroundPlaceholder ? String(config.BackgroundPlaceholder) : ""
    readonly property bool isVideoBg: /\.(mp4|webm|mov|mkv|m4v)$/i.test(bgSource)
    readonly property bool isGifBg: /\.gif$/i.test(bgSource)
    readonly property real videoSpeed: cfgNum(config.VideoSpeed, 1.0, 0.25, 2.5)
    readonly property real bgBlur: cfgNum(config.BackgroundBlur, 0.28, 0.0, 1.0)
    readonly property real bgDim: cfgNum(config.BackgroundDim, 0.35, 0.0, 0.85)

    readonly property bool preferCustomAvatar: cfgBool(config.PreferCustomAvatar, true)
    readonly property bool showAvatar: cfgBool(config.ShowAvatar, true) && avatarStyle !== "hidden"
    readonly property bool showUserName: cfgBool(config.ShowUserName, true)
    readonly property string greetingText: config.GreetingText ? String(config.GreetingText).trim() : ""
    readonly property string headerTagText: config.HeaderTagText ? String(config.HeaderTagText).trim() : ""

    readonly property bool showClock: cfgBool(config.ShowClock, true)
    readonly property bool showDate: cfgBool(config.ShowDate, true)
    readonly property bool showSeconds: cfgBool(config.ShowSeconds, false)
    readonly property bool use24h: cfgBool(config.Clock24h, false)
    readonly property real baseClockSize: cfgNum(config.ClockSize, 84, 42, 128)
    readonly property real responsiveClockSize: Math.round(baseClockSize * Math.min(1.0, Math.max(0.50, Math.min(root.height / 860, root.width / 1280))))

    readonly property real cardWidth: cfgNum(config.CardWidth, 350, 270, 520)
    readonly property real cardRadius: (isPixel || isTerminal) ? 0 : ((isCyber || isManga || isEphemeris) ? Math.min(6, cfgNum(config.CardRadius, 28, 0, 48)) : (isBrutalist ? Math.min(14, cfgNum(config.CardRadius, 28, 0, 48)) : cfgNum(config.CardRadius, 28, 0, 48)))
    readonly property real cardBlur: cfgNum(config.CardBlur, 0.95, 0.0, 1.0)
    readonly property real cardOpacity: cfgNum(config.CardOpacity, 0.56, 0.10, 0.95)
    readonly property bool showCard: cfgBool(config.ShowCard, true)
    readonly property bool hudBrackets: cfgBool(config.HudBrackets, false)
    readonly property bool scanlines: cfgBool(config.Scanlines, false)
    readonly property bool matrixRain: cfgBool(config.MatrixRain, false)
    readonly property bool oscilloscope: cfgBool(config.Oscilloscope, false)
    readonly property bool hardShadow: cfgBool(config.HardShadow, false)
    readonly property bool useShapePasswordChars: cfgBool(config.UseShapePasswordChars, true)
    readonly property bool isPreviewMode: cfgBool(config.TestMode, false)

    readonly property bool showSessionSelector: cfgBool(config.ShowSessionSelector, true)
    readonly property bool showPowerButtons: cfgBool(config.ShowPowerButtons, true)
    readonly property bool showKeyboardLayout: cfgBool(config.ShowKeyboardLayout, true)
    readonly property bool showCapsLock: cfgBool(config.ShowCapsLock, true)

    property int userIndex: (userModel && userModel.lastIndex >= 0 && userModel.lastIndex < userModel.count) ? userModel.lastIndex : 0
    property int sessionIndex: findInitialSessionIndex()
    property string errorMessage: ""
    property bool loggingIn: false
    property bool showPassword: false
    property bool sessionMenuOpen: false
    property real shakeOffset: 0

    readonly property bool multiUser: Boolean(userModel && userModel.count > 1)
    readonly property string displayName: userHelper.currentRealName || "User"
    readonly property string avatarInitial: displayName.charAt(0).toUpperCase()
    readonly property string avatarSource: resolvedAvatarSource()
    readonly property bool useMonoInputFont: inputStyle === "retro_bevel" || inputStyle === "cyber_bracket" || inputStyle === "terminal_line"
    readonly property color darkInkFallback: isLight ? Qt.darker(accentColor, 1.3) : fgColor

    function cycleUser(delta) {
        if (!userModel || userModel.count <= 0) return;
        root.userIndex = (root.userIndex + delta + userModel.count) % userModel.count;
        passwordField.forceActiveFocus();
    }

    function findInitialSessionIndex() {
        if (!sessionModel || sessionModel.count <= 0) return 0;
        if (sessionModel.lastIndex >= 0 && sessionModel.lastIndex < sessionModel.count)
            return sessionModel.lastIndex;
        for (let i = 0; i < sessionModel.count; ++i) {
            const idx = sessionModel.index(i, 0);
            const name = String(sessionModel.data(idx, Qt.UserRole + 4) || "");
            if (name.toLowerCase().indexOf("hyprland") !== -1)
                return i;
        }
        return 0;
    }

    function resolvedAvatarSource() {
        const customAv = config.FallbackAvatar || "avatar.png";
        if (root.preferCustomAvatar && root.userIndex === 0) {
            return customAv;
        }
        if (userHelper.currentIcon && userHelper.currentIcon.length > 0) {
            return userHelper.currentIcon.startsWith("/") ? ("file://" + userHelper.currentIcon) : userHelper.currentIcon;
        }
        return customAv;
    }

    function submitLogin() {
        if (loggingIn) return;
        const uname = userHelper.currentName;
        if (!uname) {
            errorMessage = textConstants.promptUser;
            return;
        }
        if (passwordField.text.length === 0) {
            errorMessage = textConstants.emptyPassword;
            shakeAnim.restart();
            return;
        }
        loggingIn = true;
        errorMessage = "";
        sddm.login(uname, passwordField.text, root.sessionIndex);
    }

    Connections {
        target: sddm
        function onLoginSucceeded() {
            root.loggingIn = false;
            root.errorMessage = "";
        }
        function onLoginFailed() {
            root.loggingIn = false;
            root.errorMessage = textConstants.loginFailed;
            passwordField.text = "";
            passwordField.forceActiveFocus();
            shakeAnim.restart();
        }
    }

    Item {
        id: userHelper
        visible: false
        property string currentName: ""
        property string currentRealName: ""
        property string currentIcon: ""

        Repeater {
            model: userModel
            delegate: Item {
                id: uItem
                required property int index
                required property string name
                required property string realName
                required property string icon
                readonly property bool isSelected: index === root.userIndex
                onIsSelectedChanged: if (isSelected) sync()
                Component.onCompleted: if (isSelected) sync()
                function sync() {
                    userHelper.currentName = uItem.name;
                    userHelper.currentRealName = uItem.realName || uItem.name;
                    userHelper.currentIcon = uItem.icon || "";
                }
            }
        }
    }

    Item {
        id: sessionHelper
        visible: false
        property string currentName: "Desktop Session"

        Repeater {
            model: sessionModel
            delegate: Item {
                id: sItem
                required property int index
                required property string name
                readonly property bool isSelected: index === root.sessionIndex
                onIsSelectedChanged: if (isSelected) sessionHelper.currentName = sItem.name
                Component.onCompleted: if (isSelected) sessionHelper.currentName = sItem.name
            }
        }
    }

    BackgroundLayer {
        id: bgLayer
        anchors.fill: parent
        bgSource: root.bgSource
        bgPoster: root.bgPoster
        isVideoBg: root.isVideoBg
        isGifBg: root.isGifBg
        videoSpeed: root.videoSpeed
        bgBlur: root.bgBlur
        bgDim: root.bgDim
        isLight: root.isLight
        isManga: root.isManga
        isFullSplit: root.isFullSplit
        isSplitRight: root.isSplitRight
        scanlines: root.scanlines
        matrixRain: root.matrixRain
        oscilloscope: root.oscilloscope
        hudBrackets: root.hudBrackets
        accentColor: root.accentColor
        cardTintColor: root.cardTintColor
        cardWidth: root.cardWidth
        cardX: cardContainer.x
        cardW: cardContainer.width
    }

    // Ephemeris Observatory Horizon Rails
    Item {
        id: ephemerisHorizonLayer
        visible: root.isEphemeris
        anchors.fill: parent
        z: 2
        readonly property int marginX: Math.max(24, Math.round(root.width * 0.032))
        readonly property int topRuleY: Math.max(18, Math.round(root.height * 0.026))
        readonly property int lowRuleY: Math.round(root.height * 0.742)
        readonly property int railW: Math.max(120, root.width - marginX * 2)

        Rectangle {
            x: ephemerisHorizonLayer.marginX
            y: ephemerisHorizonLayer.topRuleY
            width: ephemerisHorizonLayer.railW
            height: 1
            color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.34)
        }

        Rectangle {
            x: ephemerisHorizonLayer.marginX
            y: ephemerisHorizonLayer.lowRuleY
            width: ephemerisHorizonLayer.railW
            height: 1
            color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.34)
        }

        Repeater {
            model: 25
            Item {
                id: horizonTick
                required property int index
                readonly property int tx: ephemerisHorizonLayer.marginX + Math.round(index * (ephemerisHorizonLayer.railW - 1) / 24)
                readonly property int th: (index % 4 === 0) ? 9 : 4

                Rectangle {
                    x: horizonTick.tx
                    y: ephemerisHorizonLayer.topRuleY
                    width: 1
                    height: horizonTick.th
                    color: Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.28)
                }

                Rectangle {
                    x: horizonTick.tx
                    y: ephemerisHorizonLayer.lowRuleY - horizonTick.th
                    width: 1
                    height: horizonTick.th
                    color: Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.28)
                }
            }
        }
    }

    // Top Status Badges
    RowLayout {
        x: root.isSplitRight ? 34 : (root.width - width - 34)
        y: root.isEphemeris ? (ephemerisHorizonLayer.topRuleY + 12) : 26
        spacing: 10
        z: 6

        Rectangle {
            visible: root.showCapsLock && keyboard && keyboard.capsLock
            implicitHeight: 30
            implicitWidth: capsRow.implicitWidth + 20
            radius: root.isPixel || root.isCyber ? 3 : 15
            color: Qt.rgba(0.95, 0.65, 0.25, 0.24)
            border.width: 1
            border.color: Qt.rgba(0.98, 0.76, 0.38, 0.55)

            RowLayout {
                id: capsRow
                anchors.centerIn: parent
                spacing: 6
                VectorIcon {
                    Layout.alignment: Qt.AlignVCenter
                    size: 15
                    color: root.isLight ? "#8f4f00" : "#ffd08a"
                    name: "keyboard_capslock"
                }
                Text {
                    font.family: root.fontMain
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: root.isLight ? "#6e3b00" : "#ffe3b8"
                    text: "Caps Lock"
                }
            }
        }

        Rectangle {
            visible: root.showKeyboardLayout && keyboard && keyboard.layouts && (keyboard.layouts.length > 1 || root.isPreviewMode)
            implicitHeight: 30
            implicitWidth: layoutPillRow.implicitWidth + 20
            radius: root.isPixel || root.isCyber ? 3 : 15
            color: root.isLight
                ? (layoutMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.88) : Qt.rgba(1, 1, 1, 0.70))
                : (layoutMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0.08, 0.10, 0.14, 0.54))
            border.width: 1
            border.color: root.isLight ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.16)

            RowLayout {
                id: layoutPillRow
                anchors.centerIn: parent
                spacing: 6
                VectorIcon { Layout.alignment: Qt.AlignVCenter; size: 15; color: root.fgColor; name: "language" }
                Text {
                    font.family: root.fontMain
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: root.fgColor
                    text: (keyboard && keyboard.layouts && keyboard.currentLayout >= 0 && keyboard.currentLayout < keyboard.layouts.length)
                        ? keyboard.layouts[keyboard.currentLayout].shortName.toUpperCase()
                        : "US"
                }
            }

            MouseArea {
                id: layoutMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (keyboard && keyboard.layouts && keyboard.layouts.length > 0) {
                        keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length;
                    }
                }
            }
        }
    }

    ClockBlock {
        id: clockBlock
        z: 5
        clockStyle: root.clockStyle
        showClock: root.showClock
        showDate: root.showDate
        showSeconds: root.showSeconds
        use24h: root.use24h
        responsiveClockSize: root.responsiveClockSize
        fontMain: root.fontMain
        fontClock: root.fontClock
        fgColor: root.fgColor
        accentColor: root.accentColor
        cardTintColor: root.cardTintColor
        borderTintColor: root.borderTintColor
        isLight: root.isLight
        isCorner: root.isCorner
        isQuad: root.isQuad
        isManga: root.isManga
        isBentoSplit: root.isBentoSplit
        isSplit: root.isSplit
        hostName: (sddm && sddm.hostName) ? sddm.hostName : "LOCALHOST"

        x: {
            if (root.isCorner || root.isQuad) return Math.min(Math.max(20, root.width - width - 20), Math.round(Math.min(54, root.width * 0.04)));
            if (root.isManga) return Math.min(Math.max(20, root.width - width - 20), Math.round(Math.min(64, root.width * 0.05)));
            if (root.isBentoSplit) return Math.max(36, Math.round(root.width * 0.5 - width - 48));
            if (root.isFullSplit) return Math.round(cardContainer.x + (cardContainer.width - width) / 2);
            return Math.max(16, Math.round((root.width - width) / 2));
        }
        y: {
            if (root.isQuad) return Math.min(44, Math.round(root.height * 0.04));
            if (root.isCorner) return Math.max(84, root.height - height - Math.min(52, Math.round(root.height * 0.05)));
            if (root.isBentoSplit) return Math.round((root.height - height) / 2);
            if (root.isFullSplit) return Math.max(24, Math.round(root.height * 0.07));
            if (root.isEphemeris) return Math.max(28, Math.round(root.height * 0.052));
            if (root.isManga || root.isMinimal) return Math.max(36, Math.round(root.height * 0.12));
            return Math.max(18, Math.min(72, Math.round(root.height * 0.06)));
        }
    }

    Item {
        id: cardContainer
        z: 4
        readonly property int maxCardW: Math.max(260, root.width - 40)
        readonly property int dockReserve: (root.showPowerButtons || root.showSessionSelector) && !root.isCorner
            ? (root.isEphemeris
                ? (bottomDock.height + Math.round(root.height * 0.122) + 12)
                : (bottomDock.height + Math.max(18, Math.min(34, Math.round(root.height * 0.032))) + 14))
            : (root.isEphemeris ? Math.round(root.height * 0.12) : 20)
        readonly property real effectiveRadius: root.isFullSplit ? 0 : (root.isEphemeris ? root.cardRadius : (root.isMinimalBar ? 20 : root.cardRadius))

        width: root.isFullSplit
            ? Math.min(Math.round(root.width * (root.width < 960 ? 0.54 : 0.44)), Math.max(Math.min(360, maxCardW), Math.min(maxCardW, root.cardWidth)))
            : (root.isMinimalBar ? Math.min(maxCardW, Math.max(320, Math.min(560, root.cardWidth + 110))) : Math.min(maxCardW, root.cardWidth))
        height: root.isFullSplit
            ? root.height
            : (cardMainBody.implicitHeight + (root.isMinimalBar ? 20 : (root.isPixel ? 58 : 48)))
        x: {
            if (root.isSplitLeft || root.isTerminal) return 0;
            if (root.isSplitRight) return root.width - width;
            if (root.isCorner) return Math.max(20, root.width - width - Math.min(48, Math.round(root.width * 0.04)));
            if (root.isQuad) return Math.min(Math.max(20, root.width - width - 20), Math.min(54, Math.round(root.width * 0.04)));
            if (root.isManga) return Math.min(Math.max(20, root.width - width - 20), Math.min(64, Math.round(root.width * 0.05)));
            if (root.isBentoSplit) return Math.min(root.width - width - 36, Math.round(root.width * 0.5 + 24));
            return Math.max(20, Math.round((root.width - width) / 2));
        }
        y: {
            if (root.isFullSplit) return 0;
            const maxSafeY = Math.max(16, root.height - height - dockReserve);
            if (root.isCorner || root.isQuad) return Math.max(16, root.height - height - Math.min(48, Math.round(root.height * 0.05)));
            if (root.isManga) return Math.min(maxSafeY, (root.showClock || root.showDate) ? Math.round(clockBlock.y + clockBlock.height + 22) : Math.round((root.height - height) / 2));
            if (root.isBentoSplit) return Math.min(maxSafeY, Math.round((root.height - height) / 2));
            if (root.isBento) return Math.min(maxSafeY, (root.showClock || root.showDate) ? Math.round(clockBlock.y + clockBlock.height + 24) : Math.round((root.height - height) / 2));
            if (root.isEphemeris) {
                var ephMinY = (root.showClock || root.showDate) ? Math.round(clockBlock.y + clockBlock.height + 18) : 32;
                return Math.max(ephMinY, Math.min(maxSafeY, Math.round(root.height * 0.762)));
            }
            if (root.isMinimal) return Math.min(maxSafeY, Math.max(Math.round((root.height - height) / 2 + 48), (root.showClock || root.showDate) ? Math.round(clockBlock.y + clockBlock.height + 24) : 0));
            const offset = (root.showClock || root.showDate) ? Math.min(54, Math.round(root.height * 0.055)) : 0;
            const naturalY = Math.round((root.height - height) / 2 + offset);
            const targetY = (root.showClock || root.showDate) ? Math.max(naturalY, Math.round(clockBlock.y + clockBlock.height + 18)) : naturalY;
            return Math.min(maxSafeY, targetY);
        }

        Rectangle {
            visible: (root.isPixel || root.isBrutalist || root.hardShadow) && root.showCard && !root.isFullSplit
            x: 8; y: 8; width: parent.width; height: parent.height
            radius: cardContainer.effectiveRadius
            color: Qt.rgba(0, 0, 0, 0.88)
        }

        ShaderEffectSource {
            id: cardBackdropSrc
            anchors.fill: parent
            sourceItem: bgLayer.blurSourceItem
            sourceRect: Qt.rect(cardContainer.x, cardContainer.y, cardContainer.width, cardContainer.height)
            live: root.showCard && root.cardBlur > 0.01
            visible: false
        }

        Item {
            id: cardBackdropMask
            width: cardContainer.width
            height: cardContainer.height
            visible: false
            layer.enabled: true
            layer.smooth: true
            Rectangle {
                anchors.fill: parent
                radius: cardContainer.effectiveRadius
                color: "#ffffff"
            }
        }

        MultiEffect {
            id: cardBackdropBlur
            anchors.fill: parent
            visible: root.showCard && root.cardBlur > 0.01
            source: cardBackdropSrc
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 64
            blur: root.cardBlur
            saturation: root.isLight ? 0.06 : 0.08
            brightness: root.isLight ? 0.05 : -0.14
            maskEnabled: true
            maskSource: cardBackdropMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Rectangle {
            id: cardBgRect
            anchors.fill: parent
            visible: root.showCard
            radius: cardContainer.effectiveRadius
            color: Qt.rgba(root.cardTintColor.r, root.cardTintColor.g, root.cardTintColor.b, root.cardOpacity)
            border.width: root.isFullSplit ? 0 : root.borderWidth
            border.color: Qt.rgba(root.borderTintColor.r, root.borderTintColor.g, root.borderTintColor.b, root.borderOpacity)

            Rectangle {
                visible: root.isFullSplit
                width: root.borderWidth
                height: parent.height
                anchors.right: (root.isSplitLeft || root.isTerminal) ? parent.right : undefined
                anchors.left: root.isSplitRight ? parent.left : undefined
                color: Qt.rgba(root.borderTintColor.r, root.borderTintColor.g, root.borderTintColor.b, Math.max(0.20, root.borderOpacity))
            }

            Rectangle {
                visible: !root.isPixel && !root.isFullSplit && !root.isBrutalist
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: root.borderWidth }
                height: parent.height * 0.40
                radius: Math.max(0, parent.radius - root.borderWidth)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, root.isLight ? 0.35 : 0.08) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                }
            }
        }

        // Retro Titlebar
        Rectangle {
            visible: root.isPixel && root.showCard && !root.isFullSplit && !root.isMinimalBar
            anchors { top: parent.top; left: parent.left; right: parent.right }
            height: 28
            color: root.accentColor
            border.width: root.borderWidth
            border.color: root.borderTintColor

            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 8 }
                Text {
                    Layout.fillWidth: true
                    text: (root.headerTagText || "LOGIN.EXE").toUpperCase()
                    color: "#090b10"
                    font.family: "monospace"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                Rectangle {
                    Layout.preferredWidth: 15; Layout.preferredHeight: 15
                    color: root.cardTintColor; border.width: 1; border.color: "#090b10"
                    Text { anchors.centerIn: parent; text: "_"; color: root.fgColor; font.family: "monospace"; font.pixelSize: 10; font.weight: Font.Bold }
                }
                Rectangle {
                    Layout.preferredWidth: 15; Layout.preferredHeight: 15
                    color: root.cardTintColor; border.width: 1; border.color: "#090b10"
                    Text { anchors.centerIn: parent; text: "×"; color: root.fgColor; font.family: "monospace"; font.pixelSize: 11; font.weight: Font.Bold }
                }
            }
        }

        // Ephemeris Corner Reticles
        Item {
            visible: root.isEphemeris && root.showCard
            anchors.fill: parent
            z: 9

            Repeater {
                model: 4
                Item {
                    required property int index
                    readonly property bool isRight: index % 2 === 1
                    readonly property bool isBottom: index >= 2
                    x: isRight ? parent.width : 0
                    y: isBottom ? parent.height : 0
                    width: 1
                    height: 1

                    Rectangle { x: -8; y: 0; width: 17; height: 1; color: root.accentColor }
                    Rectangle { x: 0; y: -8; width: 1; height: 17; color: root.accentColor }
                }
            }
        }

        // Card HUD Brackets
        Item {
            anchors.fill: parent
            anchors.margins: -5
            visible: root.hudBrackets && root.showCard && !root.isFullSplit
            Rectangle { anchors.top: parent.top; anchors.left: parent.left; width: 16; height: 2; color: root.accentColor }
            Rectangle { anchors.top: parent.top; anchors.left: parent.left; width: 2; height: 16; color: root.accentColor }
            Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 16; height: 2; color: root.accentColor }
            Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 2; height: 16; color: root.accentColor }
            Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; width: 16; height: 2; color: root.accentColor }
            Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; width: 2; height: 16; color: root.accentColor }
            Rectangle { anchors.bottom: parent.bottom; anchors.right: parent.right; width: 16; height: 2; color: root.accentColor }
            Rectangle { anchors.bottom: parent.bottom; anchors.right: parent.right; width: 2; height: 16; color: root.accentColor }
        }

        Item {
            id: cardMainBody
            anchors {
                left: parent.left
                right: parent.right
                verticalCenter: parent.verticalCenter
                verticalCenterOffset: (root.isFullSplit && (root.showClock || root.showDate)) ? (root.clockStyle === "tape_reel" ? 84 : 48) : (root.isPixel && root.showCard && !root.isMinimalBar && !root.isFullSplit ? 12 : 0)
                leftMargin: root.isFullSplit ? 38 : (root.isMinimalBar ? 20 : 28)
                rightMargin: root.isFullSplit ? 38 : (root.isMinimalBar ? 20 : 28)
            }
            implicitHeight: vertCol.implicitHeight

            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: root; property: "shakeOffset"; to: -9; duration: 45 }
                NumberAnimation { target: root; property: "shakeOffset"; to: 9; duration: 55 }
                NumberAnimation { target: root; property: "shakeOffset"; to: -6; duration: 50 }
                NumberAnimation { target: root; property: "shakeOffset"; to: 6; duration: 50 }
                NumberAnimation { target: root; property: "shakeOffset"; to: 0; duration: 45 }
            }

            ColumnLayout {
                id: vertCol
                width: parent.width
                spacing: 13

                Column {
                    visible: root.isManga && !root.isMinimalBar
                    Layout.fillWidth: true
                    spacing: 4
                    Rectangle { width: parent.width; height: 3; color: root.fgColor }
                    Rectangle { width: parent.width; height: 1; color: root.fgColor; opacity: 0.45 }
                }

                Text {
                    visible: !root.isMinimalBar && root.headerTagText.length > 0 && !(root.isPixel && root.showCard && !root.isFullSplit)
                    Layout.alignment: root.avatarStyle === "square_badge" ? Qt.AlignLeft : Qt.AlignHCenter
                    text: root.headerTagText
                    color: root.isLight ? Qt.darker(root.accentColor, 1.35) : root.accentColor
                    opacity: 0.85
                    font.family: "monospace"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 2.2
                }

                // Style A: Centered Circle Avatar + User Arrows
                RowLayout {
                    visible: !root.isMinimalBar && root.showAvatar && (root.avatarStyle === "circle" || (root.inputStyle === "stacked_astronaut" && root.avatarStyle === "inline_chip"))
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 16

                    Rectangle {
                        visible: root.multiUser
                        Layout.preferredWidth: 28; Layout.preferredHeight: 28; radius: 14
                        color: prevCircleMa.containsMouse ? Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.16) : Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.06)
                        VectorIcon { anchors.centerIn: parent; size: 18; color: root.fgColor; name: "chevron_left" }
                        MouseArea { id: prevCircleMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.cycleUser(-1) }
                    }

                    AvatarBadge {
                        avatarSize: root.isCorner ? 72 : 84
                        sourceUrl: root.avatarSource
                        initialChar: root.avatarInitial
                        fontMain: root.fontMain
                        accentColor: root.accentColor
                        fgColor: root.fgColor
                        ringColor: Qt.rgba(root.borderTintColor.r, root.borderTintColor.g, root.borderTintColor.b, root.isLight ? 0.55 : 0.30)
                        initialPixelSize: 30
                    }

                    Rectangle {
                        visible: root.multiUser
                        Layout.preferredWidth: 28; Layout.preferredHeight: 28; radius: 14
                        color: nextCircleMa.containsMouse ? Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.16) : Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.06)
                        VectorIcon { anchors.centerIn: parent; size: 18; color: root.fgColor; name: "chevron_right" }
                        MouseArea { id: nextCircleMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.cycleUser(1) }
                    }
                }

                // Style B: Side-by-side Avatar + Name
                RowLayout {
                    visible: !root.isMinimalBar && root.avatarStyle === "square_badge"
                    Layout.fillWidth: true
                    spacing: 14

                    AvatarBadge {
                        visible: root.showAvatar
                        avatarSize: 54
                        sourceUrl: root.avatarSource
                        initialChar: root.avatarInitial
                        fontMain: root.fontMain
                        accentColor: root.accentColor
                        fgColor: root.accentColor
                        ringColor: root.accentColor
                        initialPixelSize: 22
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            visible: root.isCyber
                            font.family: "monospace"; font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 1.5
                            color: root.isLight ? Qt.darker(root.accentColor, 1.3) : root.accentColor
                            text: "ID-0" + (root.userIndex + 1)
                        }
                        Text {
                            visible: root.showUserName && root.inputStyle !== "stacked_astronaut"
                            Layout.fillWidth: true; elide: Text.ElideRight
                            font.family: root.fontMain; font.pixelSize: 19; font.weight: Font.Bold
                            color: root.fgColor
                            text: root.isCyber ? root.displayName.toUpperCase() : root.displayName
                        }
                        Text {
                            visible: root.greetingText.length > 0
                            Layout.fillWidth: true; elide: Text.ElideRight
                            font.family: root.fontMain; font.pixelSize: 11
                            color: Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.68)
                            text: root.greetingText
                        }
                    }

                    Text {
                        visible: root.multiUser
                        text: "⇄"
                        color: Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.65)
                        font.pixelSize: 14
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.cycleUser(1) }
                    }
                }

                // Style C: Inline Identity Row or Centered Username
                Column {
                    visible: !root.isMinimalBar && root.avatarStyle !== "square_badge" && ((root.showUserName && root.inputStyle !== "stacked_astronaut") || root.greetingText.length > 0 || (root.avatarStyle === "inline_chip" && root.showAvatar))
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        visible: root.avatarStyle === "inline_chip" && root.inputStyle !== "stacked_astronaut"
                        width: parent.width
                        spacing: 10

                        AvatarBadge {
                            visible: root.showAvatar
                            Layout.alignment: Qt.AlignVCenter
                            avatarSize: 32
                            ringWidth: 1
                            sourceUrl: root.avatarSource
                            initialChar: root.avatarInitial
                            fontMain: root.fontMain
                            accentColor: root.accentColor
                            fgColor: root.darkInkFallback
                            ringColor: root.accentColor
                            initialPixelSize: 13
                        }

                        VectorIcon {
                            visible: !root.showAvatar
                            Layout.alignment: Qt.AlignVCenter
                            size: 16; color: root.darkInkFallback; name: "person"
                        }

                        Text {
                            visible: root.showUserName
                            Layout.fillWidth: true; elide: Text.ElideRight
                            font.family: root.fontMain; font.pixelSize: 17; font.weight: Font.DemiBold
                            color: root.fgColor; text: root.displayName
                        }

                        Text {
                            visible: root.multiUser
                            text: "⇄"; color: Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.55); font.pixelSize: 13
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.cycleUser(1) }
                        }
                    }

                    Row {
                        visible: root.avatarStyle !== "inline_chip" && root.showUserName && root.inputStyle !== "stacked_astronaut"
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 8

                        Text {
                            font.family: root.isPixel || root.isCyber ? "monospace" : root.fontMain
                            font.pixelSize: root.isMinimal ? 15 : 20
                            font.letterSpacing: root.isMinimal ? 3 : 0
                            font.weight: root.isMinimal ? Font.Medium : Font.DemiBold
                            color: root.fgColor
                            text: root.isPixel ? ("> " + root.displayName.toUpperCase()) : (root.isMinimal ? root.displayName.toUpperCase() : root.displayName)
                        }

                        Text {
                            visible: root.multiUser && !root.showAvatar
                            anchors.verticalCenter: parent.verticalCenter
                            text: "⇄"
                            color: Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.60)
                            font.pixelSize: 14
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.cycleUser(1) }
                        }
                    }

                    Text {
                        visible: root.greetingText.length > 0
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        font.family: root.fontMain; font.pixelSize: 12
                        color: Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.72)
                        text: root.greetingText
                    }
                }

                // Astronaut Stacked User Field Box
                Rectangle {
                    visible: !root.isMinimalBar && root.inputStyle === "stacked_astronaut" && root.showUserName
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    radius: root.cardRadius > 0 ? Math.min(14, root.cardRadius) : 4
                    color: root.isLight ? Qt.rgba(0, 0, 0, 0.05) : Qt.rgba(1, 1, 1, 0.08)
                    border.width: 1
                    border.color: Qt.rgba(root.borderTintColor.r, root.borderTintColor.g, root.borderTintColor.b, 0.16)

                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
                        spacing: 10
                        VectorIcon { Layout.alignment: Qt.AlignVCenter; size: 16; color: root.accentColor; name: "person" }
                        Text { Layout.fillWidth: true; text: root.displayName; color: root.fgColor; font.family: root.fontMain; font.pixelSize: 14; font.weight: Font.Medium; elide: Text.ElideRight }
                        Text {
                            visible: root.multiUser; text: "⇄"; color: root.accentColor; font.pixelSize: 14
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.cycleUser(1) }
                        }
                    }
                }

                // Password Entry Field Row
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.isMinimalBar ? 42 : (root.inputStyle === "brutalist_keycap" ? 48 : 44)

                    Rectangle {
                        visible: root.inputStyle === "brutalist_keycap"
                        x: root.shakeOffset + 4; y: 4
                        width: parent.width; height: parent.height; radius: 10
                        color: "#090a0d"
                    }

                    Rectangle {
                        id: passwordPill
                        width: parent.width; height: parent.height; x: root.shakeOffset
                        radius: {
                            if (root.inputStyle === "underline" || root.inputStyle === "retro_bevel") return 0;
                            if (root.inputStyle === "terminal_line" || root.inputStyle === "cyber_bracket") return 3;
                            if (root.inputStyle === "brutalist_keycap") return 10;
                            if (root.inputStyle === "stacked_astronaut" || root.inputStyle === "minimal_bar") return 12;
                            return 22;
                        }
                        color: {
                            if (root.inputStyle === "underline" || root.inputStyle === "minimal_bar") return "transparent";
                            if (root.inputStyle === "terminal_line") return Qt.rgba(root.cardTintColor.r, root.cardTintColor.g, root.cardTintColor.b, 0.85);
                            if (root.isLight) return passwordField.activeFocus ? Qt.rgba(0, 0, 0, 0.10) : Qt.rgba(0, 0, 0, 0.05);
                            return passwordField.activeFocus ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.08);
                        }
                        border.width: {
                            if (root.inputStyle === "underline" || root.inputStyle === "minimal_bar") return 0;
                            if (root.inputStyle === "retro_bevel" || root.inputStyle === "cyber_bracket" || root.inputStyle === "brutalist_keycap") return 2;
                            return 1;
                        }
                        border.color: root.errorMessage !== ""
                            ? Qt.rgba(1.0, 0.38, 0.42, 0.85)
                            : (root.inputStyle === "brutalist_keycap"
                                ? (passwordField.activeFocus ? root.accentColor : root.borderTintColor)
                                : (passwordField.activeFocus ? root.accentColor : Qt.rgba(root.borderTintColor.r, root.borderTintColor.g, root.borderTintColor.b, 0.24)))

                        Rectangle {
                            visible: root.inputStyle === "underline"
                            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                            height: passwordField.activeFocus ? 2 : 1
                            color: root.errorMessage !== "" ? "#ff626e" : (passwordField.activeFocus ? root.accentColor : Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.38))
                            Behavior on height { NumberAnimation { duration: 100 } }
                        }

                        Rectangle {
                            visible: root.inputStyle === "cyber_bracket"
                            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                            width: 4
                            color: passwordField.activeFocus ? root.accentColor : Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.40)
                        }

                        Component { id: emptyCursor; Item {} }

                        RowLayout {
                            anchors {
                                fill: parent
                                leftMargin: (root.inputStyle === "underline" || root.inputStyle === "minimal_bar") ? 2 : 16
                                rightMargin: (root.inputStyle === "underline" || root.inputStyle === "minimal_bar") ? 2 : 8
                            }
                            spacing: 10

                            AvatarBadge {
                                visible: root.isMinimalBar && root.showAvatar && root.avatarStyle !== "hidden"
                                Layout.alignment: Qt.AlignVCenter
                                avatarSize: 30; ringWidth: 1; initialPixelSize: 12
                                sourceUrl: root.avatarSource
                                initialChar: root.avatarInitial
                                fontMain: root.fontMain
                                accentColor: root.accentColor
                                fgColor: root.darkInkFallback
                                ringColor: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.70)
                            }

                            Text {
                                visible: root.isMinimalBar && root.showUserName
                                text: root.displayName
                                color: root.fgColor
                                opacity: 0.85
                                font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.DemiBold
                                verticalAlignment: Text.AlignVCenter
                            }

                            Rectangle {
                                visible: root.isMinimalBar && root.showUserName
                                Layout.preferredWidth: 1; Layout.preferredHeight: 18
                                color: Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.22)
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Text {
                                visible: root.useMonoInputFont
                                text: root.inputStyle === "terminal_line" ? "pass>" : (root.inputStyle === "retro_bevel" ? ">" : "//")
                                color: root.accentColor
                                font.family: "monospace"; font.pixelSize: 13; font.weight: Font.Bold
                            }

                            Item {
                                id: passwordInputWrap
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                readonly property bool shapesActive: !root.showPassword && root.useShapePasswordChars

                                PasswordShapeChars {
                                    anchors { fill: parent; topMargin: 4; bottomMargin: 4 }
                                    visible: passwordInputWrap.shapesActive
                                    length: passwordField.text.length
                                    selectionStart: passwordField.selectionStart
                                    selectionEnd: passwordField.selectionEnd
                                    cursorPosition: passwordField.cursorPosition
                                    inputFocused: passwordField.activeFocus
                                    color: root.fgColor
                                    highlightColor: root.accentColor
                                    caretColor: root.fgColor
                                    selectedTextColor: root.isLight ? "#ffffff" : "#090f1a"
                                    selectionColor: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.45)
                                }

                                TextInput {
                                    id: passwordField
                                    anchors.fill: parent
                                    verticalAlignment: TextInput.AlignVCenter
                                    leftPadding: 2
                                    echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                                    passwordCharacter: root.useMonoInputFont ? "*" : "●"
                                    font.family: root.useMonoInputFont ? "monospace" : root.fontMain
                                    font.pixelSize: (!root.showPassword && !root.useShapePasswordChars) ? 15 : 14
                                    font.letterSpacing: (!root.showPassword && !root.useShapePasswordChars) ? 5 : 0.3
                                    color: passwordInputWrap.shapesActive ? "transparent" : root.fgColor
                                    selectionColor: passwordInputWrap.shapesActive ? "transparent" : Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.45)
                                    selectedTextColor: passwordInputWrap.shapesActive ? "transparent" : root.fgColor
                                    cursorVisible: !passwordInputWrap.shapesActive && activeFocus
                                    cursorDelegate: passwordInputWrap.shapesActive ? emptyCursor : null
                                    clip: true
                                    focus: true
                                    Keys.onReturnPressed: root.submitLogin()
                                    Keys.onEnterPressed: root.submitLogin()
                                    onTextChanged: if (root.errorMessage !== "" && text.length > 0) root.errorMessage = ""
                                }

                                Text {
                                    anchors.fill: parent
                                    leftPadding: 2
                                    verticalAlignment: Text.AlignVCenter
                                    visible: passwordField.text.length === 0
                                    font.family: root.useMonoInputFont ? "monospace" : root.fontMain
                                    font.pixelSize: 13
                                    color: Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.46)
                                    text: root.inputStyle === "retro_bevel" ? "ENTER PASSKEY_" : (root.inputStyle === "terminal_line" ? "pam_auth_key_" : (root.inputStyle === "cyber_bracket" ? "ACCESS_KEY" : textConstants.password))
                                }
                            }

                            Item {
                                visible: passwordField.text.length > 0
                                Layout.preferredWidth: 26; Layout.preferredHeight: 26
                                VectorIcon {
                                    anchors.centerIn: parent; size: 16
                                    color: eyeMa.containsMouse ? root.fgColor : Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.65)
                                    name: root.showPassword ? "visibility_off" : "visibility"
                                }
                                MouseArea { id: eyeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.showPassword = !root.showPassword; passwordField.forceActiveFocus(); } }
                            }

                            Rectangle {
                                visible: root.inputStyle !== "stacked_astronaut" && root.inputStyle !== "cyber_bracket"
                                Layout.preferredWidth: (root.inputStyle === "retro_bevel" || root.inputStyle === "terminal_line") ? 60 : (root.inputStyle === "brutalist_keycap" ? 74 : 32)
                                Layout.preferredHeight: root.inputStyle === "brutalist_keycap" ? 34 : 32
                                radius: {
                                    if (root.inputStyle === "retro_bevel" || root.inputStyle === "terminal_line") return 0;
                                    if (root.inputStyle === "brutalist_keycap") return 7;
                                    if (root.inputStyle === "underline") return 6;
                                    if (root.inputStyle === "minimal_bar") return 10;
                                    return 16;
                                }
                                border.width: root.inputStyle === "brutalist_keycap" ? 2 : 0
                                border.color: root.borderTintColor
                                color: {
                                    if (root.inputStyle === "underline") return submitMa.containsMouse ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.20) : "transparent";
                                    if (root.inputStyle === "retro_bevel" || root.inputStyle === "terminal_line" || root.inputStyle === "brutalist_keycap") return root.accentColor;
                                    return (passwordField.text.length > 0)
                                        ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, submitMa.containsMouse ? 0.90 : 0.72)
                                        : (root.isLight ? Qt.rgba(0, 0, 0, 0.10) : Qt.rgba(1, 1, 1, 0.14));
                                }

                                Text {
                                    visible: root.inputStyle === "retro_bevel" || root.inputStyle === "terminal_line" || root.inputStyle === "brutalist_keycap"
                                    anchors.centerIn: parent
                                    text: root.loggingIn ? "..." : (root.inputStyle === "terminal_line" ? "AUTH" : (root.inputStyle === "brutalist_keycap" ? "ENTER →" : "OK"))
                                    color: "#090b10"
                                    font.family: root.inputStyle === "brutalist_keycap" ? root.fontMain : "monospace"
                                    font.pixelSize: 11; font.weight: Font.Bold
                                }
                                VectorIcon {
                                    visible: root.inputStyle !== "retro_bevel" && root.inputStyle !== "terminal_line" && root.inputStyle !== "brutalist_keycap"
                                    anchors.centerIn: parent; size: 17
                                    color: (root.inputStyle === "underline")
                                        ? (passwordField.text.length > 0 ? root.accentColor : root.fgColor)
                                        : (passwordField.text.length > 0 ? "#090f1a" : root.fgColor)
                                    name: root.loggingIn ? "hourglass_top" : "arrow_forward"
                                }
                                MouseArea { id: submitMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.submitLogin() }
                            }
                        }
                    }
                }

                Rectangle {
                    visible: !root.isMinimalBar && (root.inputStyle === "stacked_astronaut" || root.inputStyle === "cyber_bracket")
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: root.inputStyle === "cyber_bracket" ? 3 : 12
                    color: btnWideMa.containsPress ? Qt.darker(root.accentColor, 1.15) : (btnWideMa.containsMouse ? Qt.lighter(root.accentColor, 1.08) : root.accentColor)
                    border.width: root.inputStyle === "cyber_bracket" ? 1 : 0
                    border.color: "#ffffff"
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: root.loggingIn
                            ? (root.inputStyle === "cyber_bracket" ? "[ AUTHENTICATING... ]" : "Signing in...")
                            : (root.inputStyle === "cyber_bracket" ? "[ AUTHENTICATE → ]" : (textConstants.login || "Sign In"))
                        color: "#090d16"
                        font.family: root.inputStyle === "cyber_bracket" ? "monospace" : root.fontMain
                        font.pixelSize: 13; font.weight: Font.Bold
                        font.letterSpacing: root.inputStyle === "cyber_bracket" ? 1.5 : 0.4
                    }
                    MouseArea { id: btnWideMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.submitLogin() }
                }

                Text {
                    visible: root.errorMessage !== "" || root.loggingIn
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    font.family: root.fontMain; font.pixelSize: 12
                    color: root.loggingIn ? root.accentColor : "#ff7e88"
                    text: root.loggingIn ? "Unlocking session..." : root.errorMessage
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: root.sessionMenuOpen
        z: 10
        onClicked: {
            root.sessionMenuOpen = false;
            passwordField.forceActiveFocus();
        }
    }

    Rectangle {
        id: sessionDropdown
        visible: root.sessionMenuOpen && root.showSessionSelector
        z: 11
        width: Math.min(248, Math.max(180, root.width - 32))
        height: Math.min(Math.max(80, root.height - 64), sessionListCol.implicitHeight + 12)
        x: Math.max(16, Math.min(root.width - width - 16, Math.round(bottomDock.x + (bottomDock.width - width) / 2)))
        y: Math.max(16, Math.min(root.height - height - 16, root.isCorner ? (bottomDock.y + bottomDock.height + 10) : (bottomDock.y - height - 10)))
        radius: root.isPixel ? 0 : (root.isCyber ? 6 : 16)
        color: root.isLight ? Qt.rgba(0.96, 0.97, 1.0, 0.95) : Qt.rgba(0.08, 0.10, 0.14, 0.94)
        border.width: root.borderWidth
        border.color: root.isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(root.borderTintColor.r, root.borderTintColor.g, root.borderTintColor.b, 0.25)

        ColumnLayout {
            id: sessionListCol
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 6 }
            spacing: 2

            Repeater {
                model: sessionModel
                delegate: Rectangle {
                    id: sessItem
                    required property int index
                    required property string name
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: root.isPixel ? 0 : 10
                    color: sessMa.containsMouse
                        ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.22)
                        : (index === root.sessionIndex ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.12) : "transparent")

                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 8
                        Text {
                            Layout.fillWidth: true; elide: Text.ElideRight
                            font.family: root.fontMain; font.pixelSize: 13
                            font.weight: sessItem.index === root.sessionIndex ? Font.DemiBold : Font.Normal
                            color: root.fgColor; text: sessItem.name
                        }
                        VectorIcon {
                            Layout.alignment: Qt.AlignVCenter
                            visible: sessItem.index === root.sessionIndex
                            size: 16; color: root.accentColor; name: "check"
                        }
                    }

                    MouseArea {
                        id: sessMa
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.sessionIndex = sessItem.index;
                            root.sessionMenuOpen = false;
                            passwordField.forceActiveFocus();
                        }
                    }
                }
            }
        }
    }

    SessionPowerDock {
        id: bottomDock
        z: 6
        showPowerButtons: root.showPowerButtons
        showSessionSelector: root.showSessionSelector
        powerStyle: root.powerStyle
        isPreviewMode: root.isPreviewMode
        isCorner: root.isCorner
        isManga: root.isManga
        isQuad: root.isQuad
        isLight: root.isLight
        isTerminal: root.isTerminal
        rootWidth: root.width
        fontMain: root.fontMain
        fgColor: root.fgColor
        accentColor: root.accentColor
        borderTintColor: root.borderTintColor
        currentSessionName: sessionHelper.currentName
        sessionMenuOpen: root.sessionMenuOpen
        suspendLabel: textConstants.suspend || "Suspend"
        rebootLabel: textConstants.reboot || "Reboot"
        shutdownLabel: textConstants.shutdown || "Shutdown"
        canSuspend: Boolean(sddm && sddm.canSuspend)
        canReboot: Boolean(sddm && sddm.canReboot)
        canPowerOff: Boolean(sddm && sddm.canPowerOff)

        x: {
            if (root.isCorner) return Math.min(Math.max(16, root.width - width - 16), Math.min(48, Math.round(root.width * 0.04)));
            if (root.isQuad) return Math.max(16, root.width - width - Math.min(48, Math.round(root.width * 0.04)));
            if (root.isManga) return Math.min(Math.max(16, root.width - width - 16), Math.min(64, Math.round(root.width * 0.05)));
            if (root.isFullSplit) return Math.max(12, Math.round(cardContainer.x + (cardContainer.width - width) / 2));
            return Math.max(16, Math.min(root.width - width - 16, Math.round((root.width - width) / 2)));
        }
        y: {
            if (root.isCorner) return 26;
            if (root.isEphemeris) return Math.min(root.height - height - 14, Math.max(cardContainer.y + cardContainer.height + 10, Math.round(root.height * 0.84)));
            return root.height - height - Math.max(18, Math.min(34, Math.round(root.height * 0.032)));
        }

        onToggleSessionMenu: root.sessionMenuOpen = !root.sessionMenuOpen
        onTriggerPower: (action) => {
            if (root.isPreviewMode) return;
            if (action === "suspend") sddm.suspend();
            else if (action === "reboot") sddm.reboot();
            else if (action === "poweroff") sddm.powerOff();
        }
    }

    Component.onCompleted: {
        passwordField.forceActiveFocus();
    }
}
