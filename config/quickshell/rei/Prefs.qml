pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Per-user shell preferences, saved to ~/.config/rei/shell.json whenever one changes.
Singleton {
    id: root
    property alias resourceGraphs: adapter.resourceGraphs         // live graphs in the resources pill
    property alias notificationSounds: adapter.notificationSounds // sound on new notifications

    Process { running: true; command: ["mkdir", "-p", Quickshell.env("HOME") + "/.config/rei"] }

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
        }
    }
}
