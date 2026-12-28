import QtQuick
import QtQuick.Effects
import qs

// Pílula arredondada com sombra que envolve cada módulo da barra.
Item {
    id: root

    default property alias content: content.data
    property bool clickable: false
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: content.childrenRect.width + 32 + 6
    implicitHeight: Config.bar.height

    Rectangle {
        id: pill

        anchors {
            fill: parent
            topMargin: 4
            bottomMargin: 4
            leftMargin: 3
            rightMargin: 3
        }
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
            leftMargin: 16
            rightMargin: 16
        }
        z: 1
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
