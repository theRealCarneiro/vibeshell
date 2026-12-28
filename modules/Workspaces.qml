import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.components

BarModule {
    id: root

    required property PanelWindow bar

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(bar.screen)
    readonly property var icons: Config.workspaces.icons

    Row {
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: Hyprland.workspaces.values
                .filter(ws => ws.id >= 0 && ws.monitor === root.monitor)
                .sort((a, b) => a.id - b.id)

            delegate: MouseArea {
                id: button

                required property HyprlandWorkspace modelData

                readonly property string status: {
                    if (modelData.urgent)
                        return "urgent";
                    if (modelData.active)
                        return "active";
                    if (modelData.toplevels.values.length > 0)
                        return "occupied";
                    return "empty";
                }

                implicitWidth: label.implicitWidth + 16
                implicitHeight: label.implicitHeight
                cursorShape: Qt.PointingHandCursor
                onClicked: modelData.activate()

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    radius: 8
                    color: Theme.alpha(Theme.error, 0.2)
                    visible: button.status === "urgent"
                }

                StyledText {
                    id: label

                    anchors.centerIn: parent
                    text: root.icons[button.status]
                    color: {
                        switch (button.status) {
                        case "active":
                            return Theme.selected;
                        case "urgent":
                            return Theme.error;
                        default:
                            return Theme.fg;
                        }
                    }
                    opacity: button.status === "occupied" ? 0.9 : 1
                }
            }
        }
    }
}
