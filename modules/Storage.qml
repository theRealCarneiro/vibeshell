import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services
import qs.modules.stats

// Uso e temperatura do disco. A rede fica neste popup até ter um lugar próprio.
BarModule {
    id: root

    readonly property int columnWidth: 156
    readonly property int columnSpacing: 12
    readonly property int columns: Math.max(3, SysStats.mounts.length)
    readonly property int popupWidth: columns * columnWidth + (columns - 1) * columnSpacing
    readonly property var usage: SysStats.diskUsage[SysStats.mounts[0]]

    padH: 12
    clickable: true
    onClicked: popup.toggle()

    StatMetric {
        anchors.verticalCenter: parent.verticalCenter
        iconName: "drive-harddisk-symbolic"
        value: usage ? SysStats.formatPercent(usage.percent) : "…"
        temp: SysStats.formatTemp(SysStats.nvmeTemp)
        tempColor: SysStats.tempColor(SysStats.nvmeTemp)
    }

    BarPopup {
        id: popup

        anchorItem: root

        ColumnLayout {
            width: root.popupWidth
            spacing: 12

            RowLayout {
                spacing: root.columnSpacing
                uniformCellSizes: true
                Layout.fillWidth: true

                StatCard {
                    iconName: "drive-removable-media-symbolic"
                    title: "Disco I/O"
                    lines: SysStats.diskIoLines()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                StatCard {
                    glyph: SysStats.tempGlyph(SysStats.nvmeTemp)
                    title: "NVMe"
                    lines: SysStats.nvmeLines()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                StatCard {
                    iconName: "network-transmit-receive-symbolic"
                    title: "Rede"
                    lines: SysStats.networkLines()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }

            RowLayout {
                spacing: root.columnSpacing
                uniformCellSizes: true
                Layout.fillWidth: true

                Repeater {
                    model: SysStats.mounts

                    StatCard {
                        required property string modelData

                        iconName: "drive-harddisk-symbolic"
                        title: modelData
                        lines: SysStats.diskLines(modelData)
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }
        }
    }
}
