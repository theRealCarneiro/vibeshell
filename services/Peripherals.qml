pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Bateria de periféricos lida de comandos externos no formato custom do Waybar:
// {"text": "35%", "alt": "discharging", "tooltip": "...", "class": ["discharging", "low"], "percentage": 35}
Singleton {
    id: root

    readonly property var devices: variants.instances

    readonly property bool anyConnected: devices.some(d => !d.disconnected)

    function forCommand(command: string): var {
        return devices.find(d => d.modelData.command[0] === command) ?? null;
    }

    function refresh() {
        for (const device of variants.instances)
            device.refresh();
    }

    Variants {
        id: variants

        model: Config.peripherals.devices

        delegate: Scope {
            id: device

            required property var modelData

            readonly property string name: modelData.name ?? ""
            readonly property string icon: modelData.icon ?? ""
            readonly property var action: modelData.action ?? null

            property string alt: "disconnected"
            property var classes: ["disconnected"]
            property real percentage: NaN
            property string label: ""
            property string tooltip: name

            readonly property bool disconnected: alt === "disconnected"
            readonly property bool offline: disconnected || alt === "offline"
            readonly property bool charging: alt === "charging"
            readonly property bool critical: classes.includes("critical")
            readonly property bool low: classes.includes("low")
            readonly property string batteryGlyph: {
                if (offline || isNaN(percentage))
                    return Glyphs.batteryUnknown;
                if (charging)
                    return Glyphs.batteryCharging;
                if (critical)
                    return Glyphs.batteryCritical;
                return Glyphs.batteryLevel(percentage);
            }

            property bool started: false

            function refresh() {
                if (!proc.running)
                    proc.running = true;
            }

            function apply(output: string) {
                let data = null;
                try {
                    data = JSON.parse(output.trim().split("\n").pop());
                } catch (e) {}
                if (data === null || typeof data !== "object") {
                    alt = "disconnected";
                    classes = ["disconnected"];
                    percentage = NaN;
                    label = "";
                    tooltip = `${name}: desconectado`;
                    return;
                }

                const cls = Array.isArray(data.class) ? data.class : (data.class ? [data.class] : []);
                const states = ["discharging", "charging", "offline", "disconnected"];
                alt = states.includes(data.alt) ? data.alt : (cls.find(c => states.includes(c)) ?? "discharging");
                classes = cls;
                percentage = typeof data.percentage === "number" ? data.percentage : NaN;
                // Alguns comandos já põem um ícone Nerd Font no texto; o ícone aqui é nosso.
                label = String(data.text ?? "").replace(/[\uE000-\uF8FF]|[\uDB80-\uDBFF][\uDC00-\uDFFF]/g, "").trim();
                tooltip = String(data.tooltip ?? name);
            }

            Process {
                id: proc

                command: {
                    const cmd = device.modelData.command;
                    if (cmd[0] === "kbd-settings")
                        return ["python3", Quickshell.shellPath("scripts/keyboard.py"), "exec", ...cmd];
                    // A porta serial do dongle só atende um cliente por vez.
                    if (cmd[0] === "havit")
                        return ["python3", Quickshell.shellPath("scripts/havit.py"), "bar"];
                    return cmd;
                }
                stdout: StdioCollector {}
                onStarted: device.started = true
                onRunningChanged: {
                    if (running)
                        return;
                    // Binário inexistente nem chega a iniciar.
                    device.apply(device.started ? stdout.text : "");
                    device.started = false;
                }
            }
        }
    }

    Timer {
        interval: Config.peripherals.interval_seconds * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
