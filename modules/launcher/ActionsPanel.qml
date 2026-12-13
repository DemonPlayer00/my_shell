pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property var entry

    signal closed
    signal actionTriggered

    readonly property var actions: root.entry?.actions ?? []
    readonly property int actionCount: actions.length

    property int currentIndex: 0

    implicitWidth: Tokens.sizes.launcher.itemWidth * 0.55
    clip: true

    function increment(): void {
        if (actionCount > 0)
            currentIndex = (currentIndex + 1) % actionCount;
    }

    function decrement(): void {
        if (actionCount > 0)
            currentIndex = (currentIndex - 1 + actionCount) % actionCount;
    }

    function activate(): void {
        const action = actions[currentIndex];
        if (!action)
            return;

        action.execute();
        root.actionTriggered();
    }

    onEntryChanged: currentIndex = 0

    StyledRect {
        anchors.fill: parent
        radius: Tokens.rounding.large
        color: Colours.palette.m3surfaceContainerLow
    }

    Column {
        id: column

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: Tokens.padding.medium
        anchors.leftMargin: Tokens.padding.medium
        width: root.implicitWidth - Tokens.padding.medium * 2
        spacing: Tokens.spacing.extraSmall

        StyledText {
            width: parent.width
            text: root.entry?.name ?? ""
            font: Tokens.font.body.medium
            color: Colours.palette.m3onSurface
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            text: Tr.tr("Additional actions")
            font: Tokens.font.body.small
            color: Colours.palette.m3onSurfaceVariant
        }

        Repeater {
            model: root.actions

            Item {
                id: item

                required property var modelData
                required property int index

                readonly property bool active: index === root.currentIndex

                width: column.width
                implicitHeight: row.implicitHeight + Tokens.padding.small * 2

                // 第一层：surface 底
                StyledRect {
                    anchors.fill: parent
                    radius: Tokens.rounding.medium
                    color: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)
                    opacity: item.active ? 1 : 0

                    Behavior on opacity {
                        Anim {}
                    }
                }

                // 第二层：onSurface 高亮叠层
                StyledRect {
                    anchors.fill: parent
                    radius: Tokens.rounding.medium
                    color: Qt.alpha(Colours.palette.m3onSurface, 0.08)
                    opacity: item.active ? 1 : 0

                    Behavior on opacity {
                        Anim {}
                    }
                }

                StateLayer {
                    anchors.fill: parent
                    radius: Tokens.rounding.medium
                    color: Colours.palette.m3onSurface

                    onEntered: root.currentIndex = item.index

                    onClicked: {
                        root.currentIndex = item.index;
                        item.modelData.execute();
                        root.actionTriggered();
                    }
                }

                Row {
                    id: row

                    anchors.fill: parent
                    anchors.margins: Tokens.padding.small
                    spacing: Tokens.spacing.small

                    IconImage {
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: Math.round(Tokens.font.body.medium.pixelSize * 1.2)
                        source: Quickshell.iconPath(item.modelData.icon || "application-x-executable", "application-x-executable")
                    }

                    StyledText {
                        width: parent.width - (parent.children[0]?.width ?? 0) - parent.spacing
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.modelData.name
                        font: Tokens.font.body.medium
                        color: Colours.palette.m3onSurface
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
