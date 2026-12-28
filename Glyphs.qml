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
            "memory-symbolic": "\uf233",
            "media-flash-symbolic": "\u21c4",
            "drive-removable-media-symbolic": "\uf1c0",
            "drive-harddisk-symbolic": "\uf0a0",
            "network-transmit-receive-symbolic": "\u21c5",

            // rede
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

            // bateria (Font Awesome; carregando = raio)
            "battery-full-symbolic": "\uf240",
            "battery-good-symbolic": "\uf241",
            "battery-medium-symbolic": "\uf242",
            "battery-low-symbolic": "\uf243",
            "battery-caution-symbolic": "\uf244",
            "battery-full-charging-symbolic": "\uf0e7",
            "battery-good-charging-symbolic": "\uf0e7",
            "battery-medium-charging-symbolic": "\uf0e7",
            "battery-low-charging-symbolic": "\uf0e7",
            "battery-caution-charging-symbolic": "\uf0e7",
            "battery-missing-symbolic": "\uf244",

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

    readonly property string chevronRight: "\uf460"
    readonly property string chevronDown: "\uf47c"

    function get(name: string): string {
        return map[name] ?? "";
    }
}
