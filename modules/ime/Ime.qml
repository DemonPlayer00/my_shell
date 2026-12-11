pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Ime 1.0
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services

Scope {
    id: root

    function onScreen(screen: ShellScreen): bool {
        return KimPanel.spotX >= screen.x && KimPanel.spotX < screen.x + screen.width && KimPanel.spotY >= screen.y && KimPanel.spotY < screen.y + screen.height;
    }

    Variants {
        model: Screens.screens

        StyledWindow {
            id: win

            required property ShellScreen modelData

            readonly property real localX: KimPanel.spotX - modelData.x
            readonly property real localY: KimPanel.spotY - modelData.y
            readonly property real desiredX: Math.max(8, Math.min(modelData.width - width - 8, localX))
            readonly property real gap: 6
            readonly property real belowY: localY + KimPanel.spotHeight + gap
            readonly property real aboveY: localY - height - gap
            readonly property real desiredY: belowY + height <= modelData.height ? belowY : Math.max(8, aboveY)

            screen: modelData
            name: "ime"
            visible: KimPanel.visible && KimPanel.spotValid && root.onScreen(modelData)
            implicitWidth: panel.implicitWidth
            implicitHeight: panel.implicitHeight

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.exclusionMode: ExclusionMode.Ignore

            anchors.top: true
            anchors.left: true
            margins.left: desiredX
            margins.top: desiredY

            ImePanel {
                id: panel

                anchors.fill: parent
            }
        }
    }
}
