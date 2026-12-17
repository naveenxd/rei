pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Per-user shell preferences, saved to ~/.config/rei/shell.json whenever one changes.
Singleton {
    id: root
    property alias resourceGraphs: adapter.resourceGraphs         // live graphs in the resources pill
    property alias notificationSounds: adapter.notificationSounds // sound on new notifications
    property alias notificationSound: adapter.notificationSound   // chime | pop | bell | subtle
    property alias barResources: adapter.barResources // resources pill in the bar, and its items:
    property alias barCpu: adapter.barCpu
    property alias barRam: adapter.barRam
    property alias barSwap: adapter.barSwap
    property alias barDisk: adapter.barDisk
    property alias displayName: adapter.displayName               // shown in the panel and lock screen ("" = $USER)
    property alias aboutStyle: adapter.aboutStyle                 // Settings > About: "collab" | "minimal"
    property alias barLogo: adapter.barLogo                       // Settings > Features:
    property alias barWorkspaces: adapter.barWorkspaces
    property alias barMedia: adapter.barMedia
    property alias workspaceCount: adapter.workspaceCount         // workspaces shown per page in the bar
    property alias barTray: adapter.barTray
    property alias clockDate: adapter.clockDate
    property alias screenTime: adapter.screenTime
    property alias screenTimeAlways: adapter.screenTimeAlways     // count even when idle (treat all windows like media)
    property alias updatesNotifiedTotal: adapter.updatesNotifiedTotal
    property alias updatesNotifiedAt: adapter.updatesNotifiedAt
    property alias autoUpdates: adapter.autoUpdates
    property alias dnd: adapter.dnd                               // Do Not Disturb: no popups, no sound
    property alias compactToggles: adapter.compactToggles         // 3x2 icon-only quick settings in Control Center
    property alias recordAudio: adapter.recordAudio               // capture system audio in screen recordings
    property int avatarVersion: 0 // bumped after scripts/avatar-set.sh, to reload the picture

    FileView {
        path: Quickshell.env("HOME") + "/.config/rei/shell.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: adapter
            property bool resourceGraphs: false
            property bool notificationSounds: true
            property string notificationSound: "chime"
            property string displayName: ""
            property string aboutStyle: "collab"
            property bool barResources: true
            property bool barCpu: true
            property bool barRam: true
            property bool barSwap: false
            property bool barDisk: false
            property bool barLogo: true
            property bool barWorkspaces: true
            property bool barMedia: true
            property int workspaceCount: 5
            property bool barTray: true
            property bool clockDate: true
            property bool screenTime: true
            property bool screenTimeAlways: false
            property int updatesNotifiedTotal: -1
            property real updatesNotifiedAt: 0
            property bool autoUpdates: true
            property bool dnd: false
            property bool compactToggles: false
            property bool recordAudio: false
        }
    }
}
