import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell.Networking
import qs
import qs.components
import qs.services

Submenu {
    id: root

    // SSID esperando senha (substitui o Gtk.Dialog do AGS por um campo inline).
    property string passwordFor: ""

    iconName: "network-wireless-symbolic"
    title: "Wi-Fi"
    settingsTitle: "Configurações de Wi-Fi"

    onVisibleChanged: {
        if (!visible) {
            passwordFor = "";
            if (Wifi.device)
                Wifi.device.scannerEnabled = false;
        }
    }

    QuickRow {
        visible: !Wifi.device
        interactive: false
        title: "Wi-Fi indisponível"
        subtitle: "Sem adaptador sem fio"
    }

    QuickRow {
        visible: Wifi.device && !Wifi.enabled
        interactive: false
        title: "Wi-Fi desligado"
        subtitle: "Toque no botão principal para ligar"
    }

    QuickRow {
        visible: Wifi.device && Wifi.enabled
        title: Wifi.scanning ? "Buscando redes…" : "Buscar redes"
        subtitle: Wifi.scanning ? "Clique para parar" : "Atualizar lista de redes"
        onClicked: Wifi.device.scannerEnabled = !Wifi.device.scannerEnabled
    }

    QuickRow {
        visible: Wifi.device && Wifi.enabled && Wifi.sortedNetworks.length === 0
        interactive: false
        title: "Nenhuma rede na lista"
        subtitle: Wifi.scanning ? "Varredura em andamento" : "Toque em buscar redes"
    }

    Repeater {
        model: Wifi.enabled ? Wifi.sortedNetworks : []

        ColumnLayout {
            id: entry

            required property WifiNetwork modelData
            readonly property bool askingPassword: root.passwordFor === modelData.name

            spacing: 4
            Layout.fillWidth: true

            function connectTo() {
                if (modelData.connected) {
                    modelData.disconnect();
                } else if (modelData.known || !Wifi.requiresPassword(modelData)) {
                    modelData.connect();
                } else {
                    root.passwordFor = modelData.name;
                }
            }

            Connections {
                target: entry.modelData

                function onConnectionFailed(reason) {
                    if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout)
                        root.passwordFor = entry.modelData.name;
                }
            }

            QuickRow {
                title: entry.modelData.name
                subtitle: {
                    const parts = [`${Math.round(entry.modelData.signalStrength * 100)}%`];
                    if (Wifi.requiresPassword(entry.modelData))
                        parts.push("senha");
                    if (entry.modelData.state === ConnectionState.Connecting)
                        parts.push("conectando…");
                    else if (entry.modelData.connected)
                        parts.push("conectado");
                    return parts.join(" · ");
                }
                onClicked: entry.connectTo()
            }

            RowLayout {
                visible: entry.askingPassword
                spacing: 6
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8

                TextField {
                    id: password

                    placeholderText: `Senha de "${entry.modelData.name}"`
                    echoMode: TextInput.Password
                    color: Theme.fg
                    placeholderTextColor: Theme.alpha(Theme.fg, 0.5)
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    Layout.fillWidth: true
                    background: Rectangle {
                        radius: 8
                        color: Theme.alpha(Theme.fg, 0.08)
                        border.width: password.activeFocus ? 1 : 0
                        border.color: Theme.selected
                    }
                    onAccepted: submit.clicked()
                    Keys.onEscapePressed: root.passwordFor = ""
                    onVisibleChanged: {
                        text = "";
                        if (visible)
                            forceActiveFocus();
                    }
                }

                QuickRow {
                    id: submit

                    title: "Conectar"
                    Layout.fillWidth: false
                    implicitWidth: 110
                    onClicked: {
                        if (password.text.length === 0)
                            return;
                        entry.modelData.connectWithPsk(password.text);
                        root.passwordFor = "";
                    }
                }
            }
        }
    }
}
