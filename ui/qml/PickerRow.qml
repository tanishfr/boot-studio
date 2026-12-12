import QtQuick
import QtQuick.Controls

SettingRowFrame {
    id: root
    property var choices: [] // strings OR [{id, label}]
    property string currentValue: ""
    signal picked(string value)

    function itemId(entry) {
        return (entry && typeof entry === "object") ? String(entry.id || "") : String(entry || "");
    }
    function itemLabel(entry) {
        return (entry && typeof entry === "object") ? String(entry.label || entry.id || "") : String(entry || "");
    }
    function findIndexById(val) {
        for (let i = 0; i < choices.length; i++) {
            if (itemId(choices[i]) === val) return i;
        }
        return 0;
    }
    function currentLabel() {
        const idx = findIndexById(currentValue);
        if (idx >= 0 && idx < choices.length) return itemLabel(choices[idx]);
        return currentValue;
    }

    ComboBox {
        id: combo
        implicitWidth: Math.round(230 * root.uiScale)
        implicitHeight: 34
        model: root.choices
        currentIndex: root.findIndexById(root.currentValue)

        onActivated: (idx) => {
            if (idx >= 0 && idx < root.choices.length) {
                root.picked(root.itemId(root.choices[idx]));
            }
        }

        contentItem: Text {
            leftPadding: 11
            rightPadding: 28
            text: root.currentLabel()
            color: StudioTheme.textPrimary
            font.pixelSize: Math.round(12.5 * root.uiScale)
            font.weight: Font.Medium
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        indicator: SvgGlyph {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            iconName: "chevron_down"
            size: 14
            color: StudioTheme.textSecondary
        }

        background: Rectangle {
            radius: StudioTheme.isCapsular ? 17 : StudioTheme.radiusControl
            color: combo.hovered ? StudioTheme.bgControlHover : StudioTheme.bgControl
            border.width: (combo.activeFocus || combo.popup.visible || StudioTheme.isLight) ? 1 : 0
            border.color: combo.activeFocus || combo.popup.visible ? StudioTheme.accent : StudioTheme.borderSubtle
        }

        delegate: ItemDelegate {
            required property var modelData
            required property int index
            width: combo.width - 8
            height: 32
            highlighted: combo.highlightedIndex === index

            contentItem: Text {
                text: root.itemLabel(modelData)
                color: highlighted ? StudioTheme.textPrimary : StudioTheme.textSecondary
                font.pixelSize: Math.round(12.5 * root.uiScale)
                font.weight: index === combo.currentIndex ? Font.DemiBold : Font.Normal
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
            background: Rectangle {
                radius: StudioTheme.radiusControl
                color: highlighted ? StudioTheme.accentSoftBg : "transparent"
            }
        }

        popup: Popup {
            y: combo.height + 4
            width: combo.width
            implicitHeight: Math.min(280, contentItem.implicitHeight + 8)
            padding: 4

            contentItem: ListView {
                clip: true
                implicitHeight: contentHeight
                model: combo.popup.visible ? combo.delegateModel : null
                currentIndex: combo.highlightedIndex
                ScrollIndicator.vertical: ScrollIndicator { }
            }

            background: Rectangle {
                radius: StudioTheme.radiusCard
                color: StudioTheme.bgCard
                border.width: 1
                border.color: StudioTheme.borderStrong
            }
        }
    }
}
