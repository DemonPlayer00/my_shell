pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Ime 1.0
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: root

    readonly property var panel: KimPanel
    readonly property bool hasCandidates: panel.candidates.length > 0
    readonly property bool hasPreedit: panel.preeditVisible && panel.preedit.length > 0

    implicitWidth: content.implicitWidth + Tokens.padding.medium * 2
    implicitHeight: content.implicitHeight + Tokens.padding.small * 2
    radius: Tokens.rounding.large
    color: Colours.tPalette.m3surfaceContainer
    border.width: 1
    border.color: Colours.tPalette.m3outlineVariant

    scale: panel.visible ? 1 : 0.94
    opacity: panel.visible ? 1 : 0

    Behavior on implicitWidth {
        Anim {
            type: Anim.FastSpatial
        }
    }
    Behavior on implicitHeight {
        Anim {
            type: Anim.FastSpatial
        }
    }
    Behavior on scale {
        Anim {
            type: Anim.FastSpatial
        }
    }
    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: Tokens.padding.small
        spacing: Tokens.spacing.small

        StyledText {
            Layout.fillWidth: true
            visible: root.hasPreedit
            text: panel.preedit
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.small
            horizontalAlignment: Text.AlignHCenter
        }

        Row {
            id: candidateRow

            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.extraSmall

            Repeater {
                model: panel.candidates

                delegate: StyledRect {
                    id: candidate

                    required property var modelData
                    required property int index

                    readonly property bool selected: index === panel.cursorIndex

                    implicitWidth: row.implicitWidth + Tokens.padding.small * 2
                    implicitHeight: row.implicitHeight + Tokens.padding.extraSmall * 2
                    radius: Tokens.rounding.full
                    color: selected ? Colours.palette.m3primary : "transparent"

                    Behavior on color {
                        CAnim {}
                    }

                    Row {
                        id: row

                        anchors.centerIn: parent
                        spacing: Tokens.spacing.extraSmall

                        StyledText {
                            visible: text.length > 0
                            text: candidate.modelData.label ?? ""
                            color: candidate.selected ? Colours.palette.m3onPrimary : Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.label.small
                        }

                        StyledText {
                            text: candidate.modelData.text ?? ""
                            color: candidate.selected ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                            font: Tokens.font.body.medium
                        }
                    }

                    StateLayer {
                        anchors.fill: parent
                        onClicked: panel.selectCandidate(candidate.index)
                    }
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.extraSmall
            visible: panel.hasPrev || panel.hasNext

            Item {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                Layout.alignment: Qt.AlignVCenter
                visible: panel.hasPrev

                StateLayer {
                    anchors.fill: parent
                    radius: Tokens.rounding.full
                    onClicked: panel.pageUp()
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "chevron_left"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.small
                }
            }

            StyledText {
                text: panel.hasCandidates ? ((panel.cursorIndex + 1) + " / " + panel.candidates.length) : ""
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.small
            }

            Item {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                Layout.alignment: Qt.AlignVCenter
                visible: panel.hasNext

                StateLayer {
                    anchors.fill: parent
                    radius: Tokens.rounding.full
                    onClicked: panel.pageDown()
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "chevron_right"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.small
                }
            }
        }
    }
}
