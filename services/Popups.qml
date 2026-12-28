pragma Singleton
import QtQuick
import Quickshell

// Garante que só um popup da barra fique aberto por vez.
Singleton {
    property var current: null

    function opened(popup) {
        if (current && current !== popup)
            current.open = false;
        current = popup;
    }

    function closed(popup) {
        if (current === popup)
            current = null;
    }
}
