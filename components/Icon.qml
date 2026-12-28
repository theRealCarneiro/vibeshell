import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs

// Desenha o caractere da Cozette quando existe em Glyphs.qml; senão, o ícone do tema.
Item {
    id: root

    property string name
    property int size: 22
    property color color: Theme.fg

    readonly property string glyph: Glyphs.get(name)

    implicitWidth: glyph ? label.implicitWidth : size
    implicitHeight: glyph ? label.implicitHeight : size

    StyledText {
        id: label

        anchors.centerIn: parent
        visible: root.glyph !== ""
        text: root.glyph
        color: root.color
        font.bold: false
    }

    IconImage {
        anchors.fill: parent
        visible: root.glyph === ""
        implicitSize: root.size
        source: root.glyph === "" && root.name ? Quickshell.iconPath(root.name, true) : ""

        // O GTK pinta ícones "-symbolic" com a cor do texto; o Qt não.
        layer.enabled: root.name.endsWith("-symbolic")
        layer.effect: MultiEffect {
            brightness: 1
            colorization: 1
            colorizationColor: root.color
        }
    }
}
