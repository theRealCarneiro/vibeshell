pragma Singleton
import QtQuick
import Quickshell

// Nomes de ícone freedesktop -> caracteres que existem na Cozette.
// Para achar outros: tools/cozette-glyphs.py <termo>
Singleton {
    readonly property var map: ({
            // sistema
            "system-shutdown-symbolic": "\u23fb",
            "package-x-generic-symbolic": "\uf187",
            "cpu-symbolic": "\uf2db",
            "gpu-symbolic": "\u{1f5b3}",
            "memory-symbolic": "\u25a4",
            "media-flash-symbolic": "\u21c4",
            "drive-removable-media-symbolic": "\uf1c0",
            "drive-harddisk-symbolic": "\uf0a0",
            "vpn-symbolic": "\uf023",
            "network-transmit-receive-symbolic": "\u21c5",

            // rede
            "network-wired-symbolic": "\uf6ff",
            "network-wireless-symbolic": "\uf1eb",
            "network-wireless-disabled-symbolic": "\uf1eb",
            "network-wireless-acquiring-symbolic": "\uf1eb",
            "network-wireless-offline-symbolic": "\uf1eb",
            "network-wireless-signal-excellent-symbolic": "\uf1eb",
            "network-wireless-signal-good-symbolic": "\uf1eb",
            "network-wireless-signal-ok-symbolic": "\uf1eb",
            "network-wireless-signal-weak-symbolic": "\uf1eb",
            "network-wireless-signal-none-symbolic": "\uf1eb",
            "bluetooth-active-symbolic": "\uf294",
            "bluetooth-disabled-symbolic": "\uf294",

            // áudio e tela
            "audio-volume-muted-symbolic": "\uf026",
            "audio-volume-low-symbolic": "\uf027",
            "audio-volume-medium-symbolic": "\uf027",
            "audio-volume-high-symbolic": "\uf028",
            "audio-speakers-symbolic": "\uf028",
            "audio-input-microphone-muted-symbolic": "\uf131",
            "audio-input-microphone-low-symbolic": "\uf130",
            "audio-input-microphone-medium-symbolic": "\uf130",
            "audio-input-microphone-high-symbolic": "\uf130",
            "audio-input-microphone-symbolic": "\uf130",
            "display-brightness-low-symbolic": "\uf185",
            "display-brightness-medium-symbolic": "\uf185",
            "display-brightness-high-symbolic": "\uf185",

            // clima
            "weather-clear-symbolic": "\u263c",
            "weather-clear-night-symbolic": "\u263e",
            "weather-few-clouds-symbolic": "\u2601",
            "weather-few-clouds-night-symbolic": "\u2601",
            "weather-overcast-symbolic": "\u2601",
            "weather-fog-symbolic": "\u2261",
            "weather-showers-scattered-symbolic": "\u2601",
            "weather-showers-symbolic": "\u2601",
            "weather-snow-symbolic": "\u2744",
            "weather-storm-symbolic": "\u26a1",
            "weather-severe-alert-symbolic": "\u26a0"
        })

    // Material Design, de 10% a 100%, como na waybar.
    readonly property var batteryLevels: ["\u{f007a}", "\u{f007b}", "\u{f007c}", "\u{f007d}", "\u{f007e}", "\u{f007f}", "\u{f0080}", "\u{f0081}", "\u{f0082}", "\u{f0079}"]
    readonly property string batteryCharging: "\u{f0084}"
    readonly property string batteryCritical: "\u{f0083}"
    readonly property string batteryUnknown: "\u{f0091}"

    function batteryLevel(percent: real): string {
        return batteryLevels[Math.max(0, Math.min(9, Math.floor(percent / 10)))];
    }

    readonly property string chevronRight: "\uf460"
    readonly property string chevronLeft: "\uf053"
    readonly property string chevronDown: "\uf47c"

    function get(name: string): string {
        return map[name] ?? "";
    }
}
