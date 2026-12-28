pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Fallen Pantera via pantera-pro-linux (scripts/pantera.py). As configurações vêm da EEPROM,
// que só responde com o mouse acordado; dormindo, sobra a bateria e o último estado lido.
Singleton {
    id: root

    readonly property var ledModes: [
        {
            value: "off",
            label: "Desligado"
        },
        {
            value: "steady",
            label: "Fixo"
        },
        {
            value: "breathing",
            label: "Respirando"
        },
        {
            value: "neon",
            label: "Neon"
        },
        {
            value: "flow",
            label: "Fluxo"
        },
        {
            value: "colorful-breathing",
            label: "Arco-íris"
        },
        {
            value: "streaming",
            label: "Onda"
        }
    ]
    // Modos em que a cor escolhida aparece (os outros ciclam cores sozinhos).
    readonly property var coloredLedModes: ["steady", "breathing"]

    property bool available: false
    property bool online: false
    property bool awake: false
    property bool loaded: false
    property int battery: 0
    property bool charging: false
    property int polling: 0
    property int stages: 1
    property int current: 0
    property var dpi: []
    property var led: ({
            mode: "off",
            color: "ff0000",
            speed: 5,
            brightness: 10
        })
    property int lod: 1
    property int debounce: 4
    property bool motionSync: false
    property bool angleSnap: false
    property bool ripple: false
    property bool ledOffMoving: false
    property string error: ""
    property bool watching: false

    readonly property int currentDpi: dpi[current] ?? 0
    readonly property bool busy: action.running || queue.length > 0

    property var queue: []

    // Escrita otimista: o valor muda na hora e o estado lido depois confirma ou desfaz.
    function write(args: var, local: var) {
        if (local)
            local();
        queue = [...queue, args];
        next();
    }

    function setPolling(hz: int) {
        write(["polling", String(hz)], () => polling = hz);
    }

    function setStage(index: int) {
        write(["stage", String(index)], () => current = index);
    }

    function setStages(count: int) {
        write(["stages", String(count)], () => {
            stages = count;
            if (current >= count)
                current = 0;
        });
    }

    function setDpi(index: int, value: int) {
        write(["dpi", String(index), String(value)], () => {
            const list = dpi.slice();
            list[index] = value;
            dpi = list;
        });
    }

    function setLed(changes: var) {
        const updated = Object.assign({}, led, changes);
        write(["led", updated.mode, updated.color, String(updated.speed), String(updated.brightness)], () => led = updated);
    }

    function setOption(name: string, value: var) {
        const local = {
            lod: () => lod = value,
            debounce: () => debounce = value,
            motion_sync: () => motionSync = value,
            angle_snap: () => angleSnap = value,
            ripple: () => ripple = value,
            led_off_moving: () => ledOffMoving = value
        };
        write(["set", name, String(Number(value))], local[name]);
    }

    function refresh() {
        if (!poll.running && !busy)
            poll.running = true;
    }

    function next() {
        if (action.running || queue.length === 0)
            return;
        action.command = ["python3", Quickshell.shellPath("scripts/pantera.py"), ...queue[0]];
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
        awake = data?.awake ?? false;
        error = data?.error ?? "";
        if (!online)
            return;
        battery = data.battery;
        charging = data.charging;
        if (!awake)
            return;
        loaded = true;
        polling = data.polling ?? 0;
        stages = data.stages;
        current = data.current;
        dpi = data.dpi;
        led = data.led;
        lod = data.lod;
        debounce = data.debounce;
        motionSync = data.motion_sync;
        angleSnap = data.angle_snap;
        ripple = data.ripple;
        ledOffMoving = data.led_off_moving;
    }

    Process {
        id: poll

        command: ["python3", Quickshell.shellPath("scripts/pantera.py"), "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.busy)
                    root.apply(text);
            }
        }
    }

    Process {
        id: action

        stdout: StdioCollector {
            onStreamFinished: {
                // Só o estado depois da última escrita da fila vale; os do meio já estão velhos.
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
        interval: (root.watching ? 3 : Config.pantera.interval_seconds) * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
