pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Services
import qs.components.misc
import qs.services

Scope {
    id: root

    Component.onCompleted: Hypr.extras.batchRequest(["j/getoption misc:allow_session_lock_restore", "j/locked"], (allowRestore, locked) => {
        if (allowRestore.bool && locked.locked)
            SessionManager.lockRequested();
    })

    readonly property string snapshotDir: `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/caelestia-lock`
    property string snapshotToken: ""
    property bool pendingLock: false

    function snapshotPath(name: string): string {
        return `${snapshotDir}/${name}-${snapshotToken}.png`;
    }

    // Capture one static frame per output before the session locks, so the lock
    // surface can paint a blurred still instead of a live screencopy.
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

        onSecureChanged: SessionManager.locked = secure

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

    Connections {
        function onLockRequested(): void {
            root.requestLock();
        }

        function onUnlockRequested(): void {
            if (lock.locked)
                lock.unlock();
        }

        target: SessionManager
    }

    Loader {
        asynchronous: true
        active: true
        onLoaded: active = false

        // Force a load of a screencopy so the one in the lock works
        // My guess is the ICC backend loads async on first request, which if the lock is
        // the first request it fails to capture (because it's async and the compositor
        // refuses capture when locked)
        sourceComponent: ScreencopyView {
            captureSource: Quickshell.screens[0]
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "lock"
        description: "Lock the current session"
        onPressed: SessionManager.lockRequested()
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "unlock"
        description: "Unlock the current session"
        onPressed: SessionManager.unlockRequested()
    }

    IpcHandler {
        function lock(): void {
            SessionManager.lockRequested();
        }

        function unlock(): void {
            SessionManager.unlockRequested();
        }

        function isLocked(): bool {
            return SessionManager.locked;
        }

        target: "lock"
    }
}
