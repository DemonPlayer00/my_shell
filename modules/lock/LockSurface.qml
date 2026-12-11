pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Caelestia.Config
import Caelestia.Multimedia
import Caelestia.State
import qs.components
import qs.services

WlSessionLockSurface {
    id: root

    required property WlSessionLock lock
    required property Pam pam

    property string backgroundPath

    readonly property alias unlocking: unlockAnim.running

    contentItem.Config.screen: screen.name
    contentItem.Tokens.screen: screen.name

    color: "transparent"

    // VT switches can leave the session-lock surface without a new frame
    // request. Listen for logind's Session.ActiveChanged and wake the surface
    // when this session becomes active again. Input that changes the password
    // buffer also wakes it, so idle lock screens stay fully event-driven.
    property bool sawSessionActiveChange: false

    Process {
        id: sessionActiveMonitor

        running: root.lock.locked
        command: ["dbus-monitor", "--system", "type='signal',interface='org.freedesktop.login1.Session',member='ActiveChanged'"]

        stdout: SplitParser {
            onRead: line => {
                if (line.includes("member=ActiveChanged")) {
                    root.sawSessionActiveChange = true;
                    return;
                }
                const value = line.trim();
                if (!root.sawSessionActiveChange || (value !== "boolean true" && value !== "boolean false"))
                    return;

                root.sawSessionActiveChange = false;
                if (value === "boolean true")
                    root.wakeLockSurface();
            }
        }
    }

    Connections {
        target: root.pam

        function onBufferChanged(): void {
            root.wakeLockSurface();
        }
    }

    Connections {
        function onUnlock(): void {
            root.requestFrameBurst();
            unlockAnim.start();
        }

        target: root.lock
    }

    // A keypress/character change can arrive while the compositor is not
    // driving frames after a VT switch. Request a short burst only when the
    // lock UI actually changes, then return to an idle, event-free surface.
    property int frameBurstTicks: 0

    function requestFrameBurst(): void {
        frameBurstTicks = 45;
        frameBurst.restart();
    }
    // A pointer event is what actually restarts Qt Quick frame scheduling
    // after a VT switch. Nudge the cursor by one pixel and put it back; only a
    // session activation or password-buffer change triggers this, so an idle
    // lock screen never repaints.
    function wakeLockSurface(): void {
        Quickshell.execDetached(["sh", "-c", "p=$(hyprctl cursorpos 2>/dev/null) || exit 0; x=${p%,*}; y=${p#*,}; [ -n \"$x\" ] && [ -n \"$y\" ] || exit 0; hyprctl dispatch \"hl.dsp.cursor.move({ x = $((x+1)), y = $y })\" >/dev/null 2>&1; hyprctl dispatch \"hl.dsp.cursor.move({ x = $x, y = $y })\" >/dev/null 2>&1"]);
        root.requestFrameBurst();
    }


    Timer {
        id: frameBurst

        interval: 16
        repeat: true
        running: false
        onTriggered: {
            const win = root.contentItem.window;
            if (win)
                win.requestUpdate();
            if (--root.frameBurstTicks <= 0)
                stop();
        }
    }


    SequentialAnimation {
        id: unlockAnim

        ParallelAnimation {
            Anim {
                target: lockContent
                properties: "implicitWidth,implicitHeight"
                to: lockContent.size
            }
            Anim {
                target: lockBg
                property: "radius"
                to: lockContent.radius
            }
            Anim {
                target: content
                property: "scale"
                to: 0
            }
            Anim {
                target: content
                property: "opacity"
                to: 0
                type: Anim.StandardSmall
            }
            Anim {
                target: lockIcon
                property: "opacity"
                to: 1
                type: Anim.StandardLarge
            }
            Anim {
                target: background
                property: "opacity"
                to: 0
                type: Anim.StandardLarge
            }
            SequentialAnimation {
                PauseAnimation {
                    duration: Tokens.anim.durations.small
                }
                Anim {
                    type: Anim.Standard
                    target: lockContent
                    property: "opacity"
                    to: 0
                }
            }
        }
        PropertyAction {
            target: root.lock
            property: "locked"
            value: false
        }
    }

    ParallelAnimation {
        id: initAnim

        running: true

        Anim {
            target: background
            property: "opacity"
            to: 1
            type: Anim.StandardLarge
        }
        SequentialAnimation {
            ParallelAnimation {
                Anim {
                    target: lockContent
                    property: "scale"
                    to: 1
                    type: Anim.FastSpatial
                }
                Anim {
                    target: lockContent
                    property: "rotation"
                    to: 360
                    duration: Tokens.anim.durations.expressiveFastSpatial
                    easing: Tokens.anim.standardAccel
                }
            }
            ParallelAnimation {
                Anim {
                    target: lockIcon
                    property: "rotation"
                    to: 360
                    easing: Tokens.anim.standardDecel
                }
                Anim {
                    type: Anim.DefaultEffects
                    target: lockIcon
                    property: "opacity"
                    to: 0
                }
                Anim {
                    type: Anim.DefaultEffects
                    target: content
                    property: "opacity"
                    to: 1
                }
                Anim {
                    target: content
                    property: "scale"
                    to: 1
                }
                Anim {
                    target: lockBg
                    property: "radius"
                    to: lockContent.Tokens.rounding.extraLarge * 1.5
                }
                Anim {
                    target: lockContent
                    property: "implicitWidth"
                    to: (root.screen?.height ?? 0) * lockContent.Tokens.sizes.lock.heightMult * lockContent.Tokens.sizes.lock.ratio
                }
                Anim {
                    target: lockContent
                    property: "implicitHeight"
                    to: (root.screen?.height ?? 0) * lockContent.Tokens.sizes.lock.heightMult
                }
            }
        }
    }

    Item {
        id: background

        anchors.fill: parent
        opacity: 0

        layer.enabled: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: 64
            blurMultiplier: 1
        }

        Loader {
            anchors.fill: parent
            sourceComponent: Config.lock.useWallpaper ? wallpaperBackground : snapshotBackground
        }
    }

    Component {
        id: snapshotBackground

        CachingImage {
            anchors.fill: parent
            path: root.backgroundPath || Wallpapers.current
        }
    }

    Component {
        id: wallpaperBackground

        Visual {
            source: Wallpapers.current
            playing: PersistentState.wallpaperPlaying
        }
    }

    Item {
        id: lockContent

        readonly property int size: lockIcon.implicitHeight + Tokens.padding.large * 4
        readonly property int radius: size / 4 * Tokens.rounding.scale

        anchors.centerIn: parent
        implicitWidth: size
        implicitHeight: size

        visible: !Config.lock.hidden
        rotation: 180
        scale: 0

        StyledRect {
            id: lockBg

            anchors.fill: parent
            color: Colours.palette.m3surface
            radius: parent.radius
            opacity: Colours.transparency.enabled ? Colours.transparency.base : 1

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                blurMax: 15
                shadowColor: Qt.alpha(Colours.palette.m3shadow, 0.7)
            }
        }

        MaterialIcon {
            id: lockIcon

            anchors.centerIn: parent
            text: "lock"
            fontStyle: Tokens.font.icon.builders.extraLarge.scale(4).weight(Font.Bold).build()
            rotation: 180
        }

        Content {
            id: content

            anchors.centerIn: parent
            width: (root.screen?.height ?? 0) * Tokens.sizes.lock.heightMult * Tokens.sizes.lock.ratio - Tokens.padding.extraLargeIncreased
            height: (root.screen?.height ?? 0) * Tokens.sizes.lock.heightMult - Tokens.padding.extraLargeIncreased

            lock: root
            opacity: 0
            scale: 0
        }
    }
}
