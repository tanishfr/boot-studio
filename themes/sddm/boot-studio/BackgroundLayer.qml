import QtQuick
import QtQuick.Effects

Item {
    id: bgRoot
    required property string bgSource
    required property string bgPoster
    required property bool isVideoBg
    required property bool isGifBg
    required property real videoSpeed
    required property real bgBlur
    required property real bgDim
    required property bool isLight
    required property bool isManga
    required property bool isFullSplit
    required property bool isSplitRight
    required property bool scanlines
    required property bool matrixRain
    required property bool oscilloscope
    required property bool hudBrackets
    required property color accentColor
    required property color cardTintColor
    required property real cardWidth
    required property real cardX
    required property real cardW

    readonly property Item blurSourceItem: wallpaperAmbient.visible ? wallpaperAmbient : bgRawStage

    Item {
        id: bgRawStage
        anchors.fill: parent
        // Keep visible when blur is active so animated GIFs / MP4s continue advancing frames
        opacity: bgRoot.bgBlur > 0.01 ? 0.001 : 1.0

        Image {
            id: wallpaperRaw
            anchors.fill: parent
            source: bgRoot.isVideoBg ? (bgRoot.bgPoster || "background_poster.jpg") : (bgRoot.isGifBg ? "" : bgRoot.bgSource)
            fillMode: Image.PreserveAspectCrop
            smooth: true
            asynchronous: false
            visible: !bgRoot.isGifBg
        }

        AnimatedImage {
            anchors.fill: parent
            source: bgRoot.isGifBg ? bgRoot.bgSource : ""
            fillMode: Image.PreserveAspectCrop
            smooth: true
            playing: bgRoot.isGifBg
            visible: bgRoot.isGifBg
        }

        Item {
            id: videoHost
            anchors.fill: parent
            visible: bgRoot.isVideoBg

            Component.onCompleted: {
                if (!bgRoot.isVideoBg) return;
                const videoUrl = Qt.resolvedUrl(bgRoot.bgSource);
                const qmlCode = 'import QtQuick; import QtMultimedia; Item { '
                    + 'anchors.fill: parent; '
                    + 'MediaPlayer { id: bgPlayer; source: "' + String(videoUrl).replace(/"/g, '\\"') + '"; '
                    + 'loops: MediaPlayer.Infinite; playbackRate: ' + bgRoot.videoSpeed + '; videoOutput: bgVid; '
                    + 'Component.onCompleted: play() } '
                    + 'VideoOutput { id: bgVid; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop } '
                    + '}';
                try {
                    Qt.createQmlObject(qmlCode, videoHost, "dynamicVideoWallpaper");
                } catch (err) {
                    // QtMultimedia unavailable: static poster remains visible
                }
            }
        }
    }

    MultiEffect {
        id: wallpaperAmbient
        anchors.fill: bgRawStage
        source: bgRawStage
        visible: bgRoot.bgBlur > 0.01
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: bgRoot.bgBlur
        saturation: bgRoot.isLight ? 0.04 : -0.05
        brightness: bgRoot.isLight ? 0.03 : -0.06
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: bgRoot.isLight ? Qt.rgba(0.95, 0.97, 1.0, Math.min(0.65, bgRoot.bgDim)) : Qt.rgba(0.03, 0.04, 0.06, Math.min(0.95, bgRoot.bgDim)) }
            GradientStop { position: 0.5; color: bgRoot.isLight ? Qt.rgba(0.95, 0.97, 1.0, Math.max(0.0, bgRoot.bgDim * 0.5)) : Qt.rgba(0.03, 0.04, 0.06, Math.max(0.0, bgRoot.bgDim * 0.72)) }
            GradientStop { position: 1.0; color: bgRoot.isLight ? Qt.rgba(0.92, 0.95, 1.0, Math.min(0.70, bgRoot.bgDim + 0.08)) : Qt.rgba(0.02, 0.03, 0.05, Math.min(0.95, bgRoot.bgDim + 0.16)) }
        }
    }

    Rectangle {
        visible: bgRoot.isManga
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
        width: Math.min(parent.width, Math.max(580, bgRoot.cardWidth * 2.1))
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(bgRoot.cardTintColor.r, bgRoot.cardTintColor.g, bgRoot.cardTintColor.b, 0.92) }
            GradientStop { position: 0.52; color: Qt.rgba(bgRoot.cardTintColor.r, bgRoot.cardTintColor.g, bgRoot.cardTintColor.b, 0.55) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Canvas {
        id: scanlineCanvas
        anchors.fill: parent
        visible: bgRoot.scanlines
        opacity: 0.24
        onVisibleChanged: if (visible) requestPaint()
        onWidthChanged: if (visible) requestPaint()
        onHeightChanged: if (visible) requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = "#000000";
            for (let yy = 0; yy < height; yy += 4) {
                ctx.fillRect(0, yy, width, 1);
            }
        }
    }

    Canvas {
        id: matrixCanvas
        anchors.fill: parent
        visible: bgRoot.matrixRain
        opacity: bgRoot.isLight ? 0.16 : 0.26
        property var drops: []
        readonly property string glyphs: "0123456789ABCDEF$#@*+=:;<>/\\ｦｱｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄ"

        function ensureDrops() {
            const colW = 26;
            const cols = Math.max(1, Math.floor(width / colW));
            if (drops.length !== cols) {
                const arr = [];
                for (let i = 0; i < cols; ++i) {
                    arr.push({ y: Math.floor(Math.random() * 45), speed: 0.55 + (i % 4) * 0.22, len: 7 + (i % 6) });
                }
                drops = arr;
            }
        }

        Timer {
            interval: 80
            running: bgRoot.matrixRain
            repeat: true
            onTriggered: {
                matrixCanvas.ensureDrops();
                const maxRows = Math.max(20, Math.ceil(matrixCanvas.height / 20));
                for (let i = 0; i < matrixCanvas.drops.length; ++i) {
                    const d = matrixCanvas.drops[i];
                    d.y += d.speed;
                    if (d.y - d.len > maxRows && Math.random() > 0.90) {
                        d.y = -Math.floor(Math.random() * 8);
                    }
                }
                matrixCanvas.requestPaint();
            }
        }

        onPaint: {
            ensureDrops();
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.font = "14px monospace";
            const colW = 26;
            const rowH = 20;
            const ac = bgRoot.accentColor;
            for (let i = 0; i < drops.length; ++i) {
                const d = drops[i];
                const head = Math.floor(d.y);
                for (let k = 0; k < d.len; ++k) {
                    const row = head - k;
                    if (row < 0) continue;
                    const py = row * rowH;
                    if (py > height) continue;
                    const fade = Math.max(0.05, 1.0 - (k / d.len));
                    ctx.fillStyle = k === 0
                        ? Qt.rgba(Math.min(1, ac.r + 0.4), Math.min(1, ac.g + 0.4), Math.min(1, ac.b + 0.4), 0.95)
                        : Qt.rgba(ac.r, ac.g, ac.b, fade * 0.72);
                    const ch = glyphs.charAt((i * 17 + row * 7 + k * 3) % glyphs.length);
                    ctx.fillText(ch, i * colW + 4, py);
                }
            }
        }
    }

    Canvas {
        id: oscCanvas
        visible: bgRoot.oscilloscope
        z: 5
        readonly property bool verticalSeam: bgRoot.isFullSplit
        x: verticalSeam ? (bgRoot.isSplitRight ? (bgRoot.cardX - 16) : (bgRoot.cardX + bgRoot.cardW - 14)) : 0
        y: verticalSeam ? 0 : (bgRoot.height - height - 6)
        width: verticalSeam ? 30 : bgRoot.width
        height: verticalSeam ? bgRoot.height : 42
        property real phase: 0

        Timer {
            interval: 65
            running: bgRoot.oscilloscope
            repeat: true
            onTriggered: {
                oscCanvas.phase += 0.16;
                oscCanvas.requestPaint();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const ac = bgRoot.accentColor;
            ctx.strokeStyle = Qt.rgba(ac.r, ac.g, ac.b, 0.78);
            ctx.lineWidth = 1.5;
            ctx.beginPath();
            if (verticalSeam) {
                const mid = width * 0.5;
                for (let py = 0; py < height; py += 4) {
                    const wave = Math.sin(py * 0.032 + phase) * 5.2 + Math.cos(py * 0.085 - phase * 1.4) * 2.4;
                    if (py === 0) ctx.moveTo(mid + wave, py);
                    else ctx.lineTo(mid + wave, py);
                }
                ctx.stroke();
                ctx.strokeStyle = Qt.rgba(ac.r, ac.g, ac.b, 0.24);
                ctx.lineWidth = 1;
                for (let t = 32; t < height; t += 44) {
                    ctx.beginPath();
                    ctx.moveTo(mid - 7, t);
                    ctx.lineTo(mid - 1, t);
                    ctx.stroke();
                }
            } else {
                const midY = height * 0.5;
                for (let px = 0; px < width; px += 6) {
                    const wave = Math.sin(px * 0.025 + phase) * 6.0 + Math.cos(px * 0.07 - phase * 1.3) * 3.0;
                    if (px === 0) ctx.moveTo(px, midY + wave);
                    else ctx.lineTo(px, midY + wave);
                }
                ctx.stroke();
            }
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: 22
        visible: bgRoot.hudBrackets
        Rectangle { anchors.top: parent.top; anchors.left: parent.left; width: 28; height: 2; color: bgRoot.accentColor; opacity: 0.85 }
        Rectangle { anchors.top: parent.top; anchors.left: parent.left; width: 2; height: 28; color: bgRoot.accentColor; opacity: 0.85 }
        Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 28; height: 2; color: bgRoot.accentColor; opacity: 0.85 }
        Rectangle { anchors.top: parent.top; anchors.right: parent.right; width: 2; height: 28; color: bgRoot.accentColor; opacity: 0.85 }
        Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; width: 28; height: 2; color: bgRoot.accentColor; opacity: 0.85 }
        Rectangle { anchors.bottom: parent.bottom; anchors.left: parent.left; width: 2; height: 28; color: bgRoot.accentColor; opacity: 0.85 }
        Rectangle { anchors.bottom: parent.bottom; anchors.right: parent.right; width: 28; height: 2; color: bgRoot.accentColor; opacity: 0.85 }
        Rectangle { anchors.bottom: parent.bottom; anchors.right: parent.right; width: 2; height: 28; color: bgRoot.accentColor; opacity: 0.85 }
    }
}
