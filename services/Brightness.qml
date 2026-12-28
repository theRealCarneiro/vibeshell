pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Quickshell não tem serviço de brilho; usa brightnessctl (pacote oficial).
Singleton {
    id: root

    property real value: NaN
    readonly property bool available: Number.isFinite(value)
    property real pending: NaN

    readonly property string iconName: {
        if (value < 0.34)
            return "display-brightness-low-symbolic";
        if (value < 0.67)
            return "display-brightness-medium-symbolic";
        return "display-brightness-high-symbolic";
    }

    function refresh() {
        if (!reader.running && !writer.running)
            reader.running = true;
    }

    function set(v: real) {
        value = Math.max(0.01, Math.min(1, v));
        pending = value;
        if (!writer.running)
            flush();
    }

    function flush() {
        if (!Number.isFinite(pending))
            return;
        writer.command = ["brightnessctl", "-q", "-c", "backlight", "set", `${Math.round(pending * 100)}%`];
        pending = NaN;
        writer.running = true;
    }

    Component.onCompleted: refresh()

    Process {
        id: reader

        command: ["brightnessctl", "-m", "-c", "backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                // dispositivo,classe,atual,pct%,máximo
                const parts = text.trim().split(",");
                const current = Number(parts[2]);
                const max = Number(parts[4]);
                root.value = max > 0 ? current / max : NaN;
            }
        }
    }

    Process {
        id: writer

        onExited: root.flush()
    }
}
