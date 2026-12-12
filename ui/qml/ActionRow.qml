import QtQuick

SettingRowFrame {
    id: root
    property string buttonLabel: "Action"
    property string buttonIcon: ""
    property string secondaryLabel: ""
    property string secondaryIcon: ""
    signal primaryClicked()
    signal secondaryClicked()

    Row {
        spacing: 8

        PillButton {
            visible: root.secondaryLabel.length > 0
            label: root.secondaryLabel
            iconName: root.secondaryIcon
            subtle: true
            uiScale: root.uiScale
            onClicked: root.secondaryClicked()
        }

        PillButton {
            label: root.buttonLabel
            iconName: root.buttonIcon
            uiScale: root.uiScale
            onClicked: root.primaryClicked()
        }
    }
}
