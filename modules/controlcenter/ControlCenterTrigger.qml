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
        name: NetworkStatus.primaryType === "ethernet" ? "network-wired-symbolic" : Wifi.iconName
        size: 22
        opacity: NetworkStatus.networkingEnabled && (Wifi.enabled || NetworkStatus.wiredConnected) ? 1 : 0.4
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: parent.btPowered ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
        size: 22
        opacity: parent.btPowered ? 1 : 0.4
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: Vpn.profiles.length > 0
        name: "vpn-symbolic"
        size: 22
        opacity: Vpn.connected ? 1 : 0.4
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
            // Mouse e teclado já mostram a bateria na pílula "devices".
            readonly property bool inDevices: [...Config.bar.left, ...Config.bar.center, ...Config.bar.right].includes("devices") && ["pantera", "kbd-settings", "havit"].includes(device.modelData.command[0])

            visible: !inDevices && !device.disconnected && style !== "none" && (style !== "alerts" || device.low || device.critical || device.charging)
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

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(batteryLabel.implicitWidth, batteryWide.implicitWidth)
            height: batteryLabel.implicitHeight

            StyledText {
                id: batteryLabel

                anchors.centerIn: parent
                text: Battery.label
                opacity: 0.9
            }

            StyledText {
                id: batteryWide

                visible: false
                text: "100%"
            }
        }
    }
}
