import QtQuick
import qs

// Quatro barras de sinal, no mesmo traço da Cozette.
Row {
    id: root

    property real strength: 0
    property color color: Theme.fg

    spacing: 2

    Repeater {
        model: 4

        Rectangle {
            required property int index

            readonly property real threshold: (index + 1) * 0.22

            anchors.bottom: parent.bottom
            width: 3
            height: 5 + index * 3
            radius: 1
            color: root.color
            opacity: root.strength >= threshold || (index === 0 && root.strength > 0.04) ? 0.95 : 0.22
        }
    }
}
