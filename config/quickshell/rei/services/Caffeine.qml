pragma Singleton
import Quickshell
import Quickshell.Io

// Stay awake: holds a systemd idle/sleep inhibitor (hypridle honors it) while `active`.
Singleton {
    property alias active: inhibit.running

    Process {
        id: inhibit
        command: ["systemd-inhibit", "--what=idle:sleep", "--who=rei", "--why=Stay awake", "--mode=block", "sleep", "infinity"]
    }
}
