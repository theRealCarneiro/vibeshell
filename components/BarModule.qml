import QtQuick
import QtQuick.Effects
import qs

// Pílula arredondada com sombra que envolve cada módulo da barra.
Item {
    id: root

    default property alias content: content.data
    property bool clickable: false
    // Dentro de outra pílula: sem fundo próprio e sem padding.
    property bool embedded: false
    property int padH: 16
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: content.childrenRect.width + (embedded ? 0 : padH * 2 + 6)
    implicitHeight: Config.bar.height

    Rectangle {
        id: pill

        anchors {
            fill: parent
            topMargin: root.embedded ? 0 : 4
            bottomMargin: root.embedded ? 0 : 4
            leftMargin: root.embedded ? 0 : 3
            rightMargin: root.embedded ? 0 : 3
        }
        visible: !root.embedded
        radius: Theme.radius
        color: Theme.base
        border.color: Theme.border
        border.width: 1

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.7)
            shadowBlur: 0.4
            blurMax: 8
            shadowVerticalOffset: 1
        }
    }

    Item {
        id: content

        anchors {
            fill: pill
            leftMargin: root.embedded ? 0 : root.padH
            rightMargin: root.embedded ? 0 : root.padH
        }
        opacity: root.clickable && root.hovered ? 0.75 : 1
    }

    MouseArea {
        id: mouse

        anchors.fill: pill
        enabled: root.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
