import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services
import qs.modules.stats

// Uso e temperatura da memória. O clique abre RAM, swap e os sensores dos pentes.
BarModule {
    id: root

    readonly property int columnWidth: 168
    readonly property int columnSpacing: 12

    padH: 12
    clickable: true
    onClicked: popup.toggle()

    StatMetric {
        anchors.verticalCenter: parent.verticalCenter
        iconName: "memory-symbolic"
        value: SysStats.formatPercent(SysStats.memPercent())
        temp: SysStats.formatTemp(SysStats.ramTemp)
        tempColor: SysStats.tempColor(SysStats.ramTemp)
    }

    BarPopup {
        id: popup

        anchorItem: root

        ColumnLayout {
            width: Math.max(2, 1 + SysStats.dimmTemps.length) * root.columnWidth + (Math.max(2, 1 + SysStats.dimmTemps.length) - 1) * root.columnSpacing
            spacing: 12

            RowLayout {
                spacing: root.columnSpacing
                uniformCellSizes: true
                Layout.fillWidth: true

                StatCard {
                    iconName: "memory-symbolic"
                    title: "Memória"
                    lines: SysStats.memoryLines()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                StatCard {
                    iconName: "media-flash-symbolic"
                    title: "Swap"
                    lines: SysStats.swapLines()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }

            RowLayout {
                spacing: root.columnSpacing
                uniformCellSizes: true
                Layout.fillWidth: true

                StatCard {
                    glyph: SysStats.tempGlyph(SysStats.ramTemp)
                    title: "SODIMM"
                    lines: [SysStats.formatTemp(SysStats.ramTemp), "sensor da placa"]
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                Repeater {
                    model: SysStats.dimmTemps

                    StatCard {
                        required property real modelData
                        required property int index

                        glyph: SysStats.tempGlyph(modelData)
                        title: `Pente ${index + 1}`
                        lines: [SysStats.formatTemp(modelData)]
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }
        }
    }
}
