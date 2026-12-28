import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs

IconImage {
    id: root

    property string name
    property int size: 22
    // O GTK pinta ícones "-symbolic" com a cor do texto; o Qt não.
    property color color: Theme.fg

    implicitSize: size
    source: name ? Quickshell.iconPath(name, true) : ""

    layer.enabled: name.endsWith("-symbolic")
    layer.effect: MultiEffect {
        brightness: 1
        colorization: 1
        colorizationColor: root.color
    }
}
