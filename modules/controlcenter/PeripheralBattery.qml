import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

// Ícone do dispositivo + bateria + texto; clique roda a ação do dispositivo.
Item {
    id: root

    required property var device
    // Na barra o clique é do módulo (abre o control center).
    property bool interactive: true
    property int fontSize: 22
    property bool showBattery: true
    property bool showLabel: true

    readonly property color tint: device.critical ? Theme.error : device.low ? Theme.warning : Theme.fg

    visible: !device.disconnected
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        opacity: root.device.offline ? 0.4 : (mouse.containsMouse && root.device.action ? 0.75 : 1)

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            glyph: root.device.icon
            color: root.tint
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showBattery
            glyph: root.device.batteryGlyph
            color: root.tint
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showLabel && text !== ""
            text: root.device.label
            color: root.tint
            font.pixelSize: root.fontSize
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: root.device.action ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (!root.device.action)
                return;
            if (Popups.current)
                Popups.current.open = false;
            Quickshell.execDetached(root.device.action);
        }
    }

    Tooltip {
        target: root
        text: root.device.tooltip
        hovered: root.interactive && mouse.containsMouse
    }
}
