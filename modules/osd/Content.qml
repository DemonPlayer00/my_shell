pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import M3Shapes
import Quickshell.Services.Pipewire
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    required property Brightness.Monitor monitor
    required property ScreenState screenState

    required property real volume
    required property bool muted
    required property real sourceVolume
    required property bool sourceMuted
    required property real brightness

    readonly property bool showMicrophone: Config.osd.enableMicrophone && (!Config.osd.enableBrightness || !root.screenState.session)
    readonly property int indicatorSize: Tokens.sizes.bar.innerWidth - Tokens.padding.small
    readonly property int rowSliderWidth: 160
    readonly property int rowSliderHeight: 32

    implicitWidth: layout.implicitWidth + Tokens.padding.large + layout.anchors.horizontalCenterOffset * 2
    implicitHeight: layout.implicitHeight + Tokens.padding.large * 2

    ColumnLayout {
        id: layout

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: CUtils.clamp(Tokens.padding.large - Config.border.thickness, 0, Tokens.padding.large) / 2
        spacing: Tokens.spacing.small

        SectionHeader {
            text: Tr.tr("Speakers")
        }

        Repeater {
            model: Audio.sinks

            DeviceRow {
                required property PwNode modelData

                Layout.fillWidth: true
                node: modelData
                selected: modelData.id === Audio.sink?.id

                onSelectRequested: Audio.setAudioSink(modelData)
                onVolumeMoved: value => Audio.setSinkVolume(modelData, value)
                onMuteRequested: Audio.toggleNodeMuted(modelData)
            }
        }

        SectionHeader {
            visible: root.showMicrophone && Audio.sources.length > 0
            text: Tr.tr("Microphone")
        }

        Repeater {
            model: Audio.sources

            DeviceRow {
                required property PwNode modelData

                Layout.fillWidth: true
                visible: root.showMicrophone
                node: modelData
                selected: Audio.source?.id === modelData.id
                isInput: true

                onSelectRequested: Audio.setAudioSource(modelData)
                onVolumeMoved: value => Audio.setSourceVolumeFor(modelData, value)
                onMuteRequested: Audio.toggleNodeMuted(modelData)
            }
        }

        SectionHeader {
            visible: Config.osd.enableBrightness
            text: Tr.tr("Backlight")
        }

        RowLayout {
            visible: Config.osd.enableBrightness
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Item {
                implicitWidth: root.indicatorSize
                implicitHeight: root.indicatorSize

                MaterialIcon {
                    anchors.centerIn: parent
                    text: `brightness_${(Math.round(root.brightness * 6) + 1)}`
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.small
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: root.monitor?.modelData.name ?? Tr.tr("Built-in display")
                elide: Text.ElideRight
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurface
            }

            FilledSlider {
                Layout.preferredWidth: root.rowSliderWidth
                Layout.preferredHeight: root.rowSliderHeight
                implicitWidth: root.rowSliderWidth
                implicitHeight: root.rowSliderHeight
                icon: `brightness_${(Math.round(value * 6) + 1)}`
                value: root.brightness
                onMoved: root.monitor?.setBrightness(value)

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

                    onWheel: event => {
                        // 读 monitor 的实时值：外部（如 brightnessctl）改过亮度时，
                        // OSD 缓存的 root.brightness 可能滞后
                        const step = GlobalConfig.services.brightnessIncrement;
                        const current = root.monitor?.brightness ?? root.brightness;
                        const next = Math.max(0, Math.min(1, current + (event.angleDelta.y > 0 ? step : -step)));
                        root.monitor?.setBrightness(next);
                    }
                }
            }
        }
    }


    component DeviceRow: RowLayout {
        id: row

        required property PwNode node

        property bool selected
        property bool isInput: false
        property int indicatorShape: MaterialShape.Circle

        readonly property bool muted: node.audio?.muted ?? false
        opacity: muted ? 0.5 : 1

        Behavior on opacity {
            Anim {}
        }

        readonly property var shapeList: [
            MaterialShape.Slanted, MaterialShape.Oval, MaterialShape.Pill,
            MaterialShape.Triangle, MaterialShape.Arrow, MaterialShape.Diamond,
            MaterialShape.Pentagon, MaterialShape.Gem, MaterialShape.VerySunny,
            MaterialShape.Sunny, MaterialShape.Cookie4Sided, MaterialShape.Cookie6Sided,
            MaterialShape.Cookie7Sided, MaterialShape.Cookie9Sided, MaterialShape.Cookie12Sided,
            MaterialShape.Clover4Leaf, MaterialShape.SoftBurst, MaterialShape.Ghostish
        ]

        signal selectRequested()
        signal volumeMoved(real value)
        signal muteRequested()

        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        function randomiseShape(): void {
            indicatorShape = shapeList[Math.floor(Math.random() * shapeList.length)];
        }

        onSelectedChanged: {
            if (selected && !isInput)
                randomiseShape();
        }

        Component.onCompleted: {
            if (selected && !isInput)
                randomiseShape();
        }

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: root.indicatorSize
            implicitHeight: root.indicatorSize

            MaterialShape {
                anchors.centerIn: parent
                implicitSize: root.indicatorSize

                color: row.selected ? Colours.palette.m3primary : Colours.layer(Colours.palette.m3outlineVariant, 2)
                scale: row.selected ? 2 / 3 : 1 / 4
                shape: row.selected ? row.indicatorShape : MaterialShape.Circle

                animationEasing: Tokens.anim.expressiveDefaultSpatial
                animationDuration: Tokens.anim.durations.expressiveDefaultSpatial * Tokens.anim.durations.scale

                Behavior on color {
                    CAnim {}
                }

                Behavior on scale {
                    Anim {}
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: event => {
                    if (event.button === Qt.MiddleButton)
                        row.muteRequested();
                    else
                        row.selectRequested();
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: row.node.description || row.node.name
            elide: Text.ElideRight
            font: Tokens.font.body.small
            color: row.selected ? Colours.palette.m3primary : Colours.palette.m3onSurface

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: event => {
                    if (event.button === Qt.MiddleButton)
                        row.muteRequested();
                    else
                        row.selectRequested();
                }
            }
        }

        FilledSlider {
            Layout.preferredWidth: root.rowSliderWidth
            Layout.preferredHeight: root.rowSliderHeight
            implicitWidth: root.rowSliderWidth
            implicitHeight: root.rowSliderHeight
            icon: row.isInput ? Icons.getMicVolumeIcon(value, row.node.audio?.muted ?? false) : Icons.getVolumeIcon(value, row.node.audio?.muted ?? false)
            value: row.node.audio?.volume ?? 0
            to: GlobalConfig.services.maxVolume
            onMoved: row.volumeMoved(value)
            onMiddleClicked: row.muteRequested()
            onKnobClicked: row.muteRequested()

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

                onWheel: event => {
                    const step = GlobalConfig.services.audioIncrement;
                    const max = GlobalConfig.services.maxVolume;
                    const current = row.node.audio?.volume ?? 0;
                    row.volumeMoved(Math.max(0, Math.min(max, current + (event.angleDelta.y > 0 ? step : -step))));
                }
            }
        }
    }

    component SectionHeader: StyledRect {
        property alias text: label.text

        Layout.fillWidth: true
        implicitHeight: label.implicitHeight + Tokens.padding.small * 2
        color: "transparent"

        StyledText {
            id: label

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Tokens.padding.medium
            anchors.rightMargin: Tokens.padding.medium
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
            elide: Text.ElideRight
        }
    }
}
