pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Havit H2015 Pro via havit-slop-control (scripts/havit.py).
Singleton {
    id: root

    readonly property var eqPresets: ["Clássica", "Jazz", "Rock", "Folk", "Pop", "Personalizada"]
    readonly property var eqFreqs: [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
    // Curvas fixas dos presets 0..4, iguais às do app.
    readonly property var eqFixed: [
        [-1, -1, -1, -1, -1, -1, -7, -7, -7, -9],
        [-2, -2, -2, 1, 1, 1, -2, -1, 1, 1],
        [3, 0, -4, 3, -2, 0, 1, 3, 5, 5],
        [1, 2, -2, -4, -2, -2, -4, 0, 5, 2],
        [3, 1, -1, -4, -6, -6, -4, -1, 0, 2]
    ]
    readonly property var effects: ["Efeito 1", "Efeito 2", "Efeito 3", "Efeito 4"]

    property bool available: false
    property bool online: false
    property bool loaded: false
    property int battery: 0
    property bool charging: false
    property int eqId: 0
    property var customEq: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property int effect: 0
    property bool surround: false
    property bool monitor: false
    property int monitorVol: 100
    property string error: ""
    property bool watching: false

    readonly property var shownEq: eqId < 5 ? eqFixed[eqId] : customEq
    readonly property bool busy: action.running || queue.length > 0

    property var queue: []

    function write(args: var, local: var) {
        if (local)
            local();
        queue = [...queue, args];
        next();
    }

    function setEq(id: int) {
        write(["eq", String(id)], () => eqId = id);
    }

    function setBand(index: int, value: int) {
        const next = shownEq.slice();
        next[index] = value;
        write(["custom", ...next.map(v => String(v))], () => {
            customEq = next;
            eqId = 5;
        });
    }

    function resetEq() {
        write(["custom", "0", "0", "0", "0", "0", "0", "0", "0", "0", "0"], () => {
            customEq = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
            eqId = 5;
        });
    }

    function setEffect(id: int) {
        write(["effect", String(id)], () => effect = id);
    }

    function setSurround(on: bool) {
        write(["surround", on ? "1" : "0"], () => surround = on);
    }

    function setMonitor(on: bool, volume: int) {
        write(["monitor", on ? "1" : "0", String(volume)], () => {
            monitor = on;
            monitorVol = volume;
        });
    }

    function refresh() {
        if (!poll.running && !busy)
            poll.running = true;
    }

    function next() {
        if (action.running || queue.length === 0)
            return;
        action.command = ["python3", Quickshell.shellPath("scripts/havit.py"), ...queue[0]];
        queue = queue.slice(1);
        action.running = true;
    }

    function apply(output: string) {
        let data = null;
        try {
            data = JSON.parse(output);
        } catch (e) {}
        available = data?.available ?? false;
        online = data?.online ?? false;
        error = data?.error ?? "";
        if (!online)
            return;
        battery = data.battery;
        charging = data.charging;
        if (data.eq === undefined)
            return;
        loaded = true;
        eqId = data.eq.id;
        customEq = data.eq.custom;
        effect = data.effect;
        surround = data.surround;
        monitor = data.monitor;
        monitorVol = data.monitor_vol;
    }

    Process {
        id: poll

        command: ["python3", Quickshell.shellPath("scripts/havit.py"), root.watching ? "status" : "bar"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.busy)
                    return;
                if (root.watching) {
                    root.apply(text);
                } else {
                    // A barra só precisa da bateria.
                    let data = null;
                    try {
                        data = JSON.parse(text);
                    } catch (e) {}
                    const alt = data?.alt ?? "disconnected";
                    root.available = alt !== "disconnected";
                    root.online = alt === "discharging" || alt === "charging";
                    if (root.online) {
                        root.battery = data.percentage;
                        root.charging = alt === "charging";
                    }
                }
            }
        }
    }

    Process {
        id: action

        stdout: StdioCollector {
            onStreamFinished: {
                if (root.queue.length === 0)
                    root.apply(text);
            }
        }
        onRunningChanged: {
            if (!running)
                root.next();
        }
    }

    Timer {
        interval: (root.watching ? 5 : Config.havit.interval_seconds) * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
