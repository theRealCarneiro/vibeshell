import QtQuick
import Quickshell.Bluetooth
import qs.components
import qs.services

Row {
    readonly property bool btPowered: Bluetooth.defaultAdapter?.enabled ?? false

    spacing: 8

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: "system-shutdown-symbolic"
        size: 21
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: Wifi.iconName
        size: 21
        opacity: Wifi.enabled ? 1 : 0.4
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: parent.btPowered ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
        size: 21
        opacity: parent.btPowered ? 1 : 0.4
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: Battery.iconName
            size: 21
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Battery.label
            opacity: 0.9
        }
    }
}
