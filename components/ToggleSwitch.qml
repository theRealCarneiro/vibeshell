import QtQuick
import qs

// Interruptor no estilo do shell; onColor muda quando ele fica sobre fundo de destaque.
Rectangle {
    id: root

    property bool checked
    property color onColor: Theme.selected
    // Sem interactive, o clique fica com quem estiver por baixo (ex.: um bloco inteiro clicável).
    property bool interactive: true

    signal toggled

    implicitWidth: 46
    implicitHeight: 26
    radius: height / 2
    color: checked ? onColor : Theme.alpha(Theme.fg, 0.15)

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Rectangle {
        x: root.checked ? root.width - width - 4 : 4
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        radius: 9
        color: Theme.fg

        Behavior on x {
            NumberAnimation {
                duration: 120
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
