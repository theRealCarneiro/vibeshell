import QtQuick
import qs
import qs.components
import qs.services
import qs.modules.controlcenter

// Pílula própria com a bateria dos periféricos conectados.
BarModule {
    id: root

    readonly property bool compact: (Config.peripherals.pill_style ?? "full") === "compact"

    visible: Peripherals.anyConnected

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        Repeater {
            model: Peripherals.devices

            PeripheralBattery {
                required property var modelData

                anchors.verticalCenter: parent.verticalCenter
                device: modelData
                fontSize: Theme.fontSize
                showBattery: !root.compact
            }
        }
    }
}
