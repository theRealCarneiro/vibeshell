import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs
import qs.components
import qs.services
import qs.modules.controlcenter

BarModule {
    id: root

    readonly property var cfg: Config.controlCenter
    readonly property BluetoothAdapter btAdapter: Bluetooth.defaultAdapter

    clickable: true
    onClicked: popup.toggle()

    ControlCenterTrigger {
        anchors.verticalCenter: parent.verticalCenter
    }

    BarPopup {
        id: popup

        anchorItem: root

        Timer {
            interval: 3000
            running: popup.visible
            repeat: true
            onTriggered: Brightness.refresh()
        }

        onOpenChanged: {
            if (open) {
                Brightness.refresh();
                Vpn.refresh();
                NetworkStatus.refresh();
            } else {
                panel.powerOpen = false;
                panel.audioOpen = false;
                panel.inputOpen = false;
                panel.connectivity = "";
                Vpn.refresh();
            }
        }

        ColumnLayout {
            id: panel

            property bool powerOpen: false
            property bool audioOpen: false
            property bool inputOpen: false
            property string connectivity: ""

            function toggleConnectivity(name: string) {
                connectivity = connectivity === name ? "" : name;
            }

            width: 420
            spacing: 10

            ColumnLayout {
                spacing: 4
                Layout.fillWidth: true

                RowLayout {
                    spacing: 8
                    Layout.fillWidth: true

                    Rectangle {
                        implicitWidth: batteryRow.implicitWidth + 26
                        implicitHeight: batteryRow.implicitHeight + 18
                        radius: height / 2
                        color: Theme.alpha(Theme.fg, 0.05)

                        Row {
                            id: batteryRow

                            anchors.centerIn: parent
                            spacing: 8

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: Battery.iconName
                                glyph: Battery.glyph
                            }

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Battery.label
                                font.pixelSize: 22
                            }
                        }
                    }

                    Rectangle {
                        visible: Peripherals.anyConnected
                        implicitWidth: peripheralsRow.implicitWidth + 26
                        implicitHeight: batteryRow.implicitHeight + 18
                        radius: height / 2
                        color: Theme.alpha(Theme.fg, 0.05)

                        Row {
                            id: peripheralsRow

                            anchors.centerIn: parent
                            spacing: 14

                            Repeater {
                                model: Peripherals.devices

                                PeripheralBattery {
                                    required property var modelData

                                    anchors.verticalCenter: parent.verticalCenter
                                    device: modelData
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        implicitWidth: 42
                        implicitHeight: 42
                        radius: 21
                        color: powerMouse.containsMouse || panel.powerOpen ? Theme.alpha(Theme.selected, 0.2) : Theme.alpha(Theme.fg, 0.05)

                        Icon {
                            anchors.centerIn: parent
                            name: "system-shutdown-symbolic"
                            size: 24
                        }

                        MouseArea {
                            id: powerMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.powerOpen = !panel.powerOpen
                        }
                    }
                }

                PowerMenu {
                    visible: panel.powerOpen
                }
            }

            VolumeSection {
                isSink: true
                expanded: panel.audioOpen
                settingsCommand: root.cfg.audio?.settings_command ?? ""
                onToggleExpanded: panel.audioOpen = !panel.audioOpen
            }

            VolumeSection {
                isSink: false
                expanded: panel.inputOpen
                settingsCommand: root.cfg.input?.settings_command ?? ""
                onToggleExpanded: panel.inputOpen = !panel.inputOpen
            }

            BrightnessSection {}

            ToggleTile {
                visible: Vpn.profiles.length > 0
                iconName: "vpn-symbolic"
                title: "VPN"
                subtitle: Vpn.error !== "" ? Vpn.error : Vpn.summary
                active: Vpn.connected
                expanded: panel.connectivity === "vpn"
                Layout.fillWidth: true
                onToggled: {
                    if (Vpn.profiles.length === 1 || Vpn.active.length === 1)
                        Vpn.togglePrimary();
                    else
                        panel.toggleConnectivity("vpn");
                }
                onExpandClicked: panel.toggleConnectivity("vpn")
            }

            RowLayout {
                spacing: 8
                uniformCellSizes: true
                Layout.fillWidth: true

                ToggleTile {
                    iconName: NetworkStatus.primaryType === "ethernet" ? "network-wired-symbolic" : Wifi.iconName
                    title: NetworkStatus.primaryType === "ethernet" ? "Cabo" : (Wifi.device ? "Wi-Fi" : "Rede")
                    subtitle: {
                        if (!NetworkStatus.networkingEnabled)
                            return "Rede desligada";
                        if (NetworkStatus.hotspot)
                            return "Ponto de acesso";
                        if (NetworkStatus.portal)
                            return "Portal · " + (NetworkStatus.primary || "login");
                        if (NetworkStatus.limited && NetworkStatus.primary !== "")
                            return "Sem internet · " + NetworkStatus.primary;
                        if (NetworkStatus.primaryType === "ethernet")
                            return NetworkStatus.primary || "Cabo conectado";
                        if (!Wifi.device)
                            return NetworkStatus.wiredPresent ? "Sem cabo" : "Sem dispositivo";
                        if (!Wifi.enabled)
                            return "Toque para ligar";
                        if (Wifi.connecting)
                            return "Conectando…";
                        if (Wifi.active)
                            return Wifi.active.name;
                        if (Wifi.scanning)
                            return "Buscando redes…";
                        return "Sem rede ativa";
                    }
                    active: NetworkStatus.networkingEnabled && ((Wifi.device !== null && Wifi.enabled) || NetworkStatus.wiredConnected)
                    expanded: panel.connectivity === "wifi"
                    Layout.fillWidth: true
                    onToggled: {
                        if (!NetworkStatus.networkingEnabled)
                            NetworkStatus.setNetworking(true);
                        else
                            Wifi.toggle();
                    }
                    onExpandClicked: panel.toggleConnectivity("wifi")
                }

                ToggleTile {
                    readonly property bool powered: root.btAdapter?.enabled ?? false

                    iconName: powered ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
                    title: "Bluetooth"
                    subtitle: {
                        if (!root.btAdapter)
                            return "Indisponível";
                        if (!powered)
                            return "Toque para ligar";
                        return Bluetooth.devices.values.some(d => d.connected) ? "Dispositivo conectado" : "Sem conexão";
                    }
                    active: powered
                    expanded: panel.connectivity === "bluetooth"
                    Layout.fillWidth: true
                    onToggled: {
                        if (root.btAdapter)
                            root.btAdapter.enabled = !root.btAdapter.enabled;
                    }
                    onExpandClicked: panel.toggleConnectivity("bluetooth")
                }
            }

            WifiMenu {
                visible: panel.connectivity === "wifi"
                settingsCommand: root.cfg.wifi?.settings_command ?? ""
            }

            BluetoothMenu {
                visible: panel.connectivity === "bluetooth"
                settingsCommand: root.cfg.bluetooth?.settings_command ?? ""
            }

            VpnMenu {
                visible: panel.connectivity === "vpn"
                settingsCommand: root.cfg.vpn?.settings_command ?? ""
            }
        }
    }
}
