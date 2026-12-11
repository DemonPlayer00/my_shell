pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components.misc

Scope {
    id: root

    property alias lock: lock

    readonly property string snapshotDir: `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/caelestia-lock`
    property string snapshotToken: ""
    property bool pendingLock: false

    function snapshotPath(name: string): string {
        return `${snapshotDir}/${name}-${snapshotToken}.png`;
    }

    function requestLock(): void {
        if (lock.locked || lockProc.running)
            return;

        snapshotToken = Date.now().toString();
        pendingLock = true;
        const screens = Quickshell.screens.map(s => `"${s.name}"`).join(" ");
        lockProc.command = ["sh", "-c", `mkdir -p "${snapshotDir}" && chmod 700 "${snapshotDir}" && rm -f "${snapshotDir}"/*.png
for n in ${screens}; do
    grim -o "$n" "${snapshotDir}/$n-${snapshotToken}.png" 2>/dev/null || true
done`];
        lockProc.running = true;
    }

    WlSessionLock {
        id: lock

        signal unlock

        LockSurface {
            lock: lock
            pam: pam
            backgroundPath: root.snapshotPath(screen.name)
        }
    }

    Connections {
        target: lock

        function onLockStateChanged(): void {
            if (!lock.locked)
                cleanupTimer.start();
        }
    }

    Timer {
        id: cleanupTimer

        interval: 1500
        onTriggered: Quickshell.execDetached(["sh", "-c", `rm -f "${root.snapshotDir}"/*.png`])
    }

    Process {
        id: lockProc

        running: false

        onRunningChanged: {
            if (!running && root.pendingLock) {
                root.pendingLock = false;
                lock.locked = true;
            }
        }
    }

    Pam {
        id: pam

        lock: lock
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "lock"
        description: "Lock the current session"
        onPressed: root.requestLock()
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "unlock"
        description: "Unlock the current session"
        onPressed: lock.unlock()
    }

    IpcHandler {
        function lock(): void {
            root.requestLock();
        }

        function unlock(): void {
            lock.unlock();
        }

        function isLocked(): bool {
            return lock.locked;
        }

        target: "lock"
    }
}
