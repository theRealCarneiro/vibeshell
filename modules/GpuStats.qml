import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services
import qs.modules.stats

// Uso e temperatura da GPU. Consulta a NVIDIA só em D0, com pausa quando ela está ociosa.
BarModule {
    id: root

    readonly property int columnWidth: 176
    readonly property int columnSpacing: 12

    padH: 12
    clickable: true
    onClicked: {
        SysStats.watchNvidia();
        popup.toggle();
    }

    StatMetric {
        anchors.verticalCenter: parent.verticalCenter
        iconName: "gpu-symbolic"
        value: Number.isFinite(SysStats.gpuPercent) ? SysStats.formatPercent(SysStats.gpuPercent) : "…"
        temp: SysStats.formatTemp(SysStats.gpuTempShown)
        tempColor: SysStats.tempColor(SysStats.gpuTempShown)
    }

    BarPopup {
        id: popup

        anchorItem: root

        ColumnLayout {
            width: 2 * root.columnWidth + root.columnSpacing
            spacing: 12

            RowLayout {
                spacing: root.columnSpacing
                uniformCellSizes: true
                Layout.fillWidth: true

                StatCard {
                    iconName: "gpu-symbolic"
                    title: "RTX 3060"
                    lines: SysStats.nvidiaLines()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                StatCard {
                    iconName: "gpu-symbolic"
                    title: "Radeon"
                    lines: SysStats.amdLines()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }

            RowLayout {
                spacing: root.columnSpacing
                uniformCellSizes: true
                Layout.fillWidth: true

                StatCard {
                    glyph: SysStats.tempGlyph(SysStats.gpuTemp)
                    title: "Sensor GPU"
                    lines: [SysStats.formatTemp(SysStats.gpuTemp), `ventoinha ${SysStats.formatRpm(SysStats.boardFan)}`]
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                StatCard {
                    glyph: SysStats.tempGlyph(SysStats.ambientTemp)
                    title: "Ambiente"
                    lines: [SysStats.formatTemp(SysStats.ambientTemp), Number.isFinite(SysStats.wifiTemp) ? `Wi-Fi ${SysStats.formatTemp(SysStats.wifiTemp)}` : ""]
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }
        }
    }
}
