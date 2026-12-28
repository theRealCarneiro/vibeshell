import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services
import qs.modules.stats

// Uso e temperatura da CPU. O clique abre núcleos, frequência, carga e ventoinha.
BarModule {
    id: root

    readonly property int columnWidth: 168
    readonly property int columnSpacing: 12

    padH: 12
    clickable: true
    onClicked: popup.toggle()

    StatMetric {
        anchors.verticalCenter: parent.verticalCenter
        iconName: "cpu-symbolic"
        value: Number.isFinite(SysStats.cpuPercent) ? SysStats.formatPercent(SysStats.cpuPercent) : "…"
        temp: SysStats.formatTemp(SysStats.cpuTemp)
        tempColor: SysStats.tempColor(SysStats.cpuTemp)
    }

    BarPopup {
        id: popup

        anchorItem: root

        ColumnLayout {
            width: 4 * root.columnWidth + 3 * root.columnSpacing
            spacing: 12

            RowLayout {
                spacing: root.columnSpacing
                uniformCellSizes: true
                Layout.fillWidth: true

                StatCard {
                    iconName: "cpu-symbolic"
                    title: "CPU"
                    lines: [Number.isFinite(SysStats.cpuPercent) ? SysStats.formatPercent(SysStats.cpuPercent) : "…", `${SysStats.cpuCores.length || "?"} núcleos`]
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                StatCard {
                    iconName: "cpu-symbolic"
                    title: "Frequência"
                    lines: [SysStats.formatKhz(SysStats.cpuKhzAvg), `pico ${SysStats.formatKhz(SysStats.cpuKhzMax)}`]
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                StatCard {
                    glyph: "\u21c4"
                    title: "Carga"
                    lines: SysStats.loadLines()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                StatCard {
                    glyph: SysStats.tempGlyph(SysStats.cpuTemp)
                    title: "Temperatura"
                    lines: [SysStats.formatTemp(SysStats.cpuTemp), `ventoinha ${SysStats.formatRpm(SysStats.cpuFan)}`, `ambiente ${SysStats.formatTemp(SysStats.ambientTemp)}`]
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }

            Card {
                Layout.fillWidth: true
                padV: 10

                StyledText {
                    text: "Núcleos"
                    font.pixelSize: 18
                    Layout.fillWidth: true
                }

                GridLayout {
                    columns: 8
                    columnSpacing: 8
                    rowSpacing: 6
                    Layout.fillWidth: true

                    Repeater {
                        model: SysStats.cpuCores

                        ColumnLayout {
                            required property real modelData
                            required property int index

                            spacing: 0
                            Layout.fillWidth: true

                            StyledText {
                                text: `${index}`
                                font.pixelSize: 13
                                opacity: 0.55
                                horizontalAlignment: Text.AlignHCenter
                                Layout.fillWidth: true
                            }

                            StyledText {
                                text: Number.isFinite(modelData) ? SysStats.formatPercent(modelData) : "…"
                                font.pixelSize: 16
                                color: modelData >= 90 ? Theme.warning : Theme.fg
                                horizontalAlignment: Text.AlignHCenter
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }
    }
}
