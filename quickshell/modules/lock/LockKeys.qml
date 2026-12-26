import QtQuick
import qs.components
import qs.config

// Touch keyboard for the lock screen (Settings → lock.touchKeys; on for the phone). Layer-shell
// keyboards can't show above a session lock, so a touch-only device needs its own: a keyboard
// button at the bottom, and a compact keyboard sliding up with its own password dots and message,
// so it works over every lock style. Typing goes to lockRoot.buffer like the hardware keyboard.
Item {
    id: root

    required property var lockRoot
    property bool open: true             // up as soon as the lock shows: unlocking is all there is to do
    property bool shifted: false
    property bool symbols: false

    anchors.fill: parent
    visible: Settings.lock.touchKeys === true
    Connections {
        target: root.lockRoot
        function onActiveChanged() { if (root.lockRoot.active) { root.open = true; root.shifted = false; root.symbols = false; } }
    }

    readonly property var letters: [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
        ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
        ["z", "x", "c", "v", "b", "n", "m"]
    ]
    readonly property var syms: [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["@", "#", "$", "%", "&", "*", "-", "+", "(", ")"],
        ["!", "\"", "'", ":", ";", "/", "?", "_", "="],
        [".", ",", "~", "`", "|", "\\", "^"]
    ]

    function type(ch) {
        const r = lockRoot;
        if (r.unlocking || r.checking) return;
        r.authMode = true;
        r.message = "";
        r.buffer += (shifted && !symbols) ? ch.toUpperCase() : ch;
        if (shifted) shifted = false;
    }
    function back() { lockRoot.authMode = true; lockRoot.buffer = lockRoot.buffer.slice(0, -1); }
    function enter() { lockRoot.authMode = true; lockRoot.submit(); }

    // the keyboard button (while the keyboard is down)
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        width: 56; height: 40; radius: 20
        opacity: root.open ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { Anim { type: "effects" } }
        color: Qt.alpha(Atelier.base, 0.72)
        border.width: 1; border.color: Atelier.outline
        Text { anchors.centerIn: parent; text: "󰌌"; font.family: Atelier.font; font.pixelSize: 22; color: Atelier.text }
        MouseArea { anchors.fill: parent; onClicked: root.open = true }
    }

    // the keyboard
    Rectangle {
        id: panel
        readonly property real keyH: 44
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - 24, 720)
        height: col.implicitHeight + 24
        y: root.open ? parent.height - height - 10 : parent.height + 10
        Behavior on y { Anim {} }
        radius: Atelier.radiusLg + 6
        color: Qt.alpha(Atelier.base, 0.94)
        border.width: 1; border.color: Atelier.outline

        Column {
            id: col
            x: 12; y: 12
            width: parent.width - 24
            spacing: 6

            // password dots / message, and hide
            Item {
                width: parent.width; height: 28
                Row {
                    anchors.centerIn: parent
                    spacing: 7
                    visible: !root.lockRoot.message
                    Repeater {
                        model: Math.min(root.lockRoot.buffer.length, 24)
                        Rectangle { width: 9; height: 9; radius: 4.5; color: Atelier.accent }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: !!root.lockRoot.message || root.lockRoot.buffer.length === 0
                    text: root.lockRoot.message || (root.lockRoot.checking ? "Checking…" : "Type your password")
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
                    color: root.lockRoot.message ? Atelier.red : Atelier.subtext
                }
                Text {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    text: "󰅀"; font.family: Atelier.font; font.pixelSize: 18; color: Atelier.subtext
                    MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: root.open = false }
                }
            }

            Repeater {
                model: root.symbols ? root.syms : root.letters
                Row {
                    id: keyRow
                    required property var modelData
                    required property int index
                    readonly property real keyW: (col.width - 9 * 6) / 10
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 6
                    // last row: shift on the left, backspace on the right
                    Loader {
                        active: keyRow.index === 3
                        visible: active
                        sourceComponent: WideKey {
                            width: keyRow.keyW * 1.5
                            label: root.symbols ? "" : (root.shifted ? "󰘲" : "󰘶")
                            tint: root.shifted ? Atelier.accent : Atelier.text
                            onTap: root.shifted = !root.shifted
                        }
                    }
                    Repeater {
                        model: keyRow.modelData
                        Rectangle {
                            required property string modelData
                            width: keyRow.keyW; height: panel.keyH; radius: Atelier.radiusLg
                            color: km.pressed ? Atelier.containerHigh : Atelier.container
                            Text {
                                anchors.centerIn: parent
                                text: root.shifted && !root.symbols ? modelData.toUpperCase() : modelData
                                font.family: Atelier.font; font.pixelSize: 17; color: Atelier.text
                            }
                            MouseArea { id: km; anchors.fill: parent; onPressed: root.type(modelData) }
                        }
                    }
                    Loader {
                        active: keyRow.index === 3
                        visible: active
                        sourceComponent: WideKey { width: keyRow.keyW * 1.5; label: "󰭜"; onTap: root.back() }
                    }
                }
            }
            Row {
                readonly property real keyW: (col.width - 9 * 6) / 10
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                WideKey { width: parent.keyW * 2; label: root.symbols ? "abc" : "?123"; small: true; onTap: { root.symbols = !root.symbols; root.shifted = false; } }
                WideKey { width: parent.keyW * 5 + 24; label: "space"; small: true; onTap: root.type(" ") }
                WideKey {
                    width: parent.keyW * 3 + 12
                    label: root.lockRoot.checking ? "Checking…" : "Unlock"; small: true
                    fill: Atelier.accent; tint: Atelier.selectedInk
                    onTap: root.enter()
                }
            }
        }
    }

    component WideKey: Rectangle {
        id: wk
        property string label
        property bool small: false
        property color tint: Atelier.text
        property color fill: Atelier.containerHigh
        signal tap()
        height: panel.keyH; radius: Atelier.radiusLg
        color: wm.pressed ? Qt.darker(fill, 1.25) : fill
        Text {
            anchors.centerIn: parent
            text: wk.label
            font.family: wk.small ? Atelier.fontUi : Atelier.font
            font.pixelSize: wk.small ? Atelier.fsLg : 20
            font.weight: wk.small ? Atelier.wStrong : Font.Normal
            color: wk.tint
        }
        MouseArea { id: wm; anchors.fill: parent; onClicked: wk.tap() }
    }
}
