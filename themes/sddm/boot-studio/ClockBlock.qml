import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

Item {
    id: clockBlock
    required property string clockStyle
    required property bool showClock
    required property bool showDate
    required property bool showSeconds
    required property bool use24h
    required property real responsiveClockSize
    required property string fontMain
    required property string fontClock
    required property color fgColor
    required property color accentColor
    required property color cardTintColor
    required property color borderTintColor
    required property bool isLight
    required property bool isCorner
    required property bool isQuad
    required property bool isManga
    required property bool isBentoSplit
    required property bool isSplit
    required property string hostName

    readonly property bool leftAlignedLayout: isCorner || isQuad || isManga || isBentoSplit

    visible: showClock || showDate
    implicitWidth: clockLoaderCol.implicitWidth
    implicitHeight: clockLoaderCol.implicitHeight
    width: implicitWidth
    height: implicitHeight

    property date now: new Date()
    Timer {
        interval: (clockBlock.showSeconds || clockBlock.clockStyle === "cyber_telemetry" || clockBlock.clockStyle === "terminal_prompt" || clockBlock.clockStyle === "tape_reel") ? 250 : 1000
        running: clockBlock.showClock || clockBlock.showDate
        repeat: true
        onTriggered: clockBlock.now = new Date()
    }

    function formattedHours(dt) {
        return Qt.formatTime(dt, use24h ? "HH" : "hh");
    }
    function formattedMinutes(dt) {
        return Qt.formatTime(dt, "mm");
    }
    function formattedClock(dt) {
        if (use24h) {
            return Qt.formatTime(dt, showSeconds ? "HH:mm:ss" : "HH:mm");
        }
        return Qt.formatTime(dt, showSeconds ? "h:mm:ss AP" : "h:mm AP").replace(/\s*(AM|PM)$/i, "");
    }

    Column {
        id: clockLoaderCol
        spacing: 4

        // 1. stacked_sans
        Column {
            visible: clockBlock.clockStyle === "stacked_sans"
            spacing: 4
            Text {
                visible: clockBlock.showDate
                anchors.horizontalCenter: clockBlock.isCorner ? undefined : parent.horizontalCenter
                font.family: clockBlock.fontMain
                font.pixelSize: Math.max(14, Math.round(clockBlock.responsiveClockSize * 0.21))
                font.weight: Font.Medium
                color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.85)
                text: Qt.formatDate(clockBlock.now, "dddd, d MMMM")
            }
            Text {
                visible: clockBlock.showClock
                anchors.horizontalCenter: clockBlock.isCorner ? undefined : parent.horizontalCenter
                font.family: clockBlock.fontClock
                font.pixelSize: clockBlock.responsiveClockSize
                font.weight: Font.DemiBold
                font.letterSpacing: -2
                color: clockBlock.fgColor
                text: clockBlock.formattedClock(clockBlock.now)
            }
        }

        // 2. vertical_hero
        Column {
            visible: clockBlock.clockStyle === "vertical_hero"
            spacing: -14
            Text {
                visible: clockBlock.showDate
                anchors.horizontalCenter: clockBlock.isCorner ? undefined : parent.horizontalCenter
                font.family: "monospace"
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.letterSpacing: 3.2
                color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.72)
                text: Qt.formatDate(clockBlock.now, "ddd // dd MMM").toUpperCase()
            }
            Item { width: 1; height: 14; visible: clockBlock.showDate }
            Text {
                visible: clockBlock.showClock
                anchors.horizontalCenter: clockBlock.isCorner ? undefined : parent.horizontalCenter
                font.family: clockBlock.fontClock
                font.pixelSize: Math.round(clockBlock.responsiveClockSize * 0.96)
                font.weight: Font.Black
                font.letterSpacing: -3
                color: clockBlock.fgColor
                text: clockBlock.formattedHours(clockBlock.now)
            }
            Text {
                visible: clockBlock.showClock
                anchors.horizontalCenter: clockBlock.isCorner ? undefined : parent.horizontalCenter
                font.family: clockBlock.fontClock
                font.pixelSize: Math.round(clockBlock.responsiveClockSize * 0.96)
                font.weight: Font.Black
                font.letterSpacing: -3
                color: clockBlock.accentColor
                text: clockBlock.formattedMinutes(clockBlock.now)
            }
        }

        // 3. editorial_giant
        RowLayout {
            visible: clockBlock.clockStyle === "editorial_giant"
            spacing: 18
            Item {
                visible: clockBlock.showClock
                Layout.preferredWidth: editorialTimeTxt.implicitWidth
                Layout.preferredHeight: editorialTimeTxt.implicitHeight

                Text {
                    id: editorialTimeTxt
                    font.family: clockBlock.fontClock
                    font.pixelSize: Math.round(clockBlock.responsiveClockSize * 1.15)
                    font.weight: Font.Light
                    font.letterSpacing: -4
                    color: clockBlock.fgColor
                    text: clockBlock.formattedClock(clockBlock.now)
                }
                MultiEffect {
                    anchors.fill: editorialTimeTxt
                    source: editorialTimeTxt
                    shadowEnabled: true
                    shadowColor: clockBlock.isLight ? Qt.rgba(1, 1, 1, 0.50) : Qt.rgba(0, 0, 0, 0.65)
                    shadowBlur: 0.45
                    shadowVerticalOffset: 2
                }
            }
            Rectangle {
                visible: clockBlock.showDate && clockBlock.showClock
                Layout.preferredWidth: 2
                Layout.preferredHeight: Math.round(clockBlock.responsiveClockSize * 0.62)
                color: clockBlock.accentColor
                Layout.alignment: Qt.AlignVCenter
            }
            Column {
                visible: clockBlock.showDate
                Layout.alignment: Qt.AlignVCenter
                spacing: 2
                Text {
                    font.family: clockBlock.fontMain
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    font.letterSpacing: 3
                    color: clockBlock.isLight ? Qt.darker(clockBlock.accentColor, 1.35) : clockBlock.accentColor
                    text: Qt.formatDate(clockBlock.now, "dddd").toUpperCase()
                }
                Text {
                    font.family: clockBlock.fontMain
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.88)
                    text: Qt.formatDate(clockBlock.now, "dd MMMM")
                }
            }
        }

        // 4. cyber_telemetry
        Column {
            visible: clockBlock.clockStyle === "cyber_telemetry"
            spacing: 4
            Text {
                font.family: "monospace"
                font.pixelSize: 11
                font.weight: Font.Bold
                font.letterSpacing: 2.2
                color: clockBlock.accentColor
                text: "[ SYS_CLK // " + Qt.formatDate(clockBlock.now, "yyyy.MM.dd").toUpperCase() + " ]"
            }
            RowLayout {
                spacing: 10
                Rectangle {
                    Layout.preferredWidth: 4
                    Layout.preferredHeight: Math.round(clockBlock.responsiveClockSize * 0.72)
                    color: clockBlock.accentColor
                    Layout.alignment: Qt.AlignVCenter
                }
                Text {
                    visible: clockBlock.showClock
                    font.family: "monospace"
                    font.pixelSize: Math.round(clockBlock.responsiveClockSize * 0.82)
                    font.weight: Font.Bold
                    font.letterSpacing: 1
                    color: clockBlock.fgColor
                    text: Qt.formatTime(clockBlock.now, "HH:mm:ss")
                }
            }
            Text {
                visible: clockBlock.showDate
                font.family: "monospace"
                font.pixelSize: 11
                font.letterSpacing: 1.8
                color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.72)
                text: Qt.formatDate(clockBlock.now, "dddd").toUpperCase() + "  //  SEAT-0 READY"
            }
        }

        // 5. retro_crt
        Rectangle {
            visible: clockBlock.clockStyle === "retro_crt"
            width: retroClkCol.implicitWidth + 32
            height: retroClkCol.implicitHeight + 22
            color: Qt.rgba(clockBlock.cardTintColor.r, clockBlock.cardTintColor.g, clockBlock.cardTintColor.b, 0.90)
            border.width: 2
            border.color: clockBlock.borderTintColor

            Rectangle {
                x: 5; y: 5; z: -1
                width: parent.width; height: parent.height
                color: Qt.rgba(0, 0, 0, 0.85)
            }

            Column {
                id: retroClkCol
                anchors.centerIn: parent
                spacing: 2
                Text {
                    visible: clockBlock.showDate
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.family: "monospace"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    font.letterSpacing: 1.5
                    color: clockBlock.accentColor
                    text: "┌─ " + Qt.formatDate(clockBlock.now, "ddd dd MMM").toUpperCase() + " ─┐"
                }
                Text {
                    visible: clockBlock.showClock
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.family: "monospace"
                    font.pixelSize: Math.round(clockBlock.responsiveClockSize * 0.76)
                    font.weight: Font.Bold
                    font.letterSpacing: 4
                    color: clockBlock.fgColor
                    text: Qt.formatTime(clockBlock.now, clockBlock.use24h ? "HH:mm" : "hh:mm")
                }
            }
        }

        // 6. minimal_line
        Column {
            visible: clockBlock.clockStyle === "minimal_line"
            spacing: 8
            Item {
                visible: clockBlock.showDate
                anchors.horizontalCenter: clockBlock.isCorner ? undefined : parent.horizontalCenter
                width: minDateTxt.implicitWidth
                height: minDateTxt.implicitHeight

                Text {
                    id: minDateTxt
                    font.family: clockBlock.fontMain
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.letterSpacing: 4.5
                    color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.84)
                    text: Qt.formatDate(clockBlock.now, "dddd  •  dd MMMM").toUpperCase()
                }
                MultiEffect {
                    visible: !clockBlock.isSplit
                    anchors.fill: minDateTxt
                    source: minDateTxt
                    shadowEnabled: true
                    shadowColor: clockBlock.isLight ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.72)
                    shadowBlur: 0.35
                    shadowVerticalOffset: 1
                }
            }
            Item {
                visible: clockBlock.showClock
                anchors.horizontalCenter: clockBlock.isCorner ? undefined : parent.horizontalCenter
                width: minTimeTxt.implicitWidth
                height: minTimeTxt.implicitHeight

                Text {
                    id: minTimeTxt
                    font.family: clockBlock.fontClock
                    font.pixelSize: Math.round(clockBlock.responsiveClockSize * 1.12)
                    font.weight: Font.Thin
                    font.letterSpacing: -2
                    color: clockBlock.fgColor
                    text: clockBlock.formattedClock(clockBlock.now)
                }
                MultiEffect {
                    visible: !clockBlock.isSplit
                    anchors.fill: minTimeTxt
                    source: minTimeTxt
                    shadowEnabled: true
                    shadowColor: clockBlock.isLight ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.72)
                    shadowBlur: 0.45
                    shadowVerticalOffset: 2
                }
            }
            Rectangle {
                anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
                width: 64
                height: 1
                color: clockBlock.accentColor
                opacity: 0.75
            }
        }

        // 7. pixel_stacked_duo
        Column {
            visible: clockBlock.clockStyle === "pixel_stacked_duo"
            spacing: 12

            Column {
                anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
                spacing: -24
                Text {
                    visible: clockBlock.showClock
                    font.family: clockBlock.fontClock
                    font.pixelSize: Math.round(clockBlock.responsiveClockSize * 1.24)
                    font.weight: Font.Bold
                    font.letterSpacing: -4
                    color: clockBlock.fgColor
                    text: clockBlock.formattedHours(clockBlock.now)
                }
                Text {
                    visible: clockBlock.showClock
                    font.family: clockBlock.fontClock
                    font.pixelSize: Math.round(clockBlock.responsiveClockSize * 1.24)
                    font.weight: Font.Bold
                    font.letterSpacing: -4
                    color: clockBlock.accentColor
                    text: clockBlock.formattedMinutes(clockBlock.now)
                }
            }

            Rectangle {
                visible: clockBlock.showDate
                anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
                implicitWidth: pixelDateLbl.implicitWidth + 28
                implicitHeight: 34
                width: implicitWidth
                height: implicitHeight
                radius: 17
                color: Qt.rgba(clockBlock.accentColor.r, clockBlock.accentColor.g, clockBlock.accentColor.b, clockBlock.isLight ? 0.22 : 0.24)
                border.width: 1
                border.color: Qt.rgba(clockBlock.accentColor.r, clockBlock.accentColor.g, clockBlock.accentColor.b, 0.45)

                Text {
                    id: pixelDateLbl
                    anchors.centerIn: parent
                    font.family: clockBlock.fontMain
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    font.letterSpacing: 1.5
                    color: clockBlock.fgColor
                    text: Qt.formatDate(clockBlock.now, "dddd, MMM d").toUpperCase()
                }
            }
        }

        // 8. orbital_ring
        Column {
            visible: clockBlock.clockStyle === "orbital_ring"
            spacing: 6

            Item {
                id: orbitalClockStage
                readonly property int dialW: Math.max(260, Math.round(clockBlock.responsiveClockSize * 3.1))
                readonly property int dialH: Math.max(110, Math.round(clockBlock.responsiveClockSize * 1.28))
                width: dialW
                height: dialH
                property real orbitAngle: 0

                Timer {
                    interval: 55
                    running: clockBlock.clockStyle === "orbital_ring" && clockBlock.showClock
                    repeat: true
                    onTriggered: orbitalClockStage.orbitAngle = (orbitalClockStage.orbitAngle + 0.024) % (Math.PI * 2)
                }

                Item {
                    anchors.centerIn: parent
                    width: parent.dialW
                    height: Math.round(parent.dialH * 0.72)
                    rotation: -14

                    Canvas {
                        anchors.fill: parent
                        property color ringColor: clockBlock.accentColor
                        onRingColorChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);
                            ctx.strokeStyle = Qt.rgba(clockBlock.accentColor.r, clockBlock.accentColor.g, clockBlock.accentColor.b, 0.42);
                            ctx.lineWidth = 1.4;
                            ctx.beginPath();
                            ctx.ellipse(2, 2, width - 4, height - 4);
                            ctx.stroke();
                        }
                    }

                    Rectangle {
                        width: 9; height: 9; radius: 4.5
                        color: clockBlock.accentColor
                        x: (parent.width * 0.5) + ((parent.width * 0.5 - 3) * Math.cos(orbitalClockStage.orbitAngle)) - width * 0.5
                        y: (parent.height * 0.5) + ((parent.height * 0.5 - 3) * Math.sin(orbitalClockStage.orbitAngle)) - height * 0.5
                    }
                }

                Text {
                    visible: clockBlock.showClock
                    anchors.centerIn: parent
                    font.family: clockBlock.fontClock
                    font.pixelSize: Math.round(clockBlock.responsiveClockSize * 1.06)
                    font.weight: Font.Light
                    font.letterSpacing: 3
                    color: clockBlock.fgColor
                    text: clockBlock.formattedClock(clockBlock.now)
                }
            }

            Row {
                visible: clockBlock.showDate
                anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
                spacing: 10
                Rectangle { width: 32; height: 1; color: clockBlock.accentColor; opacity: 0.65; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    font.family: clockBlock.fontMain
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    font.letterSpacing: 3.5
                    color: clockBlock.fgColor
                    opacity: 0.86
                    text: Qt.formatDate(clockBlock.now, "dddd · dd MMM yyyy").toUpperCase()
                }
                Rectangle { width: 32; height: 1; color: clockBlock.accentColor; opacity: 0.65; anchors.verticalCenter: parent.verticalCenter }
            }
        }

        // 9. tape_reel
        Column {
            visible: clockBlock.clockStyle === "tape_reel"
            anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
            spacing: 8

            Row {
                anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
                spacing: 12
                visible: clockBlock.showClock

                Repeater {
                    readonly property int curH: clockBlock.use24h ? clockBlock.now.getHours() : ((clockBlock.now.getHours() % 12) || 12)
                    readonly property int curM: clockBlock.now.getMinutes()
                    readonly property int curS: clockBlock.now.getSeconds()
                    model: [
                        { label: "HR", val: curH, mod: clockBlock.use24h ? 24 : 12, zeroBase: clockBlock.use24h },
                        { label: "MIN", val: curM, mod: 60, zeroBase: true },
                        { label: "SEC", val: curS, mod: 60, zeroBase: true }
                    ]
                    delegate: Rectangle {
                        id: drumItem
                        required property var modelData
                        width: 66
                        height: 126
                        radius: 6
                        color: Qt.rgba(clockBlock.cardTintColor.r, clockBlock.cardTintColor.g, clockBlock.cardTintColor.b, 0.84)
                        border.width: 1
                        border.color: Qt.rgba(clockBlock.borderTintColor.r, clockBlock.borderTintColor.g, clockBlock.borderTintColor.b, 0.30)

                        function fmtDrum(v, m, zBase) {
                            let n = ((v % m) + m) % m;
                            if (!zBase && n === 0) n = m;
                            return String(n).padStart(2, "0");
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left; anchors.right: parent.right
                            height: 38
                            color: Qt.rgba(clockBlock.accentColor.r, clockBlock.accentColor.g, clockBlock.accentColor.b, 0.14)
                            Rectangle { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right; height: 1.5; color: clockBlock.accentColor }
                            Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right; height: 1.5; color: clockBlock.accentColor }
                        }

                        Column {
                            anchors { left: parent.left; leftMargin: 5; verticalCenter: parent.verticalCenter }
                            spacing: 14
                            Repeater {
                                model: 4
                                Rectangle {
                                    width: 5; height: 6; radius: 1
                                    color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.25)
                                }
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: 4
                            spacing: 4
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                font.family: "monospace"; font.pixelSize: 16; font.weight: Font.Medium
                                color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.28)
                                text: drumItem.fmtDrum(drumItem.modelData.val - 1, drumItem.modelData.mod, drumItem.modelData.zeroBase)
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                font.family: "monospace"; font.pixelSize: 25; font.weight: Font.Black
                                color: clockBlock.fgColor
                                text: drumItem.fmtDrum(drumItem.modelData.val, drumItem.modelData.mod, drumItem.modelData.zeroBase)
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                font.family: "monospace"; font.pixelSize: 16; font.weight: Font.Medium
                                color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.28)
                                text: drumItem.fmtDrum(drumItem.modelData.val + 1, drumItem.modelData.mod, drumItem.modelData.zeroBase)
                            }
                        }

                        Text {
                            anchors.bottom: parent.bottom; anchors.bottomMargin: 4
                            anchors.horizontalCenter: parent.horizontalCenter
                            font.family: "monospace"; font.pixelSize: 8; font.weight: Font.Bold; font.letterSpacing: 1.5
                            color: clockBlock.accentColor
                            text: drumItem.modelData.label
                        }
                    }
                }
            }

            Text {
                visible: clockBlock.showDate
                anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
                font.family: "monospace"
                font.pixelSize: 11
                font.letterSpacing: 2.8
                color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.72)
                text: Qt.formatDate(clockBlock.now, "ddd · dd MMM yyyy").toUpperCase()
            }
        }

        // 10. terminal_prompt
        Column {
            visible: clockBlock.clockStyle === "terminal_prompt"
            spacing: 4
            Text {
                font.family: "monospace"
                font.pixelSize: 11
                font.weight: Font.Bold
                font.letterSpacing: 1.4
                color: clockBlock.accentColor
                text: "TTY1 // PAM_GATE [" + (clockBlock.hostName || "LOCALHOST").toUpperCase() + "]"
            }
            Row {
                spacing: 8
                visible: clockBlock.showClock
                Text {
                    font.family: "monospace"
                    font.pixelSize: Math.round(clockBlock.responsiveClockSize * 0.74)
                    font.weight: Font.Bold
                    color: clockBlock.fgColor
                    text: "> " + Qt.formatTime(clockBlock.now, "HH:mm:ss")
                }
                Text {
                    font.family: "monospace"
                    font.pixelSize: Math.round(clockBlock.responsiveClockSize * 0.74)
                    font.weight: Font.Bold
                    color: clockBlock.accentColor
                    text: "_"
                    opacity: (clockBlock.now.getSeconds() % 2 === 0) ? 1.0 : 0.15
                }
            }
            Text {
                visible: clockBlock.showDate
                font.family: "monospace"
                font.pixelSize: 11
                font.letterSpacing: 1.8
                color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.72)
                text: Qt.formatDate(clockBlock.now, "yyyy-MM-dd  ddd").toUpperCase() + "  //  STATUS: LOCKED"
            }
        }

        // 11. ephemeris_chart
        Column {
            id: ephClockCol
            visible: clockBlock.clockStyle === "ephemeris_chart"
            spacing: 5

            function dayOfYearStr(dt) {
                var start = new Date(dt.getFullYear(), 0, 0);
                var diff = dt - start + ((start.getTimezoneOffset() - dt.getTimezoneOffset()) * 60000);
                var day = Math.floor(diff / 86400000);
                return ("00" + day).slice(-3);
            }

            readonly property int vernierW: Math.max(240, Math.round(clockBlock.responsiveClockSize * 3.1))

            Item {
                visible: clockBlock.showClock || clockBlock.showDate
                anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
                width: ephClockCol.vernierW
                height: 16

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 1
                    color: Qt.rgba(clockBlock.accentColor.r, clockBlock.accentColor.g, clockBlock.accentColor.b, 0.36)
                }

                Repeater {
                    model: 17
                    Rectangle {
                        required property int index
                        x: Math.round(index * (ephClockCol.vernierW - 1) / 16)
                        anchors.verticalCenter: parent.verticalCenter
                        width: 1
                        height: (index % 4 === 0) ? 10 : 5
                        color: (index === 8)
                            ? clockBlock.accentColor
                            : Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, (index % 4 === 0) ? 0.55 : 0.28)
                    }
                }
            }

            Text {
                visible: clockBlock.showDate
                anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
                font.family: "monospace"
                font.pixelSize: Math.max(10, Math.round(clockBlock.responsiveClockSize * 0.14))
                font.letterSpacing: 2.2
                color: clockBlock.accentColor
                text: "DOY " + ephClockCol.dayOfYearStr(clockBlock.now) + "  //  " + Qt.formatDate(clockBlock.now, "ddd dd MMM yyyy").toUpperCase()
            }

            Text {
                visible: clockBlock.showClock
                anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
                font.family: clockBlock.fontClock
                font.pixelSize: clockBlock.responsiveClockSize
                font.weight: Font.Medium
                font.letterSpacing: 3.0
                color: clockBlock.fgColor
                text: clockBlock.formattedClock(clockBlock.now)
            }

            Item {
                visible: clockBlock.showClock
                anchors.horizontalCenter: clockBlock.leftAlignedLayout ? undefined : parent.horizontalCenter
                width: ephClockCol.vernierW
                height: 10

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 1
                    color: Qt.rgba(clockBlock.fgColor.r, clockBlock.fgColor.g, clockBlock.fgColor.b, 0.24)
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 2
                    color: clockBlock.accentColor
                    x: Math.round((clockBlock.now.getSeconds() / 59.0) * (parent.width - width))
                }
            }
        }
    }
}
