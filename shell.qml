//@ pragma IconTheme Papirus-Dark
import QtQuick
import Quickshell
import qs.bar

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {}
    }
}
