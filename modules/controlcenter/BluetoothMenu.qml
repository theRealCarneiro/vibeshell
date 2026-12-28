import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.components

Submenu {
    id: root

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool powered: adapter?.enabled ?? false
    readonly property var allDevices: Bluetooth.devices.values
    readonly property var known: allDevices.filter(d => d.connected || d.paired || d.trusted)
    readonly property var discovered: adapter?.discovering ? allDevices.filter(d => !(d.connected || d.paired || d.trusted) && d.deviceName) : []

    function deviceName(device): string {
        return device.name || device.deviceName || device.address || "Dispositivo";
    }

    function deviceStatus(device): string {
        switch (device.state) {
        case BluetoothDeviceState.Connecting:
            return "conectando";
        case BluetoothDeviceState.Disconnecting:
            return "desconectando";
        case BluetoothDeviceState.Connected:
            return "conectado";
        }
        return device.paired ? "pareado" : "conhecido";
    }

    iconName: "bluetooth-active-symbolic"
    title: "Bluetooth"
    settingsTitle: "Configurações de Bluetooth"

    onVisibleChanged: {
        if (!visible && adapter?.discovering)
            adapter.discovering = false;
    }

    QuickRow {
        visible: !root.adapter
        interactive: false
        title: "Bluetooth indisponível"
        subtitle: "Nenhum adaptador encontrado"
    }

    QuickRow {
        visible: root.adapter && !root.powered
        interactive: false
        title: "Bluetooth desligado"
        subtitle: "Toque no botão principal para ligar"
    }

    QuickRow {
        visible: root.powered
        title: root.adapter?.discovering ? "Buscando dispositivos" : "Buscar dispositivos"
        subtitle: root.adapter?.discovering ? "Clique para parar" : "Clique para escanear"
        onClicked: root.adapter.discovering = !root.adapter.discovering
    }

    QuickRow {
        visible: root.powered && root.known.length === 0
        interactive: false
        title: "Nenhum dispositivo conhecido"
        subtitle: "Use buscar ou configurações para parear"
    }

    Repeater {
        model: root.powered ? root.known : []

        QuickRow {
            required property BluetoothDevice modelData

            title: root.deviceName(modelData)
            subtitle: root.deviceStatus(modelData)
            onClicked: {
                if (modelData.connected)
                    modelData.disconnect();
                else
                    modelData.connect();
            }
        }
    }

    Repeater {
        model: root.powered ? root.discovered : []

        QuickRow {
            required property BluetoothDevice modelData

            title: root.deviceName(modelData)
            subtitle: modelData.pairing ? "pareando…" : "novo · clique para parear"
            onClicked: {
                modelData.trusted = true;
                modelData.pair();
            }
        }
    }
}
