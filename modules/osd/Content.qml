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

    implicitWidth: layout.implicitWidth + Tokens.padding.large + layout.anchors.horizontalCenterOffset * 2
    implicitHeight: layout.implicitHeight + Tokens.padding.large * 2

    ColumnLayout {
        id: layout

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: CUtils.clamp(Tokens.padding.large - Config.border.thickness, 0, Tokens.padding.large) / 2
        spacing: Tokens.spacing.small

        SectionHeader {
            text: Tr.tr("扬声器")
        }

        Repeater {
            model: Audio.sinks

            RowLayout {
                id: sinkRow

                required property PwNode modelData

                readonly property bool selected: modelData.id === Audio.sink?.id
                readonly property var shapeList: [
                    MaterialShape.Slanted, MaterialShape.Oval, MaterialShape.Pill,
                    MaterialShape.Triangle, MaterialShape.Arrow, MaterialShape.Diamond,
                    MaterialShape.Pentagon, MaterialShape.Gem, MaterialShape.VerySunny,
                    MaterialShape.Sunny, MaterialShape.Cookie4Sided, MaterialShape.Cookie6Sided,
                    MaterialShape.Cookie7Sided, MaterialShape.Cookie9Sided, MaterialShape.Cookie12Sided,
                    MaterialShape.Clover4Leaf, MaterialShape.SoftBurst, MaterialShape.Ghostish
                ]
                property int indicatorShape: MaterialShape.Circle

                function randomiseShape(): void {
                    indicatorShape = shapeList[Math.floor(Math.random() * shapeList.length)];
                }

                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                onSelectedChanged: {
                    if (selected)
                        randomiseShape();
                }

                Component.onCompleted: {
                    if (selected)
                        randomiseShape();
                }

                Item {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: Tokens.sizes.bar.innerWidth - Tokens.padding.small
                    implicitHeight: Tokens.sizes.bar.innerWidth - Tokens.padding.small

                    MaterialShape {
                        anchors.centerIn: parent
                        implicitSize: Tokens.sizes.bar.innerWidth - Tokens.padding.small

                        color: sinkRow.selected ? Colours.palette.m3primary : Colours.layer(Colours.palette.m3outlineVariant, 2)
                        scale: sinkRow.selected ? 2 / 3 : 1 / 4
                        shape: sinkRow.selected ? sinkRow.indicatorShape : MaterialShape.Circle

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
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Audio.setAudioSink(sinkRow.modelData)
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    text: sinkRow.modelData.description || sinkRow.modelData.name
                    elide: Text.ElideRight
                    font: Tokens.font.body.small
                    color: sinkRow.selected ? Colours.palette.m3primary : Colours.palette.m3onSurface

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Audio.setAudioSink(sinkRow.modelData)
                    }
                }

                FilledSlider {
                    Layout.preferredWidth: 160
                    Layout.preferredHeight: 32
                    implicitWidth: 160
                    implicitHeight: 32
                    icon: Icons.getVolumeIcon(value, sinkRow.modelData.audio?.muted ?? false)
                    value: sinkRow.modelData.audio?.volume ?? 0
                    to: GlobalConfig.services.maxVolume
                    onMoved: Audio.setSinkVolume(sinkRow.modelData, value)
                }
            }
        }

        SectionHeader {
            visible: root.showMicrophone && Audio.sources.length > 0
            text: Tr.tr("麦克风")
        }

        Repeater {
            model: Audio.sources

            RowLayout {
                id: sourceRow

                required property PwNode modelData

                readonly property bool selected: Audio.source?.id === modelData.id
                readonly property bool micMuted: modelData.audio?.muted ?? false

                Layout.fillWidth: true
                spacing: Tokens.spacing.small
                visible: root.showMicrophone

                Item {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: Tokens.sizes.bar.innerWidth - Tokens.padding.small
                    implicitHeight: Tokens.sizes.bar.innerWidth - Tokens.padding.small

                    MaterialShape {
                        anchors.centerIn: parent
                        implicitSize: Tokens.sizes.bar.innerWidth - Tokens.padding.small

                        color: sourceRow.selected ? Colours.palette.m3primary : Colours.layer(Colours.palette.m3outlineVariant, 2)
                        scale: sourceRow.selected ? 2 / 3 : 1 / 4
                        shape: MaterialShape.Circle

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
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Audio.setAudioSource(sourceRow.modelData)
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    text: sourceRow.modelData.description || sourceRow.modelData.name
                    elide: Text.ElideRight
                    font: Tokens.font.body.small
                    color: sourceRow.selected ? Colours.palette.m3primary : Colours.palette.m3onSurface

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Audio.setAudioSource(sourceRow.modelData)
                    }
                }

                FilledSlider {
                    Layout.preferredWidth: 160
                    Layout.preferredHeight: 32
                    implicitWidth: 160
                    implicitHeight: 32
                    icon: Icons.getMicVolumeIcon(value, sourceRow.micMuted)
                    value: sourceRow.modelData.audio?.volume ?? 0
                    to: GlobalConfig.services.maxVolume
                    onMoved: Audio.setSourceVolumeFor(sourceRow.modelData, value)
                }
            }
        }

        SectionHeader {
            visible: Config.osd.enableBrightness
            text: Tr.tr("背光")
        }

        RowLayout {
            visible: Config.osd.enableBrightness
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Item {
                implicitWidth: 20
                implicitHeight: 20

                MaterialIcon {
                    anchors.centerIn: parent
                    text: `brightness_${(Math.round(root.brightness * 6) + 1)}`
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.small
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: root.monitor?.modelData.name ?? Tr.tr("内置屏幕")
                elide: Text.ElideRight
                font: Tokens.font.body.small
                color: Colours.palette.m3onSurface
            }

            FilledSlider {
                Layout.preferredWidth: 160
                Layout.preferredHeight: 32
                implicitWidth: 160
                implicitHeight: 32
                icon: `brightness_${(Math.round(value * 6) + 1)}`
                value: root.brightness
                onMoved: root.monitor?.setBrightness(value)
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
