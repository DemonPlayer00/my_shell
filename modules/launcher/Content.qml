pragma ComponentBehavior: Bound

import QtQuick
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.launcher.services

Item {
    id: root

    required property ScreenState screenState
    required property var panels
    required property real maxHeight

    readonly property int padding: Tokens.padding.large
    readonly property int rounding: Tokens.rounding.extraLarge
    readonly property real actionsWidth: Tokens.sizes.launcher.itemWidth * 0.55

    property var actionEntry: null
    readonly property bool actionsOpen: actionEntry !== null
    property real listShift: actionsOpen ? -(actionsWidth + Tokens.spacing.large) / 2 : 0

    implicitWidth: listWrapper.width + padding * 2 + (actionsOpen ? actionsWidth + Tokens.spacing.large : 0)

    Behavior on implicitWidth {
        Anim {}
    }

    Behavior on listShift {
        Anim {}
    }
    implicitHeight: search.height + listWrapper.height + padding + search.anchors.bottomMargin

    Item {
        id: listWrapper

        implicitWidth: list.width
        implicitHeight: list.height + root.padding

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: root.listShift
        anchors.bottom: search.top
        anchors.bottomMargin: root.padding

        ContentList {
            id: list

            content: root
            screenState: root.screenState
            panels: root.panels
            maxHeight: root.maxHeight - search.implicitHeight - root.padding * 3
            search: search
            padding: root.padding
            rounding: root.rounding

            onActionsRequested: entry => {
                root.actionEntry = entry;
                actionsPanel.currentIndex = 0;
            }
        }
    }

    ActionsPanel {
        id: actionsPanel

        width: root.actionsOpen ? root.actionsWidth : 0
        entry: root.actionEntry
        anchors.left: listWrapper.right
        anchors.leftMargin: Tokens.spacing.large
        anchors.top: listWrapper.top
        anchors.topMargin: root.padding
        height: listWrapper.height - root.padding
        opacity: root.actionsOpen ? 1 : 0
        visible: opacity > 0.01

        transform: [
            Translate {
                x: root.actionsOpen ? 0 : -Tokens.spacing.large

                Behavior on x {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            },
            Scale {
                origin.x: 0
                origin.y: 0
                xScale: root.actionsOpen ? 1 : 0.96
                yScale: root.actionsOpen ? 1 : 0.96

                Behavior on xScale {
                    Anim {}
                }
                Behavior on yScale {
                    Anim {}
                }
            }
        ]

        Behavior on width {
            Anim {}
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        onActionTriggered: {
            root.actionEntry = null;
            root.screenState.launcher = false;
        }
    }

    SearchBar {
        id: search

        objectName: "launcherSearch"

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.padding
        anchors.bottomMargin: CUtils.clamp(root.padding - Config.border.thickness, 0, root.padding)

        topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
        bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

        placeholderText: Tr.tr("Type \"%1\" for commands").arg(GlobalConfig.launcher.actionPrefix)

        onAccepted: {
            if (root.actionsOpen) {
                actionsPanel.activate();
                return;
            }

            const currentItem = list.currentList?.currentItem;
            if (currentItem) {
                if (list.showWallpapers) {
                    if (Colours.scheme === "dynamic" && currentItem.modelData.path !== Wallpapers.actualCurrent)
                        Wallpapers.previewColourLock = true;
                    Wallpapers.setWallpaper(currentItem.modelData.path);
                    root.screenState.launcher = false;
                } else if (text.startsWith(GlobalConfig.launcher.actionPrefix)) {
                    if (text.startsWith(`${GlobalConfig.launcher.actionPrefix}calc `))
                        currentItem.onClicked();
                    else
                        currentItem.modelData.onClicked(list.currentList);
                } else {
                    Apps.launch(currentItem.modelData);
                    root.screenState.launcher = false;
                }
            }
        }

        Keys.onUpPressed: {
            if (root.actionsOpen)
                actionsPanel.decrement();
            else
                list.currentList?.decrementCurrentIndex();
        }
        Keys.onDownPressed: {
            if (root.actionsOpen)
                actionsPanel.increment();
            else
                list.currentList?.incrementCurrentIndex();
        }
        Keys.onEscapePressed: {
            if (root.actionsOpen) {
                root.actionEntry = null;
                return;
            }
            root.screenState.launcher = false;
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Alt) {
                const cur = list.currentList?.currentItem;
                if (cur && cur.modelData?.actions?.length > 0) {
                    root.actionEntry = root.actionsOpen ? null : cur.modelData;
                    actionsPanel.currentIndex = 0;
                    event.accepted = true;
                }
                return;
            }

            if (!GlobalConfig.launcher.vimKeybinds)
                return;

            if (event.modifiers & Qt.ControlModifier) {
                if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
                    list.currentList?.incrementCurrentIndex();
                    event.accepted = true;
                } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
                    list.currentList?.decrementCurrentIndex();
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_Tab) {
                list.currentList?.incrementCurrentIndex();
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                list.currentList?.decrementCurrentIndex();
                event.accepted = true;
            }
        }

        Connections {
            function onTextChanged(): void {
                if (root.actionsOpen)
                    root.actionEntry = null;
            }

            target: search
        }

        Component.onCompleted: forceActiveFocus()

        Connections {
            function onLauncherChanged(): void {
                if (!root.screenState.launcher) {
                    search.text = "";
                    root.actionEntry = null;
                }
            }

            function onSessionChanged(): void {
                if (!root.screenState.session)
                    search.forceActiveFocus();
            }

            target: root.screenState
        }
    }
}
