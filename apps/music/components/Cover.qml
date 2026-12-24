import QtQuick
import Quickshell.Widgets
import qs.config

// Album art with smooth rounded corners, kept cheap so a page of covers stays light:
//  - decoded at the size it is shown (× the screen scale), no mipmaps;
//  - rounded by a ClippingRectangle (a shader clip, no offscreen buffer per cover; the shell's
//    MultiEffect mask cost ~0.5 MB each). A Shape with the image as its fill (ShapePath.fillItem)
//    was used before, but at a fractional screen scale (the phone's 1.25) it drew the texture
//    too small and smeared its last rows and columns across the rest of the cover;
//  - wide video thumbnails are centred and cropped to the square instead of stretched.
// A tile + glyph shows until the image has loaded.
Item {
    id: ri
    property alias source: img.source
    property real radius: Atelier.radiusMd
    property string placeholder: "󰎆"
    property color tile: Atelier.containerHigh
    property int decode: 0                       // unused (kept for callers); size comes from the item
    readonly property bool ready: img.status === Image.Ready
    readonly property real dpr: Screen.devicePixelRatio || 1

    Rectangle {
        anchors.fill: parent
        radius: ri.radius
        color: ri.tile
        visible: !ri.ready
        Text {
            anchors.centerIn: parent
            text: ri.placeholder
            font.family: Atelier.font
            font.pixelSize: Math.round(ri.height * 0.36)
            color: Atelier.subtext
        }
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: ri.radius
        color: "transparent"
        opacity: ri.ready ? 1 : 0
        Behavior on opacity { Anim { type: "slowEffects" } }
        // a centred "crop" box: wide video thumbnails are cut to the square, not stretched
        Image {
            id: img
            readonly property real aspect: implicitHeight > 0 ? implicitWidth / implicitHeight : 1
            width: aspect >= 1 ? ri.height * aspect : ri.width
            height: aspect >= 1 ? ri.height : ri.width / aspect
            x: (ri.width - width) / 2
            y: (ri.height - height) / 2
            fillMode: Image.Stretch
            asynchronous: true
            smooth: true
            mipmap: false
            // decode only as many pixels as are shown (shortest side = the cover's side)
            sourceSize.height: Math.ceil(Math.max(ri.width, ri.height) * ri.dpr)
        }
    }
}
