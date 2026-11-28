import QtQuick
import qs.config

// A soft fade over the bottom (and top) edge of a scrolling list, shown only while there is
// more to scroll that way, so cut-off rows read as "scroll for more" instead of "clipped".
// Use inside the view: `ScrollFade { parent: myView; flickable: myView }` (parent = the view
// itself, not its contentItem, so it stays put while the content scrolls).
Item {
    id: f
    required property Flickable flickable
    property color tint: Atelier.surface
    property int size: 36

    anchors.fill: parent
    z: 5
    enabled: false

    readonly property bool moreBelow: flickable.contentHeight > flickable.height + 1
        && flickable.contentY + flickable.height < flickable.contentHeight + flickable.originY - 1
    readonly property bool moreAbove: flickable.contentY > flickable.originY + 1

    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: f.size
        opacity: f.moreAbove ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Atelier.durFast } }
        gradient: Gradient {
            GradientStop { position: 0; color: f.tint }
            GradientStop { position: 1; color: Qt.alpha(f.tint, 0) }
        }
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: f.size
        opacity: f.moreBelow ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Atelier.durFast } }
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(f.tint, 0) }
            GradientStop { position: 1; color: f.tint }
        }
    }
}
