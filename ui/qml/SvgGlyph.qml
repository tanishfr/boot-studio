import QtQuick

Item {
    id: root
    property string iconName: ""
    property int size: 18
    property color color: StudioTheme.textPrimary

    visible: iconName.length > 0
    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    function pathFor(name) {
        switch (name) {
        case "login":
            return "M 5 4 H 19 A 2 2 0 0 1 21 6 V 18 A 2 2 0 0 1 19 20 H 5 A 2 2 0 0 1 3 18 V 6 A 2 2 0 0 1 5 4 Z M 12 7.5 A 2.5 2.5 0 1 0 12 12.5 A 2.5 2.5 0 1 0 12 7.5 M 8 16.5 C 9 14.7 10.4 14 12 14 C 13.6 14 15 14.7 16 16.5";
        case "grub":
            return "M 5 4 H 19 A 2 2 0 0 1 21 6 V 18 A 2 2 0 0 1 19 20 H 5 A 2 2 0 0 1 3 18 V 6 A 2 2 0 0 1 5 4 Z M 7 9 H 17 M 7 13 H 13 M 7 17 H 11";
        case "hardware":
            return "M 12 8 A 4 4 0 1 0 12 16 A 4 4 0 1 0 12 8 M 12 2.5 V 5 M 12 19 V 21.5 M 4.9 4.9 L 6.7 6.7 M 17.3 17.3 L 19.1 19.1 M 2.5 12 H 5 M 19 12 H 21.5 M 4.9 19.1 L 6.7 17.3 M 17.3 6.7 L 19.1 4.9";
        case "info":
            return "M 12 3 A 9 9 0 1 0 12 21 A 9 9 0 1 0 12 3 M 12 11 V 16.5 M 12 7.5 V 8";
        case "eye":
            return "M 2.5 12 C 5 7.5 8.5 5.5 12 5.5 C 15.5 5.5 19 7.5 21.5 12 C 19 16.5 15.5 18.5 12 18.5 C 8.5 18.5 5 16.5 2.5 12 Z M 12 9 A 3 3 0 1 0 12 15 A 3 3 0 1 0 12 9";
        case "apply":
            return "M 12 15 V 4 M 7.5 8.5 L 12 4 L 16.5 8.5 M 4 16 V 18.5 A 1.5 1.5 0 0 0 5.5 20 H 18.5 A 1.5 1.5 0 0 0 20 18.5 V 16";
        case "reset":
            return "M 4.5 12 A 7.5 7.5 0 1 0 6.7 6.7 L 4.5 8.8 M 4.5 4.5 V 8.8 H 8.8";
        case "folder":
            return "M 3.5 6.5 A 1.5 1.5 0 0 1 5 5 H 9.2 L 11.2 7 H 19 A 1.5 1.5 0 0 1 20.5 8.5 V 17.5 A 1.5 1.5 0 0 1 19 19 H 5 A 1.5 1.5 0 0 1 3.5 17.5 V 6.5 Z";
        case "search":
            return "M 11 4.5 A 6.5 6.5 0 1 0 11 17.5 A 6.5 6.5 0 1 0 11 4.5 M 16 16 L 20.5 20.5";
        case "grid":
            return "M 4 5 A 1 1 0 0 1 5 4 H 9.5 A 1 1 0 0 1 10.5 5 V 9.5 A 1 1 0 0 1 9.5 10.5 H 5 A 1 1 0 0 1 4 9.5 Z M 13.5 5 A 1 1 0 0 1 14.5 4 H 19 A 1 1 0 0 1 20 5 V 9.5 A 1 1 0 0 1 19 10.5 H 14.5 A 1 1 0 0 1 13.5 9.5 Z M 4 14.5 A 1 1 0 0 1 5 13.5 H 9.5 A 1 1 0 0 1 10.5 14.5 V 19 A 1 1 0 0 1 9.5 20 H 5 A 1 1 0 0 1 4 19 Z M 13.5 14.5 A 1 1 0 0 1 14.5 13.5 H 19 A 1 1 0 0 1 20 14.5 V 19 A 1 1 0 0 1 19 20 H 14.5 A 1 1 0 0 1 13.5 19 Z";
        case "check":
            return "M 5.5 12.5 L 10 17 L 18.5 7.5";
        case "sliders":
            return "M 4 7 H 11 M 16 7 H 20 M 4 12 H 7 M 12 12 H 20 M 4 17 H 13 M 18 17 H 20";
        case "palette":
            return "M 12 3.5 A 8.5 8.5 0 1 0 12 20.5 H 13.5 A 2 2 0 0 0 15.5 18.5 A 1.8 1.8 0 0 1 17.3 16.7 H 19 A 2.5 2.5 0 0 0 20.5 12 A 8.5 8.5 0 0 0 12 3.5 Z";
        case "layout":
            return "M 4 5 H 20 V 19 H 4 Z M 10 5 V 19 M 10 11 H 20";
        case "clock":
            return "M 12 3.5 A 8.5 8.5 0 1 0 12 20.5 A 8.5 8.5 0 1 0 12 3.5 M 12 7.5 V 12.5 L 15.5 14.5";
        case "monitor":
            return "M 4 5 H 20 A 1 1 0 0 1 21 6 V 15 A 1 1 0 0 1 20 16 H 4 A 1 1 0 0 1 3 15 V 6 A 1 1 0 0 1 4 5 Z M 12 16 V 19.5 M 8 19.5 H 16";
        case "type":
            return "M 5 6 H 19 M 12 6 V 18 M 9 18 H 15";
        case "copy":
            return "M 9 9 H 19 V 19 H 9 Z M 5 15 H 4 V 5 H 14 V 6";
        case "trash":
            return "M 5 7 H 19 M 9 4.5 H 15 M 7 7 V 19 H 17 V 7 M 10 10.5 V 15.5 M 14 10.5 V 15.5";
        case "warning":
            return "M 12 4 L 21 19.5 H 3 Z M 12 10 V 14 M 12 16.5 V 17";
        case "terminal":
            return "M 4 5 H 20 V 19 H 4 Z M 7.5 10 L 10.5 12.5 L 7.5 15 M 12.5 15 H 16.5";
        case "shield":
            return "M 12 3.5 L 19 6.5 V 12 C 19 16.2 16 19.2 12 20.5 C 8 19.2 5 16.2 5 12 V 6.5 Z";
        case "chevron_down":
            return "M 6.5 9.5 L 12 15 L 17.5 9.5";
        case "chevron_right":
            return "M 9.5 6.5 L 15 12 L 9.5 17.5";
        case "close":
            return "M 6.5 6.5 L 17.5 17.5 M 17.5 6.5 L 6.5 17.5";
        case "plus":
            return "M 12 6 V 18 M 6 12 H 18";
        case "minus":
            return "M 6 12 H 18";
        case "sun":
            return "M 12 8 A 4 4 0 1 0 12 16 A 4 4 0 1 0 12 8 M 12 3 V 5 M 12 19 V 21 M 3 12 H 5 M 19 12 H 21 M 5.6 5.6 L 7.1 7.1 M 16.9 16.9 L 18.4 18.4 M 18.4 5.6 L 16.9 7.1 M 7.1 16.9 L 5.6 18.4";
        case "moon":
            return "M 19.5 13 A 7.5 7.5 0 1 1 11 4.5 A 6 6 0 0 0 19.5 13 Z";
        case "upload":
            return "M 12 16 V 4.5 M 7.5 9 L 12 4.5 L 16.5 9 M 4.5 17.5 V 19 H 19.5 V 17.5";
        case "download":
            return "M 12 4.5 V 15.5 M 7.5 11 L 12 15.5 L 16.5 11 M 4.5 17.5 V 19 H 19.5 V 17.5";
        default:
            return "";
        }
    }

    readonly property string _strokeRgb: "rgb(" + Math.round(root.color.r * 255) + "," + Math.round(root.color.g * 255) + "," + Math.round(root.color.b * 255) + ")"
    readonly property string _pathData: root.pathFor(root.iconName)

    Image {
        visible: root._pathData.length > 0
        anchors.fill: parent
        sourceSize.width: Math.max(24, root.size * 2)
        sourceSize.height: Math.max(24, root.size * 2)
        smooth: true
        antialiasing: true
        cache: false
        source: root._pathData.length > 0
                ? ("data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='" + root._strokeRgb + "' stroke-opacity='" + root.color.a.toFixed(3) + "' stroke-width='1.85' stroke-linecap='round' stroke-linejoin='round'><path d='" + root._pathData + "'/></svg>")
                : ""
    }
}
