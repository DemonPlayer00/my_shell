pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.components.effects
import qs.services
import qs.utils

ColumnLayout {
    id: root

    required property PopoutState popouts

    property var entries: []
    property bool loading: false
    property bool thumbReady: false
    property bool deleting: false
    property string lastText: ""
    property string armedLine: ""
    property bool clearArmed: false
    readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME") || (Paths.home + "/.cache")
    readonly property string cliphistDb: cacheHome + "/cliphist/db"

    readonly property string thumbScript: `dir=/tmp/caelestia-clip
mkdir -p "$dir/thumbs"
cliphist list | head -n 64 | while IFS=$'\t' read -r id preview; do
    case "$preview" in
    "[[ binary data"*)
        printf '%s\t%s\n' "$id" "$preview" | cliphist decode > "$dir/$id.bin" 2>/dev/null || continue
        mime=$(file -b --mime-type "$dir/$id.bin")
        case "$mime" in
        image/*)
            magick "$dir/$id.bin" -thumbnail '128x128^' -gravity center -extent 128x128 "$dir/thumbs/$id.png" 2>/dev/null
            ;;
        video/*)
            ffmpeg -y -loglevel error -i "$dir/$id.bin" -frames:v 1 -vf 'scale=128:128:force_original_aspect_ratio=decrease,pad=128:128:(ow-iw)/2:(oh-ih)/2' "$dir/thumbs/$id.png" 2>/dev/null
            ;;
        esac
        ;;
    esac
done`

    width: 380
    spacing: Tokens.spacing.extraSmall

    function refresh(): void {
        if (listProc.running || deleting)
            return;
        loading = true;
        listProc.running = true;
    }

    function parse(text: string): var {
        const out = [];
        const lines = text.split("\n").filter(l => l.trim().length > 0).slice(0, 64);
        for (const line of lines) {
            const tab = line.indexOf("\t");
            if (tab < 0)
                continue;

            const id = line.slice(0, tab);
            const raw = line.slice(tab + 1);
            const binary = raw.startsWith("[[ binary data");
            const kind = !binary ? "" : /\b(mp4|webm|mkv|mov|avi)\b/i.test(raw) ? "video" : /\b(png|jpe?g|webp|gif|bmp|tiff|heic|avif)\b/i.test(raw) ? "image" : "file";

            out.push({
                id: id,
                line: line,
                binary: binary,
                mime: kind,
                label: kind === "video" ? Tr.tr("Video") : kind === "image" ? Tr.tr("Image") : kind === "file" ? Tr.tr("Files") : "",
                preview: binary ? "" : raw,
                thumb: binary ? "/tmp/caelestia-clip/thumbs/" + id + ".png" : ""
            });
        }
        return out;
    }

    function b64(s: string): string {
        return Qt.btoa(unescape(encodeURIComponent(s)));
    }

    function copy(line: string): void {
        Quickshell.execDetached(["sh", "-c", "printf '%s' '" + b64(line) + "' | base64 -d | cliphist decode | wl-copy"]);
        popouts.hasCurrent = false;
    }

    function remove(line: string): void {
        if (deleteProc.running)
            return;
        deleting = true;
        deleteProc.payload = b64(line);
        deleteProc.running = true;
    }

    Process {
        id: listProc

        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                if (text === root.lastText && text.length > 0)
                    return;

                root.lastText = text;
                root.thumbReady = false;
                root.entries = root.parse(text);
                if (root.entries.length > 0)
                    thumbProc.running = true;
                else
                    root.thumbReady = true;
            }
        }
    }

    Process {
        id: thumbProc

        command: ["sh", "-c", root.thumbScript]
        onExited: root.thumbReady = true
    }

    Process {
        id: deleteProc

        property string payload: ""

        command: ["sh", "-c", "printf '%s' '" + payload + "' | base64 -d | cliphist delete"]
        onExited: code => {
            root.deleting = false;
            if (code === 0) {
                root.lastText = "";
                root.refresh();
            }
        }
    }

    Process {
        id: clearProc

        command: ["sh", "-c", "cliphist wipe && rm -rf /tmp/caelestia-clip"]
        onExited: code => {
            if (code === 0) {
                root.entries = [];
                root.lastText = "";
                root.thumbReady = true;
                root.refresh();
            }
        }
    }

    Timer {
        id: clearArmTimer

        interval: 2500
        onTriggered: root.clearArmed = false
    }

    FileView {
        path: root.cliphistDb
        watchChanges: true
        onFileChanged: {
            if (root.visible)
                root.refresh();
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: Tokens.padding.medium
        Layout.leftMargin: Tokens.padding.extraSmall
        Layout.rightMargin: Tokens.padding.extraSmall
        spacing: Tokens.spacing.small

        StyledText {
            Layout.fillWidth: true
            text: Tr.tr("Clipboard")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        Item {
            id: clearButton

            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            implicitWidth: 36
            implicitHeight: 36

            Rectangle {
                anchors.fill: parent
                radius: Tokens.rounding.full
                color: root.clearArmed ? Colours.tPalette.m3primaryContainer : "transparent"
            }

            MaterialIcon {
                anchors.centerIn: parent
                text: "cleaning_services"
                fill: root.clearArmed ? 1 : 0
                color: root.clearArmed ? Colours.palette.m3primary : clearHover.hovered ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.small
            }

            HoverHandler {
                id: clearHover
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (root.clearArmed) {
                        root.clearArmed = false;
                        clearArmTimer.stop();
                        clearProc.running = true;
                    } else {
                        root.armedLine = "";
                        root.clearArmed = true;
                        clearArmTimer.restart();
                    }
                }
            }
        }
    }

    StyledText {
        visible: root.entries.length === 0
        Layout.fillWidth: true
        Layout.topMargin: Tokens.spacing.small
        Layout.bottomMargin: Tokens.spacing.small
        horizontalAlignment: Text.AlignHCenter
        text: root.loading ? Tr.tr("Loading…") : Tr.tr("Clipboard is empty")
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.small
    }

    ListView {
        id: list

        visible: root.entries.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 420)
        clip: true
        spacing: Tokens.spacing.extraSmall
        model: root.entries
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
            id: entry

            required property var modelData

            readonly property bool armed: root.armedLine === modelData.line

            width: list.width
            implicitHeight: row.implicitHeight + Tokens.padding.small * 2

            Rectangle {
                anchors.fill: parent
                radius: Tokens.rounding.medium
                color: hover.hovered ? Colours.tPalette.m3surfaceContainerHigh : "transparent"
            }

            HoverHandler {
                id: hover
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    root.armedLine = "";
                    root.clearArmed = false;
                    root.copy(entry.modelData.line);
                }
            }

            RowLayout {
                id: row

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Tokens.padding.small
                anchors.rightMargin: Tokens.padding.extraSmall
                spacing: Tokens.spacing.small

                Rectangle {
                    visible: entry.modelData.binary
                    implicitWidth: 64
                    implicitHeight: 64
                    radius: Tokens.rounding.medium
                    color: Colours.tPalette.m3surfaceContainerHigh
                    clip: true

                    Rectangle {
                        id: thumbMask

                        anchors.fill: parent
                        radius: Tokens.rounding.medium
                        color: "white"
                        visible: false
                        layer.enabled: true
                    }

                    Image {
                        id: thumb

                        anchors.fill: parent
                        asynchronous: true
                        cache: false
                        fillMode: Image.PreserveAspectCrop
                        source: entry.modelData.binary && root.thumbReady ? "file://" + entry.modelData.thumb : ""
                        layer.enabled: true
                        layer.effect: Mask {
                            maskSource: thumbMask
                        }
                    }

                    MaterialIcon {
                        anchors.centerIn: parent
                        visible: thumb.status !== Image.Ready
                        text: entry.modelData.mime.startsWith("video") ? "movie" : entry.modelData.mime.startsWith("image") ? "image" : "draft"
                        color: Colours.palette.m3onSurfaceVariant
                        fontStyle: Tokens.font.icon.large
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.extraSmall

                    StyledText {
                        visible: entry.modelData.binary
                        text: entry.modelData.label
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.body.small
                    }

                    StyledText {
                        visible: !entry.modelData.binary
                        Layout.fillWidth: true
                        text: entry.modelData.preview
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        color: Colours.palette.m3onSurface
                        font: Tokens.font.body.small
                    }
                }

                Item {
                    Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                    implicitWidth: 36
                    implicitHeight: 36

                    Rectangle {
                        anchors.fill: parent
                        radius: Tokens.rounding.full
                        color: entry.armed ? Colours.tPalette.m3primaryContainer : "transparent"
                    }

                    MaterialIcon {
                        id: deleteIcon

                        anchors.centerIn: parent
                        text: "delete"
                        fill: entry.armed ? 1 : 0
                        color: entry.armed ? Colours.palette.m3primary : deleteHover.hovered ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                        fontStyle: Tokens.font.icon.small
                    }

                    HoverHandler {
                        id: deleteHover
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (entry.armed) {
                                root.armedLine = "";
                                root.remove(entry.modelData.line);
                            } else {
                                root.clearArmed = false;
                                root.armedLine = entry.modelData.line;
                                armTimer.restart();
                            }
                        }
                    }

                }
            }
        }
    }

    Timer {
        id: armTimer

        interval: 2500
        onTriggered: root.armedLine = ""
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: {
            root.armedLine = "";
            root.clearArmed = false;
        }
    }

    Component.onCompleted: refresh()
    onVisibleChanged: {
        root.armedLine = "";
        root.clearArmed = false;
        if (visible)
            refresh();
    }

}
