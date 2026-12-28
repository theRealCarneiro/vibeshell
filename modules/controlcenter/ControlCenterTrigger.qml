import QtQuick
import Quickshell.Bluetooth
import qs
import qs.components
import qs.services

Row {
    readonly property bool btPowered: Bluetooth.defaultAdapter?.enabled ?? false

    spacing: 8

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: "system-shutdown-symbolic"
        size: 22
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: Wifi.iconName
        size: 22
        opacity: Wifi.enabled ? 1 : 0.4
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: parent.btPowered ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
        size: 22
        opacity: parent.btPowered ? 1 : 0.4
    }

    Repeater {
        model: Peripherals.devices

        PeripheralBattery {
            required property var modelData
            readonly property string style: Config.peripherals.trigger_style ?? "full"

            anchors.verticalCenter: parent.verticalCenter
            device: modelData
            interactive: false
            fontSize: Theme.fontSize
            visible: !device.disconnected && style !== "none" && (style !== "alerts" || device.low || device.critical || device.charging)
            showBattery: style === "full" || style === "alerts"
            showLabel: style !== "icons"
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: Battery.iconName
            glyph: Battery.glyph
            size: 22
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Battery.label
            opacity: 0.9
        }
    }
}
