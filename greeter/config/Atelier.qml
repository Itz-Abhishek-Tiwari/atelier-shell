pragma Singleton
import QtQuick
import Quickshell
import qs.services

// The login screen's design tokens: the shared Atelier design system (AtelierBase.qml, linked
// from quickshell/config) fed from colors.json and lock.json, so the lock styles look exactly as
// on the desktop. Only the inputs live here; add tokens to AtelierBase.qml.
AtelierBase {
    themePath: ""                       // colours come from GreeterData, not ~/.config
    theme: ({ variant: GreeterData.isLight ? "light" : "dark", colors: GreeterData.c })
    font: GreeterData.monoFont
    rounding: Settings.appearance.rounding
    speed: Settings.general.animSpeed || 1
    clock24: !!Settings.general.clock24
    lockClock: Settings.lock.clock

    // the person being signed in (their first name, like the lock screen greets you)
    readonly property string userName: {
        const n = (GreeterData.realName || GreeterData.user || "").split(" ")[0];
        return n ? n.charAt(0).toUpperCase() + n.slice(1) : "there";
    }
}
