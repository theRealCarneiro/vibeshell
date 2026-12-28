pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property var bar: ({
        height: 42,
        left: [],
        center: ["workspaces"],
        right: ["clock", "quickStats", "controlCenter"]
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

    readonly property var controlCenter: ({
        wifi: {
            settings_command: "nm-connection-editor"
        },
        bluetooth: {
            settings_command: "blueman-manager"
        },
        audio: {
            settings_command: "pavucontrol -t 3"
        },
        input: {
            settings_command: "pavucontrol -t 4"
        }
    })
}
