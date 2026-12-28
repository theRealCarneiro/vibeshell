import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs
import qs.components
import qs.modules.tray

// Ícones de bandeja (StatusNotifierItem); os passivos ficam escondidos, como na waybar.
BarModule {
    id: root

    readonly property var cfg: Config.tray

    visible: SystemTray.items.values.some(item => item.status !== Status.Passive)
    // Sem ícone o módulo some e não deixa vão na barra.
    implicitWidth: visible ? icons.implicitWidth + padH * 2 + 6 : 0

    Row {
        id: icons

        anchors.verticalCenter: parent.verticalCenter
        spacing: root.cfg.spacing

        Repeater {
            model: SystemTray.items

            Item {
                id: entry

                required property SystemTrayItem modelData

                anchors.verticalCenter: parent.verticalCenter
                visible: modelData.status !== Status.Passive
                implicitWidth: root.cfg.icon_size
                implicitHeight: root.cfg.icon_size

                IconImage {
                    anchors.fill: parent
                    source: entry.modelData.icon
                    opacity: mouse.containsMouse ? 0.75 : 1
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: event => {
                        const item = entry.modelData;
                        if (event.button === Qt.RightButton || (event.button === Qt.LeftButton && item.onlyMenu)) {
                            if (item.hasMenu)
                                menu.toggle();
                        } else if (event.button === Qt.LeftButton) {
                            item.activate();
                        } else {
                            item.secondaryActivate();
                        }
                    }
                    onWheel: event => entry.modelData.scroll(event.angleDelta.y / 120, false)
                }

                TrayMenu {
                    id: menu

                    anchorItem: root
                    item: entry.modelData
                }

                Tooltip {
                    target: entry
                    text: entry.modelData.tooltipTitle || entry.modelData.title || entry.modelData.id
                    hovered: mouse.containsMouse && !menu.open
                }
            }
        }
    }
}
