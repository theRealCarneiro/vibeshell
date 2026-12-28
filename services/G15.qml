pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Modos de energia e ventoinhas do Dell G15, via daemon do g15pc (scripts/g15.py).
Singleton {
    id: root

    readonly property var modes: [
        {
            id: "USTT_QUIET",
            label: "Silencioso",
            glyph: "\u263e"
        },
        {
            id: "USTT_BATTERYSAVER",
            label: "Economia",
            glyph: "\u{f007b}"
        },
        {
            id: "USTT_BALANCED",
            label: "Equilibrado",
            glyph: "\u25d0"
        },
        {
            id: "USTT_PERFORMANCE",
            label: "Desempenho",
            glyph: "\uf0e4"
        },
        {
            id: "USTT_FULLSPEED",
            label: "Máximo",
            glyph: "\u2724"
        },
        {
            id: "MANUAL",
            label: "Manual",
            glyph: "\uf462"
        }
    ]
    readonly property var gModeInfo: ({
            id: "G_MODE",
            label: "G-Mode",
            glyph: "G"
        })

    property bool available: false
    property string mode: ""
    property bool gMode: false
    property var cpuTemp: null
    property var gpuTemp: null
    property var fan1Rpm: null
    property var fan2Rpm: null
    property int fan1Boost: 0
    property int fan2Boost: 0
    // Modo pedido e ainda não confirmado pelo daemon (a troca leva ~1s).
    property string pendingMode: ""
    // Com o popup aberto, atualiza mais rápido.
    property bool watching: false

    readonly property var current: mode === "G_MODE" ? gModeInfo : (modes.find(m => m.id === mode) ?? null)
    readonly property bool busy: action.running

    function setMode(id: string) {
        pendingMode = id;
        run(["mode", id]);
    }

    function toggleGMode() {
        setMode(gMode ? "USTT_BALANCED" : "G_MODE");
    }

    function setFanBoost(fan: int, value: int) {
        run([`fan${fan}`, String(Math.round(value))]);
    }

    function run(args: var) {
        if (action.running)
            return;
        action.command = ["python3", Quickshell.shellPath("scripts/g15.py"), ...args];
        action.running = true;
    }

    function apply(output: string) {
        let data = null;
        try {
            data = JSON.parse(output);
        } catch (e) {}
        available = data?.available ?? false;
        pendingMode = "";
        if (!available)
            return;
        mode = data.mode;
        gMode = data.g_mode;
        cpuTemp = data.cpu_temp;
        gpuTemp = data.gpu_temp;
        fan1Rpm = data.fan1_rpm;
        fan2Rpm = data.fan2_rpm;
        fan1Boost = data.fan1_boost ?? 0;
        fan2Boost = data.fan2_boost ?? 0;
    }

    Process {
        id: poll

        command: ["python3", Quickshell.shellPath("scripts/g15.py"), "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!action.running)
                    root.apply(text);
            }
        }
    }

    Process {
        id: action

        stdout: StdioCollector {
            onStreamFinished: root.apply(text)
        }
    }

    Timer {
        interval: (root.watching ? 2 : Config.g15.interval_seconds) * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!poll.running && !action.running)
                poll.running = true;
        }
    }
}
