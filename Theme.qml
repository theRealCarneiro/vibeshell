pragma Singleton
import QtQuick
import Quickshell

// Cores do Orchis-Dark (o AGS herdava do tema GTK via @theme_*).
Singleton {
    readonly property color fg: "#ffffff"
    readonly property color bg: "#212121"
    readonly property color base: "#2c2c2c"
    readonly property color selected: "#3281ea"
    readonly property color selectedFg: "#ffffff"
    readonly property color accent: "#3281ea"
    readonly property color warning: "#fbc02d"
    readonly property color error: "#f44336"
    readonly property color border: Qt.rgba(0, 0, 0, 0.3)

    // "Cozette" é bitmap (13/26px) e o Qt não escala; a versão vetorial respeita os tamanhos.
    readonly property string fontFamily: "CozetteVector"
    // Múltiplos de 13 (tamanho nativo da Cozette) ficam nítidos.
    readonly property int fontSize: 26
    readonly property int radius: 12

    function alpha(c: color, a: real): color {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
}
