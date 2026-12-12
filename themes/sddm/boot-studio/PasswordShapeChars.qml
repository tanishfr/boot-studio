pragma ComponentBehavior: Bound
import QtQuick
import "shapes"
import "shapes/material-shapes.js" as MaterialShapes

Flickable {
    id: root
    required property int length
    property int selectionStart: 0
    property int selectionEnd: 0
    property int cursorPosition: 0
    property bool inputFocused: false

    property color color: "#f5f8fd"
    property color highlightColor: "#9cc4ff"
    property color caretColor: color
    property color selectedTextColor: "#0a1019"
    property color selectionColor: Qt.rgba(0.62, 0.78, 1.0, 0.45)

    property int charSize: 21
    property int shapeSize: 14

    clip: true
    interactive: false
    contentWidth: Math.max(width, shapesRow.implicitWidth + 6)
    contentHeight: height
    contentX: Math.max(0, (caret.x + 12) - width)

    Behavior on contentX {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    function syncModel() {
        while (charsModel.count < root.length) {
            charsModel.append({ slotIdx: charsModel.count });
        }
        while (charsModel.count > root.length) {
            charsModel.remove(charsModel.count - 1);
        }
    }

    function shapeForIndex(idx) {
        switch (idx % 7) {
            case 0: return MaterialShapes.getClover4Leaf();
            case 1: return MaterialShapes.getArrow();
            case 2: return MaterialShapes.getPill();
            case 3: return MaterialShapes.getSoftBurst();
            case 4: return MaterialShapes.getDiamond();
            case 5: return MaterialShapes.getClamShell();
            case 6: return MaterialShapes.getPentagon();
            default: return MaterialShapes.getClover4Leaf();
        }
    }

    Component.onCompleted: syncModel()
    onLengthChanged: syncModel()

    ListModel {
        id: charsModel
    }

    Rectangle {
        id: caret
        visible: root.inputFocused
        x: 2 + root.cursorPosition * root.charSize
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: 18
        radius: 1
        color: root.caretColor
        opacity: 1.0

        Behavior on x {
            NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
        }

        SequentialAnimation on opacity {
            running: root.inputFocused
            loops: Animation.Infinite
            NumberAnimation { to: 1.0; duration: 480 }
            NumberAnimation { to: 0.15; duration: 480 }
        }
    }

    Row {
        id: shapesRow
        anchors {
            left: parent.left
            leftMargin: 3
            verticalCenter: parent.verticalCenter
        }
        spacing: 0

        Repeater {
            model: charsModel
            delegate: Item {
                id: charItem
                required property int index
                width: root.charSize
                height: root.charSize + 4

                readonly property bool selected: index >= root.selectionStart && index < root.selectionEnd
                property color animatedColor: root.highlightColor

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: 6
                    color: charItem.selected ? root.selectionColor : "transparent"
                }

                ShapeCanvas {
                    id: canvas
                    anchors.centerIn: parent
                    width: root.shapeSize
                    height: root.shapeSize
                    polygonIsNormalized: true
                    roundedPolygon: root.shapeForIndex(charItem.index)
                    color: charItem.selected ? root.selectedTextColor : charItem.animatedColor
                    opacity: 0.0
                    scale: 0.35

                    Component.onCompleted: {
                        appearAnim.start();
                    }

                    ParallelAnimation {
                        id: appearAnim
                        NumberAnimation {
                            target: canvas
                            property: "opacity"
                            to: 1.0
                            duration: 75
                            easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            target: canvas
                            property: "scale"
                            to: 1.0
                            duration: 220
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.4
                        }
                        ColorAnimation {
                            target: charItem
                            property: "animatedColor"
                            from: root.highlightColor
                            to: root.color
                            duration: 780
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
    }
}
