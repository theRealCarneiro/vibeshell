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
        glyph: "\u{f05fc}"
        title: "Log Out"
        onClicked: Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.exit()" : "exit")
    }

    QuickRow {
        glyph: "\u{f0709}"
        title: "Restart"
        onClicked: run(["systemctl", "reboot"])
    }

    QuickRow {
        glyph: "\uf011"
        title: "Power Off"
        onClicked: run(["systemctl", "poweroff"])
    }
}
