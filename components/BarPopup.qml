import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import qs
import qs.services

// Equivalente ao Gtk.Popover: abre abaixo do módulo e fecha ao clicar fora.
PopupWindow {
    id: root

    required property Item anchorItem
    property bool open: false
    default property alias content: body.data

    readonly property int shadowPad: 12
    readonly property int innerPad: 14
    property real closedAt: 0

    function toggle() {
        // O clique fora que limpa o focus grab também chega ao botão da barra.
        if (!open && Date.now() - closedAt < 400)
            return;
        open = !open;
    }

    anchor.item: anchorItem
    anchor.rect.x: 0
    anchor.rect.y: 0
    anchor.rect.width: anchorItem.width
    anchor.rect.height: anchorItem.height - shadowPad + 4
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom

    visible: open
    color: "transparent"
    implicitWidth: body.childrenRect.width + 2 * (innerPad + shadowPad)
    implicitHeight: body.childrenRect.height + 2 * (innerPad + shadowPad)

    onOpenChanged: {
        if (open) {
            Popups.opened(root);
        } else {
            Popups.closed(root);
            closedAt = Date.now();
        }
    }

    onVisibleChanged: {
        if (visible)
            grabDelay.restart();
        else
            grab.active = false;
    }

    // O Hyprland ignora o grab pedido antes de a janela estar mapeada.
    Timer {
        id: grabDelay

        interval: 100
        onTriggered: grab.active = root.visible
    }

    HyprlandFocusGrab {
        id: grab

        windows: [root]
        onCleared: root.open = false
    }

    Rectangle {
        id: background

        anchors.fill: parent
        anchors.margins: root.shadowPad
        radius: Theme.radius
        color: Theme.base
        border.color: Theme.border
        border.width: 1

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.7)
            shadowBlur: 0.6
            blurMax: 12
            shadowVerticalOffset: 2
        }
    }

    Item {
        id: body

        x: root.shadowPad + root.innerPad
        y: root.shadowPad + root.innerPad
        width: childrenRect.width
        height: childrenRect.height
        focus: true
        Keys.onEscapePressed: root.open = false
    }
}
