import QtQuick
import qs
import qs.components

// G15, mouse, teclado e fone na mesma pílula; cada um abre o próprio popup.
// A pílula reserva baterias de três dígitos; a folga entra no espaço entre eles.
BarModule {
    id: root

    visible: g15.visible || mouse.visible || keyboard.visible || headphones.visible

    readonly property var barSlots: [
        g15.visible ? g15.implicitWidth : -1,
        mouse.visible ? mouse.barReservedWidth : -1,
        keyboard.visible ? keyboard.barReservedWidth : -1,
        headphones.visible ? headphones.barReservedWidth : -1
    ].filter(width => width >= 0)
    readonly property real visibleBodies: (g15.visible ? g15.implicitWidth : 0) + (mouse.visible ? mouse.implicitWidth : 0) + (keyboard.visible ? keyboard.implicitWidth : 0) + (headphones.visible ? headphones.implicitWidth : 0)
    readonly property real reservedBodies: barSlots.reduce((sum, width) => sum + width, 0)
    readonly property int gaps: Math.max(0, barSlots.length - 1)
    readonly property real reservedContent: reservedBodies + gaps * 14

    implicitWidth: reservedContent + padH * 2 + 6

    Row {
        id: devicesRow

        x: 0
        y: Math.round((parent.height - height) / 2)
        width: implicitWidth
        spacing: gaps > 0 ? 14 + Math.max(0, reservedBodies - visibleBodies) / gaps : 14

        PowerControl {
            id: g15

            embedded: true
            width: implicitWidth
            height: implicitHeight
        }

        MouseControl {
            id: mouse

            embedded: true
            width: implicitWidth
            height: implicitHeight
        }

        KeyboardControl {
            id: keyboard

            embedded: true
            width: implicitWidth
            height: implicitHeight
        }

        HeadphoneControl {
            id: headphones

            embedded: true
            width: implicitWidth
            height: implicitHeight
        }
    }
}
