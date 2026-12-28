pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property var bar: ({
        height: 46,
        left: ["cpu", "memory", "gpu", "storage"],
        center: ["workspaces"],
        right: ["devices", "tray", "clock", "controlCenter"]
    })

    // Dell G15 Power Control: precisa do daemon do g15pc rodando (socket em /tmp/g15.sock).
    readonly property var g15: ({
        interval_seconds: 5
    })

    // Havit H2015 Pro: precisa do havit-slop-control instalado.
    readonly property var havit: ({
        interval_seconds: 30
    })

    // Fallen Pantera: precisa do pantera-pro-linux instalado (/usr/lib/pantera-pro-linux).
    readonly property var pantera: ({
        interval_seconds: 30,
        max_dpi: 6400,
        settings_command: ["pantera-gtk"]
    })

    readonly property var tray: ({
        icon_size: 20,
        spacing: 10
    })

    readonly property var workspaces: ({
        icons: {
            empty: "◦",
            occupied: "●",
            active: "●",
            urgent: "\uf06a"
        }
    })

    readonly property var clock: ({
        // Formato do Qt: https://doc.qt.io/qt-6/qml-qtqml-qt.html#formatDateTime-method
        format: "HH:mm:ss",
        updates_path: "/tmp/updates_combined",
        updates_poll_seconds: 30,
        weather: {
            // Localização automática por IP (cache 24h em ~/.cache/vibeshell/weather-geo.json).
            // Para fixar manualmente, descomente:
            // latitude: -19.9167,
            // longitude: -43.9345,
            // location_name: "Belo Horizonte",
            refresh_minutes: 30
        }
    })

    readonly property var quickStats: ({
        interval_seconds: 2,
        disk: {
            // mounts: ["/", "/home"],
            // exclude: ["/boot/efi"],
        }
    })

    readonly property var peripherals: ({
        interval_seconds: 60,
        // Na pílula do control center: "full" (ícone, bateria e %), "compact" (ícone e %), "icons" (só o ícone),
        // "alerts" (só com bateria baixa ou carregando) ou "none". O módulo "peripherals" da barra
        // é uma pílula separada, no estilo de pill_style ("full" ou "compact").
        trigger_style: "compact",
        pill_style: "full",
        // No popup do control center aparecem sempre, ao lado da bateria, quando conectados.
        // command imprime uma linha JSON no formato custom do Waybar (text, alt, tooltip, class, percentage).
        // icon é um caractere da Cozette (tools/cozette-glyphs.py); action roda no clique.
        devices: [
            {
                name: "Mouse",
                icon: "\u{1f439}\uFE0E",
                command: ["pantera", "bar"],
                action: ["pantera-gtk"]
            },
            {
                name: "Fone",
                icon: "\uf025",
                command: ["havit", "bar"],
                action: ["havit-gtk"]
            },
            {
                name: "Teclado",
                icon: "\uf11c",
                command: ["kbd-settings", "bar"],
                action: ["kbd-settings", "gui"]
            }
        ]
    })

    readonly property var controlCenter: ({
        wifi: {
            settings_command: "sh -c 'command -v nm-gtk >/dev/null && exec nm-gtk --connections; exec python3 /home/gabriel/.config/quickshell/vibeshell/scripts/nm_gtk.py --connections'"
        },
        bluetooth: {
            settings_command: "blueman-manager"
        },
        vpn: {
            settings_command: "sh -c 'command -v nm-gtk >/dev/null && exec nm-gtk --connections; exec python3 /home/gabriel/.config/quickshell/vibeshell/scripts/nm_gtk.py --connections'"
        },
        audio: {
            settings_command: "pavucontrol -t 3"
        },
        input: {
            settings_command: "pavucontrol -t 4"
        }
    })
}
