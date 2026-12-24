import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services
import "camera"

// Camera drawer (Super+Shift+C, IPC `camera`): grows out of the top edge, under the webcam.
// Phone-camera layout: the picture fills the drawer, controls float over it on soft fades.
//   top     Laptop / iPhone switch · format badge / REC timer · adjust, timer, grid, mirror, help
//   bottom  gallery · zoom pills · PHOTO / VIDEO · shutter · switch camera
//   Keys: Space/Enter shutter · Tab mode · I iPhone/laptop · A gallery · +/- zoom · 0 reset zoom
//         B brightness & quality · T timer · G grid · M mirror · O folder · ? shortcuts · Esc
// The camera lives in a Loader that's only active while the drawer is visible (webcam light off
// when closed, and while the gallery is open). iPhone: services/PhoneCam.qml → "iPhone Camera
// (Atelier)" (/dev/video11). Zoom is digital: the preview scales, and a photo is cropped to match
// afterwards (scripts/camera-gallery.sh zoom); video is never zoomed, so zoom is photo-only.
// Brightness / resolution apply to the laptop camera (v4l2 controls); the iPhone's are in DroidCam.
// Photos/videos go to ~/Pictures/Camera; a photo is also copied to the clipboard.
Item {
    id: camRoot
    readonly property var _cameraOverlayP: camRoot    // handed to the files in camera/
    // reached by the files in camera/; `win` sits inside the Loader's Component, which the
    // root can't see, so win sets this itself when it is created
    property var camWin: null
    visible: false
    anchors.fill: parent    // fills the shared DrawerHost window

    property bool isLight: Atelier.isLight
    property bool animActive: false
    signal closedSignal()

    readonly property string dir: (Quickshell.env("XDG_PICTURES_DIR") || (Quickshell.env("HOME") + "/Pictures")) + "/Camera"
    readonly property string helper: Quickshell.shellDir + "/scripts/camera-gallery.sh"
    property string lastShot: ""            // newest photo/video path (kept across openings)
    property bool lastIsVideo: false
    property double shotStamp: 0            // bumps image caches when a file is rewritten (zoom crop)
    property bool grid: false               // rule-of-thirds overlay (kept across openings)
    property int laptopWidth: 0             // chosen laptop resolution width, 0 = best
    property bool gallery: false            // gallery view instead of the camera

    property double openedAt: 0
    function fresh() { return Date.now() - openedAt < 350; }
    function toggle() { if (visible && animActive) close(); else open(); }
    function open() {
        openedAt = Date.now();
        gallery = false;
        visible = true;
        animActive = true;
    }
    // straight to the gallery (IPC `camera gallery`); the camera never starts
    function showGallery() {
        gallery = true;
        if (cam.item) cam.item.loadShots();
    }
    function close() {
        PhoneCam.release("drawer");          // stop the iPhone stream if this drawer started it
        if (cam.item && cam.item.recording) cam.item.stopRecording();
        animActive = false;
        closeTimer.restart();
        closedSignal();
    }

    // the device's own camera through a helper (Settings.phone.ownCamera; the phone): runs while the drawer
    // shows the camera, and the camera part is rebuilt once frames flow, so Qt sees the new device
    readonly property string ownCamera: Settings.phone.ownCamera.replace(/^~\//, Quickshell.env("HOME") + "/")
    property bool ownReady: false
    // which of the device's cameras the helper feeds ("front" | "back", passed as its argument); kept
    // across openings. Switching stops the helper for a moment and starts it again with the other one
    property string ownFacing: "front"
    property bool ownSwitching: false
    Timer { id: ownSwitchTimer; interval: 300; onTriggered: camRoot.ownSwitching = false }
    function switchOwn() {
        if (ownCamera === "" || ownSwitching || (cam.item && cam.item.recording)) return;
        ownFacing = ownFacing === "front" ? "back" : "front";
        if (cam.item) cam.item.zoom = 1;
        ownReady = false;
        ownSwitching = true;
        ownSwitchTimer.restart();
    }
    property string ownError: ""
    Process {
        id: ownCam
        running: camRoot.ownCamera !== "" && camRoot.visible && !camRoot.gallery && camRoot.ownError === ""
                 && !camRoot.ownSwitching
        command: [camRoot.ownCamera, camRoot.ownFacing]
        stderr: StdioCollector { id: ownErr }
        onRunningChanged: if (running) camRoot.ownReady = false
        onExited: (code) => {
            camRoot.ownReady = false;
            if (camRoot.visible && !camRoot.gallery && !camRoot.ownSwitching)
                camRoot.ownError = (ownErr.text.trim().split("\n").pop() || "The camera stopped (" + code + ")");
        }
    }
    Process {
        id: ownCheck
        command: [camRoot.ownCamera, "--ready"]
        onExited: (code) => { if (code === 0 && ownCam.running) { camRoot.ownReady = true; camRoot.rebuild(); } }
    }
    Timer { interval: 400; repeat: true; running: ownCam.running && !camRoot.ownReady
        onTriggered: if (!ownCheck.running) ownCheck.running = true }

    // rebuild the camera part when the iPhone goes live/stops, so the new device is picked up
    property bool rebuilding: false
    property int rebuildTries: 0
    Connections {
        target: PhoneCam
        function onLiveChanged() { camRoot.rebuildTries = 0; if (camRoot.visible && !camRoot.gallery) camRoot.rebuild(); }
    }
    Timer { id: rebuildTimer; interval: 900; onTriggered: camRoot.rebuilding = false }
    function rebuild() { rebuilding = true; rebuildTimer.restart(); }
    Timer { id: closeTimer; interval: Atelier.durClose + 40; onTriggered: if (!camRoot.animActive) camRoot.visible = false }

    // click outside closes
    MouseArea { anchors.fill: parent; onClicked: camRoot.close() }

    EdgeDrawer {
        id: drawer
        edge: "top"
        open: camRoot.animActive
        bodyWidth: Math.min(camRoot.width - 160, 960)
        bodyHeight: Math.min(camRoot.height - 120, Math.round((bodyWidth - 16) * 9 / 16) + 16)

        MouseArea { anchors.fill: parent }      // clicks inside stay inside

        Loader {
            id: cam
            anchors.fill: parent
            anchors.margins: Atelier.space2
            active: camRoot.visible && !camRoot.rebuilding
            focus: true
            sourceComponent: Component {
                Item {
                    id: win
                    Component.onDestruction: if (camRoot.camWin === win) camRoot.camWin = null
                    readonly property var _devices: devices
                    readonly property var _camera: camera
                    readonly property var _recorder: recorder
                    readonly property var _topBar: topBar
                    readonly property var _camRoot: camRoot
                    readonly property var _win: win
                    function stopRecording() { recorder.stop(); }

                    // ── state ──
                    property string mode: "photo"          // photo | video
                    property int timer: 0                  // 0 | 3 | 10 s
                    property string source: Settings.phone.webcam && PhoneCam.live ? "iphone" : "laptop"
                    // selfie cams mirrored; the iPhone's back camera and the phone's own back camera not
                    property bool mirror: camRoot.ownCamera !== "" ? camRoot.ownFacing === "front" : source !== "iphone"
                    property int countdown: 0
                    property string status: ""
                    property bool statusBad: false
                    // the viewfinder sits on live video, so its colours are fixed, never themed
                    readonly property color vfBlack: "#0b0b0f"      // empty viewfinder
                    readonly property color inkOnLight: "#141414"   // text on the white (selected) chips
                    property bool showHelp: false
                    property bool showAdjust: false
                    property string camError: ""           // laptop camera failed (busy in another app, …)
                    property bool slow: false              // laptop camera hasn't started after a while
                    property real zoom: 1
                    property real pinchBase: 1
                    readonly property bool canZoom: mode === "photo" && !recording
                    readonly property bool recording: recorder.recorderState === MediaRecorder.RecordingState

                    // modprobe may leave quotes, and card_label can't hold spaces, so the labels are
                    // "iPhone_Camera" / "iPhone_Camera_Atelier": compare as "iPhone Camera [Atelier]"
                    function clean(d) { return d.description.replace(/["()]/g, "").replace(/_/g, " ").replace(/\s+/g, " ").trim(); }
                    readonly property var phoneDev: devices.videoInputs.find(d => clean(d) === PhoneCam.deviceName + " Atelier")
                                                  || devices.videoInputs.find(d => clean(d) === PhoneCam.deviceName)
                    readonly property var laptopDev: devices.videoInputs.find(d => !clean(d).startsWith(PhoneCam.deviceName)) || devices.defaultVideoInput
                    readonly property var activeDev: source === "iphone" ? phoneDev : laptopDev
                    readonly property bool showing: camera.active && (source === "laptop" || PhoneCam.live) && !camRoot.gallery
                    // the iPhone is live but its video never showed up in Qt, even after rebuilding
                    readonly property bool stuck: source === "iphone" && PhoneCam.live && camRoot.rebuildTries > 4 && !showing
                    onShowingChanged: if (showing) { slow = false; camError = ""; }

                    function setZoom(z) {
                        if (!canZoom) return;
                        zoom = Math.max(1, Math.min(4, Math.round(z * 100) / 100));
                    }
                    onModeChanged: if (mode === "video") zoom = 1

                    function pickSource(s) {
                        if (recording || s === source || (s === "iphone" && !Settings.phone.webcam)) return;
                        source = s;
                        mirror = s === "laptop";
                        zoom = 1;
                        showAdjust = false;
                        if (s === "iphone" && !PhoneCam.running) PhoneCam.start("drawer");
                    }
                    function retry() {
                        camError = ""; slow = false;
                        camRoot.rebuildTries = 0;
                        if (camRoot.ownError !== "") camRoot.ownError = "";     // restarts the helper
                        else if (source === "iphone" && (!PhoneCam.live || stuck)) PhoneCam.retry("drawer");
                        else camRoot.rebuild();
                    }
                    function stamp() { return Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss"); }
                    function shutter() {
                        if (countdown > 0) { countdown = 0; countTimer.stop(); return; }   // cancel a countdown
                        if (mode === "video" && recording) { recorder.stop(); return; }
                        if (!showing) return;
                        if (timer > 0) { countdown = timer; countTimer.start(); return; }
                        fire();
                    }
                    property real shotZoom: 1
                    function fire() {
                        if (mode === "photo") {
                            flash.restart();
                            shotZoom = zoom;
                            imageCapture.captureToFile(camRoot.dir + "/Photo_" + stamp() + ".jpg");
                        } else {
                            recorder.outputLocation = "file://" + camRoot.dir + "/Video_" + stamp() + ".mp4";
                            recorder.record();
                        }
                    }
                    function photoDone(path) {
                        camRoot.lastShot = path; camRoot.lastIsVideo = false;
                        camRoot.shotStamp = Date.now();
                        cameraBottomBar.thumbPopItem.restart();
                        Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/jpeg < "$1"', "sh", path]);
                        say("Saved · copied to clipboard");
                        loadShots();
                    }
                    function say(t, bad) { status = t; statusBad = !!bad; statusTimer.restart(); }

                    // ── gallery data ──
                    property var shots: []                 // [{ type, path, thumb }], newest first
                    property int shotIndex: 0
                    readonly property var shot: shots.length ? shots[Math.min(shotIndex, shots.length - 1)] : null
                    function loadShots() { if (!listProc.running) listProc.running = true; else listAgain = true; }
                    property bool listAgain: false
                    function openGallery(i) {
                        if (recording) return;
                        countdown = 0; countTimer.stop();
                        showHelp = false; showAdjust = false;
                        shotIndex = i || 0;
                        camRoot.gallery = true;
                        loadShots();
                    }
                    function closeGallery() { camRoot.gallery = false; }
                    function step(d) { if (shots.length) shotIndex = (shotIndex + d + shots.length) % shots.length; }
                    function copyShot() {
                        if (!shot) return;
                        if (shot.type === "photo")
                            Quickshell.execDetached(["sh", "-c", 'wl-copy --type image/jpeg < "$1"', "sh", shot.path]);
                        else
                            Quickshell.execDetached(["sh", "-c", 'printf "file://%s\\n" "$1" | wl-copy --type text/uri-list', "sh", shot.path]);
                        say(shot.type === "photo" ? "Photo copied" : "Video copied as a file");
                    }
                    function trashShot() {
                        if (!shot) return;
                        trashProc.command = ["gio", "trash", "--", shot.path];
                        trashProc.running = true;
                    }

                    Process {
                        id: listProc
                        command: [camRoot.helper, "list", camRoot.dir]
                        stdout: StdioCollector {
                            onStreamFinished: {
                                const out = [];
                                for (const l of text.split("\n")) {
                                    const p = l.split("\t");
                                    if (p.length >= 3 && p[1]) out.push({ type: p[0], path: p[1], thumb: p[2] });
                                }
                                win.shots = out;
                                if (win.shotIndex >= out.length) win.shotIndex = Math.max(0, out.length - 1);
                                if (out.length) {
                                    if (camRoot.lastShot === "" || !out.some(s => s.path === camRoot.lastShot)) {
                                        camRoot.lastShot = out[0].path; camRoot.lastIsVideo = out[0].type === "video";
                                    }
                                } else { camRoot.lastShot = ""; }
                                if (camRoot.gallery && !out.length) win.closeGallery();
                            }
                        }
                        onExited: if (win.listAgain) { win.listAgain = false; running = true; }
                    }
                    Process {
                        id: trashProc
                        onExited: (code) => { win.say(code === 0 ? "Moved to trash" : "Couldn't delete it", code !== 0); win.loadShots(); }
                    }
                    Process {
                        id: zoomProc
                        property string path: ""
                        onExited: win.photoDone(path)
                    }

                    Process { running: true; command: ["mkdir", "-p", camRoot.dir]; onExited: win.loadShots() }
                    Timer { id: countTimer; interval: 1000; repeat: true
                        onTriggered: { win.countdown--; if (win.countdown <= 0) { stop(); win.fire(); } } }
                    Timer { id: statusTimer; interval: 2600; onTriggered: win.status = "" }
                    // iPhone live but not listed yet / camera didn't start: rebuild (bounded)
                    Timer {
                        interval: 1800; repeat: true
                        running: win.source === "iphone" && PhoneCam.live && !camRoot.gallery && (!win.phoneDev || !camera.active)
                        onTriggered: { if (++camRoot.rebuildTries <= 4) camRoot.rebuild(); }
                    }
                    // laptop camera taking too long (another app may hold it)
                    Timer {
                        interval: 7000
                        running: win.source === "laptop" && !win.showing && !camRoot.gallery && win.camError === "" && !win.slow
                                 && (camRoot.ownCamera === "" || camRoot.ownReady)
                        onTriggered: win.slow = true
                    }

                    // ── laptop camera controls (v4l2) ──
                    readonly property string laptopPath: laptopDev && laptopDev.id ? laptopDev.id.toString() : ""
                    property int brMin: 0
                    property int brMax: 255
                    property int brDef: 128
                    property int brVal: -1                 // -1 = not read yet / no control
                    Process {
                        id: brRead
                        command: ["sh", "-c", 'v4l2-ctl -d "$1" -l 2>/dev/null | grep -E "^ *brightness "', "sh", win.laptopPath]
                        stdout: StdioCollector {
                            onStreamFinished: {
                                const g = k => { const m = text.match(new RegExp(k + "=(-?\\d+)")); return m ? parseInt(m[1]) : NaN; };
                                if (isNaN(g("value"))) { win.brVal = -1; return; }
                                win.brMin = g("min"); win.brMax = g("max"); win.brDef = g("default"); win.brVal = g("value");
                            }
                        }
                    }
                    Timer {
                        id: brWrite
                        interval: 70
                        onTriggered: if (win.laptopPath && win.brVal >= 0)
                            Quickshell.execDetached(["v4l2-ctl", "-d", win.laptopPath, "-c", "brightness=" + win.brVal])
                    }
                    function setBrightness(v) {
                        brVal = Math.round(Math.max(brMin, Math.min(brMax, v)));
                        brWrite.restart();
                    }
                    onShowAdjustChanged: if (showAdjust && source === "laptop" && laptopPath) brRead.running = true

                    // ── camera ──
                    MediaDevices { id: devices }
                    // resolutions worth offering: ≥ 640 wide at ≥ 24 fps, one entry per width, largest first
                    readonly property var sizes: {
                        const dev = laptopDev, seen = {}, out = [];
                        if (!dev) return out;
                        for (const f of dev.videoFormats) {
                            const w = f.resolution.width, h = f.resolution.height;
                            if (w < 640 || w > 1920 || f.maxFrameRate < 24 || seen[w]) continue;
                            seen[w] = true;
                            out.push({ w: w, h: h, fps: Math.round(f.maxFrameRate) });
                        }
                        return out.sort((a, b) => b.w - a.w);
                    }
                    function pickFormat(dev, wantW) {     // largest ≤ wantW (or 1920) at ≥ 24 fps; defaults are often 640×480
                        if (!dev) return undefined;
                        const cap = wantW > 0 ? wantW : 1920;
                        let best = undefined;
                        for (const f of dev.videoFormats) {
                            const w = f.resolution.width;
                            if (w > cap || f.maxFrameRate < 24) continue;
                            if (!best || w > best.resolution.width || (w === best.resolution.width && f.maxFrameRate > best.maxFrameRate)) best = f;
                        }
                        return best;
                    }
                    CaptureSession {
                        camera: Camera {
                            id: camera
                            cameraDevice: win.activeDev
                            cameraFormat: win.pickFormat(win.activeDev, win.source === "laptop" ? camRoot.laptopWidth : 0)
                            active: !!win.activeDev && (win.source === "laptop" || PhoneCam.live) && !camRoot.gallery
                            onErrorOccurred: (error, errorString) => {
                                if (win.source === "laptop") win.camError = errorString || "The camera couldn't start";
                                else win.say(errorString || "Camera error", true);
                            }
                        }
                        imageCapture: ImageCapture {
                            id: imageCapture
                            onImageSaved: (requestId, path) => {
                                if (win.shotZoom > 1.01) {
                                    zoomProc.path = path;
                                    zoomProc.command = [camRoot.helper, "zoom", path, win.shotZoom.toFixed(2)];
                                    zoomProc.running = true;
                                } else win.photoDone(path);
                            }
                            onErrorOccurred: (requestId, error, message) => win.say(message || "Couldn't take the photo", true)
                        }
                        recorder: MediaRecorder {
                            id: recorder
                            mediaFormat {
                                fileFormat: MediaFormat.MPEG4
                                videoCodec: MediaFormat.VideoCodec.H264
                                audioCodec: MediaFormat.AudioCodec.AAC
                            }
                            quality: MediaRecorder.HighQuality
                            onRecorderStateChanged: {
                                if (recorderState === MediaRecorder.StoppedState && actualLocation.toString() !== "") {
                                    camRoot.lastShot = actualLocation.toString().replace(/^file:\/\//, "");
                                    camRoot.lastIsVideo = true;
                                    cameraBottomBar.thumbPopItem.restart();
                                    win.say("Video saved");
                                    win.loadShots();
                                }
                            }
                            onErrorOccurred: (error, errorString) => win.say(errorString || "Recording failed", true)
                        }
                        audioInput: win.mode === "video" ? mic : null
                        videoOutput: preview
                    }
                    AudioInput { id: mic }

                    // ── keys ──
                    focus: true
                    Component.onCompleted: { camRoot.camWin = win; forceActiveFocus(); }
                    Keys.onPressed: (e) => {
                        if (e.isAutoRepeat && !(e.key === Qt.Key_Left || e.key === Qt.Key_Right)) return;
                        if (camRoot.fresh()) return;   // the opening shortcut may still be held
                        const k = e.key;
                        if (camRoot.gallery) {
                            if (k === Qt.Key_Escape || k === Qt.Key_A) win.closeGallery();
                            else if (k === Qt.Key_Left) win.step(-1);
                            else if (k === Qt.Key_Right) win.step(1);
                            else if (k === Qt.Key_Delete) win.trashShot();
                            else if (k === Qt.Key_C) win.copyShot();
                            else if (k === Qt.Key_O && win.shot) Quickshell.execDetached(["xdg-open", win.shot.path]);
                            else if ((k === Qt.Key_Space || k === Qt.Key_Return || k === Qt.Key_Enter) && cameraGallery.viewerItem.item && cameraGallery.viewerItem.item.toggle) cameraGallery.viewerItem.item.toggle();
                            else return;
                        } else if (k === Qt.Key_Escape) {
                            if (win.showHelp) win.showHelp = false;
                            else if (win.showAdjust) win.showAdjust = false;
                            else camRoot.close();
                        }
                        else if (k === Qt.Key_Space || k === Qt.Key_Return || k === Qt.Key_Enter) win.shutter();
                        else if (k === Qt.Key_Tab && !win.recording) win.mode = win.mode === "photo" ? "video" : "photo";
                        else if (k === Qt.Key_I && camRoot.ownCamera !== "") camRoot.switchOwn();
                        else if (k === Qt.Key_I) win.pickSource(win.source === "iphone" ? "laptop" : "iphone");
                        else if (k === Qt.Key_A) win.openGallery(0);
                        else if (k === Qt.Key_Plus || k === Qt.Key_Equal) win.setZoom(win.zoom * 1.25);
                        else if (k === Qt.Key_Minus) win.setZoom(win.zoom / 1.25);
                        else if (k === Qt.Key_0) win.setZoom(1);
                        else if (k === Qt.Key_B) win.showAdjust = !win.showAdjust;
                        else if (k === Qt.Key_T) win.timer = win.timer === 0 ? 3 : (win.timer === 3 ? 10 : 0);
                        else if (k === Qt.Key_G) camRoot.grid = !camRoot.grid;
                        else if (k === Qt.Key_M) win.mirror = !win.mirror;
                        else if (k === Qt.Key_O) Quickshell.execDetached(["xdg-open", camRoot.dir]);
                        else if (k === Qt.Key_Question || k === Qt.Key_Slash) win.showHelp = !win.showHelp;
                        else return;
                        e.accepted = true;
                    }

                    // ═══ the picture, filling the drawer ═══
                    ClippingRectangle {
                        id: frame
                        anchors.fill: parent
                        radius: Math.max(14, Atelier.rounding - 6)
                        color: win.vfBlack

                        Item {
                            anchors.fill: parent
                            visible: !camRoot.gallery

                            VideoOutput {
                                id: preview
                                anchors.fill: parent
                                fillMode: VideoOutput.PreserveAspectCrop
                                opacity: win.showing ? 1 : 0
                                scale: win.zoom
                                Behavior on opacity { Anim { type: "slowEffects" } }
                                Behavior on scale { Anim { type: "fastSpatial" } }
                                transform: Scale { origin.x: preview.width / 2; xScale: win.mirror ? -1 : 1 }
                            }

                            // zoom: wheel / pinch on the picture
                            WheelHandler {
                                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                onWheel: (ev) => { if (ev.angleDelta.y !== 0) win.setZoom(win.zoom * (ev.angleDelta.y > 0 ? 1.08 : 1 / 1.08)); }
                            }
                            PinchHandler {
                                target: null
                                onActiveChanged: if (active) win.pinchBase = win.zoom
                                onActiveScaleChanged: if (active) win.setZoom(win.pinchBase * activeScale)
                            }

                            // rule of thirds
                            Item {
                                anchors.fill: parent
                                visible: camRoot.grid && win.showing
                                Repeater {
                                    model: 2
                                    Rectangle { x: parent.width * (index + 1) / 3; width: 1; height: parent.height; color: Qt.rgba(1, 1, 1, 0.28) }
                                }
                                Repeater {
                                    model: 2
                                    Rectangle { y: parent.height * (index + 1) / 3; height: 1; width: parent.width; color: Qt.rgba(1, 1, 1, 0.28) }
                                }
                            }

                            // soft fades so the controls read on any picture
                            Rectangle {
                                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                height: 96
                                gradient: Gradient {
                                    GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.5) }
                                    GradientStop { position: 1; color: "transparent" }
                                }
                            }
                            Rectangle {
                                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                                height: 190
                                gradient: Gradient {
                                    GradientStop { position: 0; color: "transparent" }
                                    GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.62) }
                                }
                            }

                            // ── no picture yet: starting / connecting / failed ──
                            CameraWaitBox {
                                camRoot: _camRoot
                                devices: _devices
                                win: _win
                            }

                            // countdown: big number
                            Item {
                                anchors.centerIn: parent
                                width: 180; height: 180
                                visible: win.countdown > 0
                                Text {
                                    anchors.centerIn: parent
                                    text: win.countdown
                                    font.family: Atelier.fontDisplay; font.pixelSize: 120; font.weight: Font.Bold
                                    color: "white"
                                    scale: 1
                                    SequentialAnimation on scale {
                                        running: win.countdown > 0; loops: Animation.Infinite
                                        NumberAnimation { from: 1.25; to: 1; duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: Atelier.m3.emphasizedDecel }
                                        PauseAnimation { duration: 650 }
                                    }
                                }
                            }

                            // shutter flash
                            Rectangle {
                                anchors.fill: parent; color: "white"; opacity: 0
                                NumberAnimation on opacity { id: flash; running: false; from: 0.85; to: 0; duration: Atelier.ms(380); easing.type: Easing.BezierSpline; easing.bezierCurve: Atelier.m3.emphasizedDecel }
                            }

                            // ═══ top bar ═══
                            CameraTopBar {
                                id: topBar
                                camRoot: _camRoot
                                camera: _camera
                                recorder: _recorder
                                win: _win
                            }

                            // ── adjust panel: brightness + resolution (laptop) / where the iPhone's live ──
                            CameraAdjust {
                                camRoot: _camRoot
                                topBar: _topBar
                                win: _win
                            }

                            // status toast
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top; anchors.topMargin: 62
                                visible: win.status !== "" && !camRoot.gallery
                                width: stRow.implicitWidth + 26; height: 34; radius: Atelier.radiusLg
                                color: Qt.rgba(0, 0, 0, 0.6)
                                border.width: 1; border.color: win.statusBad ? Qt.alpha(Atelier.red, 0.6) : Qt.rgba(1, 1, 1, 0.12)
                                Row {
                                    id: stRow
                                    anchors.centerIn: parent
                                    spacing: Atelier.space2
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: win.statusBad ? "󰀦" : "󰄬"; font.family: Atelier.font; font.pixelSize: Atelier.iconSm
                                        color: win.statusBad ? Atelier.red : Atelier.green }
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: win.status; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: "white" }
                                }
                            }

                            // ═══ bottom bar ═══
                            CameraBottomBar {
                                id: cameraBottomBar
                                camRoot: _camRoot
                                win: _win
                            }

                            // ── keyboard shortcuts sheet ──
                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.min(parent.width - 60, 520)
                                height: helpCol.implicitHeight + 36
                                radius: Atelier.radiusMd
                                color: Qt.rgba(0, 0, 0, 0.74)
                                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.14)
                                visible: opacity > 0
                                opacity: win.showHelp ? 1 : 0
                                scale: win.showHelp ? 1 : 0.95
                                Behavior on opacity { Anim { type: "effects" } }
                                Behavior on scale { Anim { type: "fastSpatial" } }
                                MouseArea { anchors.fill: parent; onClicked: win.showHelp = false }
                                Column {
                                    id: helpCol
                                    x: 22; y: 18
                                    width: parent.width - 44
                                    spacing: Atelier.space3
                                    Text { text: "Keyboard shortcuts"; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsXl; font.weight: Atelier.wStrong; color: "white" }
                                    Grid {
                                        columns: 2
                                        columnSpacing: Atelier.space5; rowSpacing: Atelier.space2
                                        Repeater {
                                            model: [
                                                ["Space", "Take photo / record"], ["Tab", "Photo ↔ video"],
                                                ["I", "iPhone ↔ laptop"],         ["A", "Gallery"],
                                                ["+  −", "Zoom (or scroll)"],      ["0", "Reset zoom"],
                                                ["B", "Brightness & quality"],     ["T", "Timer 3s / 10s"],
                                                ["G", "Grid"],                     ["M", "Mirror"],
                                                ["O", "Open folder"],              ["Esc", "Close"]
                                            ]
                                            Row {
                                                width: (helpCol.width - 24) / 2
                                                spacing: 10
                                                Rectangle {
                                                    width: Math.max(28, kText.implicitWidth + 14); height: 22; radius: 6
                                                    color: Qt.rgba(1, 1, 1, 0.1); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18)
                                                    Text { id: kText; anchors.centerIn: parent; text: modelData[0]
                                                        font.family: Atelier.font; font.pixelSize: Atelier.fsSm; color: "white" }
                                                }
                                                Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]
                                                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Qt.rgba(1, 1, 1, 0.8) }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ═══ gallery ═══
                        CameraGallery {
                            id: cameraGallery
                            camRoot: _camRoot
                            win: _win
                        }
                    }
                }
            }
        }
    }
}
