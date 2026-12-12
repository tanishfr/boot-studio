import QtQuick
import QtQuick.Shapes

Item {
    id: iconItem
    property string name: ""
    property real size: 16
    property color color: "#ffffff"
    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    function pathFor(iconName) {
        switch (iconName) {
        case "keyboard_capslock":
            return "M 9 15 V 11 H 5.5 L 12 4.5 L 18.5 11 H 15 V 15 Z M 7.5 19 H 16.5";
        case "language":
            return "M 12 3.5 A 8.5 8.5 0 1 0 12 20.5 A 8.5 8.5 0 1 0 12 3.5 M 3.7 12 H 20.3 M 12 3.5 A 3.8 8.5 0 0 1 12 20.5 A 3.8 8.5 0 0 1 12 3.5";
        case "chevron_left":
            return "M 14.5 6.5 L 9 12 L 14.5 17.5";
        case "chevron_right":
            return "M 9.5 6.5 L 15 12 L 9.5 17.5";
        case "visibility":
            return "M 2.5 12 C 5 7.5 8.5 5.5 12 5.5 C 15.5 5.5 19 7.5 21.5 12 C 19 16.5 15.5 18.5 12 18.5 C 8.5 18.5 5 16.5 2.5 12 Z M 12 9 A 3 3 0 1 0 12 15 A 3 3 0 1 0 12 9";
        case "visibility_off":
            return "M 2.5 12 C 5 7.5 8.5 5.5 12 5.5 C 15.5 5.5 19 7.5 21.5 12 C 19 16.5 15.5 18.5 12 18.5 C 8.5 18.5 5 16.5 2.5 12 Z M 12 9.2 A 2.8 2.8 0 1 0 12 14.8 A 2.8 2.8 0 1 0 12 9.2 M 4.5 4.5 L 19.5 19.5";
        case "hourglass_top":
            return "M 7 4.5 H 17 M 7 19.5 H 17 M 8 4.5 V 7.5 C 8 9.8 10.5 11.2 12 12 C 13.5 11.2 16 9.8 16 7.5 V 4.5 M 8 19.5 V 16.5 C 8 14.2 10.5 12.8 12 12 C 13.5 12.8 16 14.2 16 16.5 V 19.5";
        case "arrow_forward":
            return "M 5 12 H 19 M 13 6 L 19 12 L 13 18";
        case "check":
            return "M 5.5 12.5 L 10 17 L 18.5 7.5";
        case "bedtime":
            return "M 20 13 A 8 8 0 1 1 11.5 4 A 6.4 6.4 0 0 0 20 13 Z";
        case "restart_alt":
            return "M 19.5 12 A 7.5 7.5 0 1 1 17.3 6.7 L 19.5 8.8 M 19.5 4.5 V 8.8 H 15.2";
        case "power_settings_new":
            return "M 17.3 6.7 A 7.5 7.5 0 1 1 6.7 6.7 M 12 4 V 11.5";
        case "desktop_windows":
            return "M 4.5 5.5 H 19.5 A 1.5 1.5 0 0 1 21 7 V 15.5 A 1.5 1.5 0 0 1 19.5 17 H 4.5 A 1.5 1.5 0 0 1 3 15.5 V 7 A 1.5 1.5 0 0 1 4.5 5.5 Z M 12 17 V 20.5 M 8.5 20.5 H 15.5";
        case "expand_more":
            return "M 6.5 9.5 L 12 15 L 17.5 9.5";
        case "expand_less":
            return "M 6.5 14.5 L 12 9 L 17.5 14.5";
        case "person":
            return "M 12 11.5 A 3.5 3.5 0 1 0 12 4.5 A 3.5 3.5 0 1 0 12 11.5 M 5.5 19.5 C 6.6 16.2 9 14.5 12 14.5 C 15 14.5 17.4 16.2 18.5 19.5";
        default:
            return "";
        }
    }

    Shape {
        width: 24
        height: 24
        antialiasing: true
        smooth: true
        layer.enabled: true
        layer.samples: 4
        transform: Scale {
            xScale: iconItem.size / 24.0
            yScale: iconItem.size / 24.0
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: iconItem.color
            strokeWidth: 1.9
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: iconItem.pathFor(iconItem.name)
            }
        }
    }
}
