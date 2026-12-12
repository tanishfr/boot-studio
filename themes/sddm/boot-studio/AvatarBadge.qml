import QtQuick
import QtQuick.Effects

Item {
    id: badge
    property int avatarSize: 54
    property string sourceUrl: ""
    property string initialChar: "U"
    property string fontMain: "Readex Pro"
    property color accentColor: "#98c4ff"
    property color fgColor: "#f4f7fc"
    property color ringColor: accentColor
    property int ringWidth: 2
    property int initialPixelSize: 22

    width: avatarSize
    height: avatarSize
    implicitWidth: avatarSize
    implicitHeight: avatarSize

    AnimatedImage {
        id: img
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        smooth: true
        playing: true
        visible: false
        source: badge.sourceUrl
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        visible: img.status !== Image.Ready
        color: Qt.rgba(badge.accentColor.r, badge.accentColor.g, badge.accentColor.b, 0.20)
        Text {
            anchors.centerIn: parent
            font.family: badge.fontMain
            font.pixelSize: badge.initialPixelSize
            font.weight: Font.DemiBold
            color: badge.fgColor
            text: badge.initialChar
        }
    }

    Item {
        id: circleMask
        width: badge.avatarSize
        height: badge.avatarSize
        visible: false
        layer.enabled: true
        layer.smooth: true
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "#ffffff"
        }
    }

    MultiEffect {
        anchors.fill: parent
        visible: img.status === Image.Ready
        source: img
        maskEnabled: true
        maskSource: circleMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: badge.ringWidth
        border.color: badge.ringColor
    }
}
