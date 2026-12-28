import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.modules.stats

BarModule {
    id: root

    readonly property int columnWidth: 156
    readonly property int columnSpacing: 12
    readonly property int columns: Math.max(5, SysStats.mounts.length)
    readonly property int popupWidth: columns * columnWidth + (columns - 1) * columnSpacing

    component Metric: Row {
        property string iconName
        property string value

        spacing: 6

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: parent.iconName
            size: 22
        }

        StyledText {
            id: valueText

            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(implicitWidth, widest.width)
            text: parent.value
            opacity: 0.9

            TextMetrics {
                id: widest

                font: valueText.font
                text: "00%"
            }
        }
    }

    clickable: true
    onClicked: popup.toggle()

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        Metric {
            iconName: "cpu-symbolic"
            value: Number.isFinite(SysStats.cpuPercent) ? SysStats.formatPercent(SysStats.cpuPercent) : "…"
        }

        Metric {
            iconName: "memory-symbolic"
            value: SysStats.formatPercent(SysStats.memPercent())
        }

        Metric {
            readonly property var usage: SysStats.diskUsage[SysStats.mounts[0]]

            iconName: "drive-harddisk-symbolic"
            value: usage ? SysStats.formatPercent(usage.percent) : "…"
        }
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
                    iconName: "cpu-symbolic"
                    title: "CPU"
                    lines: [Number.isFinite(SysStats.cpuPercent) ? SysStats.formatPercent(SysStats.cpuPercent) : "…"]
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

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

                StatCard {
                    iconName: "drive-removable-media-symbolic"
                    title: "Disco I/O"
                    lines: SysStats.diskIoLines()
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
