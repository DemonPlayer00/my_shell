pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services

Singleton {
    id: root

    property string previousSinkName: ""
    property string previousSourceName: ""

    property list<PwNode> sinks: []
    property list<PwNode> sources: []
    property list<PwNode> streams: []

    property var knownSinkIds: ({})
    property var knownSourceIds: ({})
    property bool autoSwitchReady: false

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property bool muted: !!sink?.audio?.muted
    readonly property real volume: sink?.audio?.volume ?? 0

    readonly property bool sourceMuted: !!source?.audio?.muted
    readonly property real sourceVolume: source?.audio?.volume ?? 0

    readonly property alias cava: cava
    readonly property alias beatTracker: beatTracker

    readonly property string feedbackSound: `${Quickshell.env("HOME")}/.local/share/caelestia/sounds/volume-wave.oga`
    property bool feedbackReady: false
    property string feedbackTarget: ""
    property bool feedbackDirty: false

    function playNow(): void {
        const cmd = ["pw-play"];
        if (feedbackTarget.length > 0)
            cmd.push("--target", feedbackTarget);
        cmd.push(feedbackSound);

        // Cut off the previous bubble before starting a fresh one.
        if (feedbackProc.running)
            feedbackProc.running = false;

        feedbackProc.command = cmd;
        feedbackProc.running = true;
    }

    function playFeedback(target: PwNode): void {
        // 只有真正可听的输出才给反馈：静音或音量为 0 时不发声
        const t = target ?? sink;
        if (!t || t.audio?.muted || !((t.audio?.volume ?? 0) > 0.0001))
            return;

        feedbackTarget = t.name ?? sink?.name ?? "";
        if (!feedbackReady)
            return;

        feedbackDirty = true;
        if (feedbackTimer.running)
            return;

        feedbackDirty = false;
        playNow();
        feedbackTimer.start();
    }

    onVolumeChanged: playFeedback(sink)

    function setNodeVolume(node: PwNode, newVolume: real, feedback = false): void {
        if (!node?.ready || !node.audio)
            return;

        // 保留静音状态：调节静音设备的音量不应自动恢复声音
        const volume = Math.max(0, Math.min(GlobalConfig.services.maxVolume, newVolume));
        node.audio.volume = volume;

        // Feedback always comes out of an output device: microphones/other
        // sources use the default sink; per-device sinks play on themselves,
        // while the default sink is already covered by onVolumeChanged.
        // 静音/零音量时不要有提示音。
        if (!feedback || volume <= 0.0001 || node.audio.muted)
            return;

        // 由该 sink 自己发声；虚拟 sink 会把声音混到所有输出。
        // 默认 sink 的音量变化已由 onVolumeChanged 触发反馈，避免重复。
        if (!node.isSink)
            playFeedback(sink);
        else if (node !== sink)
            playFeedback(node);
    }

    function setNodeMuted(node: PwNode, muted: bool): void {
        if (!node?.ready || !node.audio || node.audio.muted === muted)
            return;

        node.audio.muted = muted;

        // Only output devices play feedback, and only when the result is
        // audible:静音动作本身不发声；取消静音时由该设备自己发声。
        // 虚拟 sink（All sinks）通过它自己播放 → 所有输出设备都会响。
        if (!node.isSink)
            return;

        if (muted) {
            if (!root.isVirtualSink(node) && node !== sink)
                playFeedback(sink);
        } else if (node.audio.volume > 0.0001) {
            playFeedback(node);
        }
    }

    function toggleNodeMuted(node: PwNode): void {
        if (node?.ready && node.audio)
            setNodeMuted(node, !node.audio.muted);
    }

    function setVolume(newVolume: real): void {
        setNodeVolume(sink, newVolume);
    }

    function incrementVolume(amount: real): void {
        setVolume(volume + (amount || GlobalConfig.services.audioIncrement));
    }

    function decrementVolume(amount: real): void {
        setVolume(volume - (amount || GlobalConfig.services.audioIncrement));
    }

    function setSourceVolume(newVolume: real): void {
        setNodeVolume(source, newVolume);
    }

    function setSourceVolumeFor(node: PwNode, newVolume: real): void {
        setNodeVolume(node, newVolume);
    }

    function incrementSourceVolume(amount: real): void {
        setSourceVolume(sourceVolume + (amount || GlobalConfig.services.audioIncrement));
    }

    function decrementSourceVolume(amount: real): void {
        setSourceVolume(sourceVolume - (amount || GlobalConfig.services.audioIncrement));
    }

    function setAudioSink(newSink: PwNode): void {
        Pipewire.preferredDefaultAudioSink = newSink;
    }

    function setAudioSource(newSource: PwNode): void {
        Pipewire.preferredDefaultAudioSource = newSource;
    }

    function cycleNextAudioOutput(): void {
        if (sinks.length === 0)
            return;

        const currentIndex = sinks.findIndex(s => s === sink);
        const nextIndex = (currentIndex + 1) % sinks.length;
        setAudioSink(sinks[nextIndex]);
    }

    function setSinkVolume(node: PwNode, newVolume: real): void {
        setNodeVolume(node, newVolume, true);
    }

    function setSinkMuted(node: PwNode, muted: bool): void {
        if (node?.ready && node.audio)
            node.audio.muted = muted;
    }

    function setStreamVolume(stream: PwNode, newVolume: real): void {
        if (stream?.ready && stream?.audio) {
            stream.audio.muted = false;
            stream.audio.volume = Math.max(0, Math.min(GlobalConfig.services.maxVolume, newVolume));
        }
    }

    function setStreamMuted(stream: PwNode, muted: bool): void {
        if (stream?.ready && stream?.audio) {
            stream.audio.muted = muted;
        }
    }

    function getStreamVolume(stream: PwNode): real {
        return stream?.audio?.volume ?? 0;
    }

    function getStreamMuted(stream: PwNode): bool {
        return !!stream?.audio?.muted;
    }

    function getStreamName(stream: PwNode): string {
        if (!stream)
            return Tr.trCtx("Unknown", "unknown audio stream");
        // Try application name first, then description, then name
        return stream.properties["application.name"] || stream.description || stream.name || Tr.trCtx("Unknown application", "unknown application audio stream");
    }

    function refreshNodes(): void {
        const newSinks = [];
        const newSources = [];
        const newStreams = [];

        for (const node of Pipewire.nodes.values) {
            if (!node.isStream) {
                if (node.isSink)
                    newSinks.push(node);
                else if (node.audio)
                    newSources.push(node);
            } else if (node.audio) {
                newStreams.push(node);
            }
        }

        const sinkIds = {};
        for (const node of newSinks)
            sinkIds[String(node.id)] = true;
        const sourceIds = {};
        for (const node of newSources)
            sourceIds[String(node.id)] = true;

        const sinksChanged = !root.sameNodeIds(root.knownSinkIds, sinkIds);
        const sourcesChanged = !root.sameNodeIds(root.knownSourceIds, sourceIds);
        root.knownSinkIds = sinkIds;
        root.knownSourceIds = sourceIds;

        root.sinks = newSinks;
        root.sources = newSources;
        root.streams = newStreams;

        // Device enumeration is asynchronous during shell startup. Wait until
        // the node set has been stable for a moment before applying the policy,
        // otherwise startup can steal the user's default sink.
        if (!root.autoSwitchReady) {
            autoSwitchSettle.restart();
            return;
        }

        if (sinksChanged || sourcesChanged)
            root.applyPreferredAudioDevices();
    }

    function sameNodeIds(a, b): bool {
        const ak = Object.keys(a);
        const bk = Object.keys(b);
        if (ak.length !== bk.length)
            return false;
        for (const key of ak) {
            if (!(key in b))
                return false;
        }
        return true;
    }

    function nodeName(node: PwNode): string {
        return String(node?.name ?? "").toLowerCase();
    }

    function isExternalAudio(node: PwNode): bool {
        const name = root.nodeName(node);
        // USB DACs/headsets and Bluetooth audio are external sound cards.
        // Internal HDA/PCI devices are the fallback.
        return name.includes("usb-") || name.includes("bluez_") || name.includes("bluetooth");
    }

    function isVirtualSink(node: PwNode): bool {
        return node?.isSink && root.nodeName(node).startsWith("virtual_");
    }

    function isPhysicalSink(node: PwNode): bool {
        const name = root.nodeName(node);
        return node?.isSink
            && name !== "virtual_combine_all_sinks"
            && !name.startsWith("auto_null")
            && !name.startsWith("dummy");
    }

    function isPhysicalSource(node: PwNode): bool {
        const name = root.nodeName(node);
        return node?.audio && !node.isSink
            && !name.includes(".monitor")
            && !name.startsWith("auto_null")
            && !name.startsWith("dummy");
    }

    function sinkRank(node: PwNode): int {
        if (!root.isPhysicalSink(node))
            return 99;
        if (root.isExternalAudio(node))
            return 0;
        return root.nodeName(node).includes("analog") ? 1 : 2;
    }

    function sourceRank(node: PwNode): int {
        if (!root.isPhysicalSource(node))
            return 99;
        if (root.isExternalAudio(node))
            return 0;
        return root.nodeName(node).includes("analog") ? 1 : 2;
    }

    function bestNode(nodes, rank): PwNode {
        let best = null;
        let bestRank = 99;
        for (const node of nodes) {
            const value = rank(node);
            if (value < bestRank) {
                best = node;
                bestRank = value;
            }
        }
        return best;
    }

    function applyPreferredAudioDevices(): void {
        const preferredSink = root.bestNode(root.sinks, root.sinkRank);
        if (preferredSink && preferredSink.id !== root.sink?.id)
            root.setAudioSink(preferredSink);

        const preferredSource = root.bestNode(root.sources, root.sourceRank);
        if (preferredSource && preferredSource.id !== root.source?.id)
            root.setAudioSource(preferredSource);
    }

    onSinkChanged: {
        if (!sink?.ready)
            return;

        const newSinkName = sink.description || sink.name || Tr.trCtx("Unknown device", "unknown audio device");

        if (previousSinkName && previousSinkName !== newSinkName && GlobalConfig.utilities.toasts.audioOutputChanged)
            Toaster.toast(Tr.tr("Audio output changed"), Tr.tr("Now using: %1").arg(newSinkName), "volume_up");

        previousSinkName = newSinkName;
    }

    onSourceChanged: {
        if (!source?.ready)
            return;

        const newSourceName = source.description || source.name || Tr.trCtx("Unknown device", "unknown audio device");

        if (previousSourceName && previousSourceName !== newSourceName && GlobalConfig.utilities.toasts.audioInputChanged)
            Toaster.toast(Tr.tr("Audio input changed"), Tr.tr("Now using: %1").arg(newSourceName), "mic");

        previousSourceName = newSourceName;
    }

    // Populate immediately: Pipewire.nodes may already be filled by the time this
    // lazily-loaded singleton is created, so onValuesChanged would never fire.
    Component.onCompleted: {
        refreshNodes();
        previousSinkName = sink?.description || sink?.name || Tr.trCtx("Unknown device", "unknown audio device");
        previousSourceName = source?.description || source?.name || Tr.trCtx("Unknown device", "unknown audio device");
        Qt.callLater(() => root.feedbackReady = true);
    }

    Connections {
        function onValuesChanged(): void {
            root.refreshNodes();
        }

        target: Pipewire.nodes
    }

    Timer {
        id: autoSwitchSettle

        interval: 4000
        repeat: false
        onTriggered: {
            // Baseline every device present at the end of startup; only later
            // hotplug events switch the default.
            const sinkIds = {};
            for (const node of root.sinks)
                sinkIds[String(node.id)] = true;
            const sourceIds = {};
            for (const node of root.sources)
                sourceIds[String(node.id)] = true;
            root.knownSinkIds = sinkIds;
            root.knownSourceIds = sourceIds;
            root.autoSwitchReady = true;
            root.applyPreferredAudioDevices();
        }
    }

    // Always track the current defaults so volume/mute bind even if the lists
    // momentarily lag behind the default node.
    PwObjectTracker {
        objects: [root.sink, root.source, ...root.sinks, ...root.sources, ...root.streams].filter(n => n)
    }

    Process {
        id: feedbackProc

        running: false
        command: []
    }

    Timer {
        id: feedbackTimer

        interval: 150
        repeat: true
        onTriggered: {
            if (root.feedbackDirty) {
                root.feedbackDirty = false;
                root.playNow();
            } else {
                feedbackTimer.stop();
            }
        }
    }

    CavaProvider {
        id: cava

        bars: GlobalConfig.services.visualiserBars
    }

    BeatTracker {
        id: beatTracker
    }

    IpcHandler {
        function cycleOutput(): void {
            root.cycleNextAudioOutput();
        }

        function toggleMute(): void {
            root.toggleNodeMuted(root.sink);
        }

        function toggleSourceMute(): void {
            root.toggleNodeMuted(root.source);
        }

        target: "audio"
    }
}
