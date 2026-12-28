import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components

Submenu {
    function run(command) {
        Quickshell.execDetached(command);
    }

    iconName: "system-shutdown-symbolic"
    title: "Energia"

    QuickRow {
        glyph: "\uf023"
        title: "Lock"
        onClicked: run(["loginctl", "lock-session"])
    }

    QuickRow {
        glyph: "\u238b"
        title: "Log Out"
        onClicked: Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.exit()" : "exit")
    }

    QuickRow {
        glyph: "\u21bb"
        title: "Restart"
        onClicked: run(["systemctl", "reboot"])
    }

    QuickRow {
        glyph: "\u23fb"
        title: "Power Off"
        onClicked: run(["systemctl", "poweroff"])
    }
}
