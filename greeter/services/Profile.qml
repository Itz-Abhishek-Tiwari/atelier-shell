pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Login-screen stand-in: the avatar of the person picked on the login screen
// (faces/<user> in the data folder, else AccountsService's icon).
Singleton {
    id: root
    property string faceUrl: ""
    readonly property string user: GreeterData.user
    onUserChanged: lookUp()
    // this singleton is created the first time something shows the avatar, which is after the
    // user was already picked: onUserChanged never fires then, so look once at start too
    Component.onCompleted: lookUp()
    // The command is built here, not bound: from onUserChanged a binding on `user` may not have
    // updated yet, and the probe ran with an empty name (so it never found the picture).
    function lookUp() {
        if (!user) { faceUrl = ""; return; }
        probe.running = false;
        probe.command = ["sh", "-c", 'for f in "$1/faces/$2" "/var/lib/AccountsService/icons/$2"; do [ -f "$f" ] && [ -r "$f" ] && { echo "$f"; exit; }; done', "sh",
                         GreeterData.dataDir, user];
        probe.running = true;
    }
    Process {
        id: probe
        stdout: StdioCollector { onStreamFinished: root.faceUrl = text.trim() ? "file://" + text.trim() : "" }
    }
}
