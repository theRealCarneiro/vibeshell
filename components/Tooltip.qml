import QtQuick
import QtQuick.Effects
import Quickshell
import qs

// Dica que aparece abaixo da barra ao parar o mouse sobre um item.
PopupWindow {
    id: root

    required property Item target
    property string text
    property bool hovered: false
    property bool shown: false

    readonly property int shadowPad: 8

    anchor.item: target
    anchor.rect.x: 0
    anchor.rect.y: 0
    anchor.rect.width: target.width
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom

    visible: shown && text !== ""
    color: "transparent"
    implicitWidth: label.implicitWidth + 2 * (shadowPad + 12)
    implicitHeight: label.implicitHeight + 2 * (shadowPad + 8)

    onHoveredChanged: {
        if (hovered) {
            delay.restart();
        } else {
            delay.stop();
            shown = false;
        }
    }

    Timer {
        id: delay

        interval: 500
        onTriggered: {
            // Sai abaixo da barra, não colado no item.
            root.anchor.rect.height = Config.bar.height - root.target.mapToItem(null, 0, 0).y;
            root.shown = true;
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: root.shadowPad
        radius: 8
        color: Theme.bg
        border.color: Theme.border
        border.width: 1

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.7)
            shadowBlur: 0.5
            blurMax: 8
            shadowVerticalOffset: 1
        }

        StyledText {
            id: label

            anchors.centerIn: parent
            text: root.text
            textFormat: Text.PlainText
            font.pixelSize: 18
        }
    }
}
