import QtQuick
import qs.components
import qs.config

// Text field row; `committed` fires on Enter or when focus leaves the field.
SettingRow {
    id: root

    property string text: ""
    property string placeholder: ""
    property int fieldWidth: 240
    property bool secret: false            // API keys etc.: masked until the eye is clicked
    property bool revealed: false
    signal committed(string text)

    Rectangle {
        implicitWidth: root.fieldWidth
        implicitHeight: 34
        radius: Atelier.radiusLg
        color: Atelier.containerHigh
        border.width: 1
        border.color: input.activeFocus ? Qt.alpha(Atelier.accent, 0.6) : Atelier.outline
        Behavior on border.color { CAnim {} }

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: root.secret ? 38 : 14
            echoMode: root.secret && !root.revealed && !activeFocus ? TextInput.Password : TextInput.Normal
            passwordCharacter: "•"
            verticalAlignment: Text.AlignVCenter
            font.family: Atelier.fontUi
            font.pixelSize: Atelier.fsMd
            color: Atelier.text
            clip: true
            selectByMouse: true
            activeFocusOnTab: true
            Accessible.name: root.label.trim()
            text: root.text
            onEditingFinished: if (text !== root.text) root.committed(text)
            // follow outside changes unless the user is typing
            Connections { target: root; function onTextChanged() { if (!input.activeFocus) input.text = root.text; } }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !input.text && !input.activeFocus
                text: root.placeholder
                font.family: Atelier.fontUi
                font.pixelSize: Atelier.fsMd
                color: Atelier.subtext
            }
        }
        // show / hide for secret fields
        Text {
            visible: root.secret
            anchors.right: parent.right; anchors.rightMargin: Atelier.space3
            anchors.verticalCenter: parent.verticalCenter
            text: root.revealed ? "󰈉" : "󰈈"
            font.family: Atelier.font; font.pixelSize: Atelier.iconSm
            color: eyeMa.containsMouse ? Atelier.text : Atelier.subtext
            MouseArea { id: eyeMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: root.revealed = !root.revealed }
        }
    }
}
