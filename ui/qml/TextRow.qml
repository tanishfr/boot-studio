import QtQuick
import QtQuick.Controls

SettingRowFrame {
    id: root
    property string value: ""
    property string placeholder: ""
    signal edited(string newValue)

    TextField {
        id: field
        implicitWidth: Math.round(240 * root.uiScale)
        implicitHeight: 34
        text: root.value
        placeholderText: root.placeholder
        placeholderTextColor: StudioTheme.textMuted
        color: StudioTheme.textPrimary
        selectionColor: StudioTheme.accent
        selectedTextColor: StudioTheme.accentTextOn
        font.pixelSize: Math.round(12.5 * root.uiScale)
        leftPadding: 11
        rightPadding: 11

        Binding {
            when: !field.activeFocus
            target: field
            property: "text"
            value: root.value
        }

        onTextEdited: root.edited(text)
        onEditingFinished: root.edited(text)

        background: Rectangle {
            radius: StudioTheme.isCapsular ? 17 : StudioTheme.radiusControl
            color: StudioTheme.bgControl
            border.width: (field.activeFocus || StudioTheme.isLight) ? 1 : 0
            border.color: field.activeFocus ? StudioTheme.accent : StudioTheme.borderSubtle
        }
    }
}
