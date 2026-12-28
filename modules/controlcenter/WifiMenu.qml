import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell.Networking
import qs
import qs.components
import qs.services

Submenu {
    id: root

    property string passwordFor: ""
    property string enterpriseFor: ""
    property string forgetFor: ""
    property bool detailsOpen: false
    property bool hiddenOpen: false
    property bool hotspotOpen: false

    iconName: NetworkStatus.primaryType === "ethernet" ? "network-wired-symbolic" : "network-wireless-symbolic"
    title: "Rede"
    settingsTitle: "Editar conexões"
    settingsCommand: "sh -c 'command -v nm-gtk >/dev/null && exec nm-gtk --connections; exec python3 /home/gabriel/.config/quickshell/vibeshell/scripts/nm_gtk.py --connections'"

    readonly property bool wantScan: visible && Wifi.device !== null && Wifi.enabled

    onVisibleChanged: {
        if (visible) {
            NetworkStatus.refresh();
        } else {
            passwordFor = "";
            enterpriseFor = "";
            forgetFor = "";
            detailsOpen = false;
            hiddenOpen = false;
            hotspotOpen = false;
            NetworkStatus.clearError();
        }
    }

    onWantScanChanged: {
        if (Wifi.device)
            Wifi.device.scannerEnabled = wantScan;
    }

    Component.onCompleted: {
        if (wantScan && Wifi.device)
            Wifi.device.scannerEnabled = true;
    }

    Flickable {
        id: scroller

        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(list.implicitHeight, 560)
        contentWidth: width
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
            contentItem: Rectangle {
                implicitWidth: 4
                radius: 2
                color: Theme.alpha(Theme.fg, 0.35)
            }
            background: Item {}
        }

        ColumnLayout {
            id: list

            width: scroller.width
            spacing: 4

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                implicitHeight: statusCol.implicitHeight + 20
                radius: 12
                color: Theme.alpha(Theme.fg, 0.06)

                ColumnLayout {
                    id: statusCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 8

                    RowLayout {
                        spacing: 10
                        Layout.fillWidth: true

                        SignalMeter {
                            visible: NetworkStatus.primaryType === "wifi" && Wifi.active
                            strength: Wifi.active ? Wifi.active.signalStrength : 0
                            color: NetworkStatus.portal || NetworkStatus.limited ? Theme.warning : Theme.fg
                        }

                        Icon {
                            visible: NetworkStatus.primaryType === "ethernet"
                            name: "network-wired-symbolic"
                        }

                        ColumnLayout {
                            spacing: 0
                            Layout.fillWidth: true

                            StyledText {
                                text: {
                                    if (!NetworkStatus.networkingEnabled)
                                        return "Rede desligada";
                                    if (NetworkStatus.hotspot)
                                        return NetworkStatus.hotspotName || "Ponto de acesso";
                                    if (NetworkStatus.primary !== "")
                                        return NetworkStatus.primary;
                                    return "Sem conexão";
                                }
                                font.pixelSize: 18
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            StyledText {
                                text: {
                                    const bits = [];
                                    if (NetworkStatus.connectivityLabel !== "")
                                        bits.push(NetworkStatus.connectivityLabel);
                                    if (NetworkStatus.primaryType === "wifi" && Wifi.active)
                                        bits.push(Math.round(Wifi.active.signalStrength * 100) + "%");
                                    if (NetworkStatus.primaryType === "wifi" && NetworkStatus.wifiRate !== "")
                                        bits.push(NetworkStatus.wifiRate);
                                    if (NetworkStatus.primaryType === "ethernet" && NetworkStatus.wiredSpeed !== "" && NetworkStatus.wiredSpeed !== "-1")
                                        bits.push(NetworkStatus.wiredSpeed + " Mb/s");
                                    return bits.join(" · ");
                                }
                                font.pixelSize: 12
                                opacity: 0.7
                                color: NetworkStatus.portal || NetworkStatus.limited ? Theme.warning : Theme.fg
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }

                    RowLayout {
                        visible: NetworkStatus.ip !== ""
                        spacing: 8
                        Layout.fillWidth: true

                        StyledText {
                            text: NetworkStatus.ip
                            font.pixelSize: 15
                            Layout.fillWidth: true
                        }

                        StyledText {
                            text: root.detailsOpen ? "ocultar" : "detalhes"
                            font.pixelSize: 12
                            opacity: 0.7
                        }
                    }

                    ColumnLayout {
                        visible: root.detailsOpen
                        spacing: 4
                        Layout.fillWidth: true

                        Repeater {
                            model: [
                                { label: "Gateway", value: NetworkStatus.gateway },
                                { label: "DNS", value: NetworkStatus.dns },
                                { label: "Interface", value: NetworkStatus.iface },
                                { label: "Segurança", value: Wifi.active && NetworkStatus.primaryType === "wifi" ? Wifi.securityLabel(Wifi.active) : "" }
                            ]

                            RowLayout {
                                required property var modelData

                                visible: modelData.value !== ""
                                spacing: 10
                                Layout.fillWidth: true

                                StyledText {
                                    text: modelData.label
                                    font.pixelSize: 12
                                    opacity: 0.5
                                    Layout.preferredWidth: 78
                                }

                                StyledText {
                                    text: modelData.value
                                    font.pixelSize: 12
                                    opacity: 0.85
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: NetworkStatus.ip !== ""
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.detailsOpen = !root.detailsOpen
                }
            }

            QuickRow {
                visible: !NetworkStatus.networkingEnabled
                title: "Ligar a rede"
                subtitle: "Wi-Fi, cabo e VPN voltam a funcionar"
                glyph: "\u23fb"
                onClicked: NetworkStatus.setNetworking(true)
            }

            QuickRow {
                visible: NetworkStatus.error !== ""
                interactive: false
                title: "Não deu para alterar a rede"
                subtitle: NetworkStatus.error
            }

            QuickRow {
                visible: NetworkStatus.busy
                interactive: false
                title: "Aplicando…"
                subtitle: NetworkStatus.notice
            }

            QuickRow {
                visible: NetworkStatus.wiredPresent
                title: NetworkStatus.wiredConnected ? (NetworkStatus.wiredConnection || "Cabo conectado") : "Cabo"
                subtitle: {
                    if (NetworkStatus.wiredConnected)
                        return "Conectado · toque para desconectar";
                    if (NetworkStatus.wiredCarrier)
                        return "Cabo detectado · toque para conectar";
                    return "Sem cabo";
                }
                glyph: "\uf6ff"
                interactive: NetworkStatus.wiredConnected || NetworkStatus.wiredCarrier
                onClicked: {
                    if (NetworkStatus.wiredConnected)
                        NetworkStatus.disconnectWired();
                    else
                        NetworkStatus.connectWired();
                }
            }

            Repeater {
                model: NetworkStatus.wiredCarrier && !NetworkStatus.wiredConnected ? NetworkStatus.wiredProfiles : []

                QuickRow {
                    required property string modelData

                    title: modelData
                    subtitle: "Perfil de cabo · toque para conectar"
                    glyph: "\uf6ff"
                    onClicked: NetworkStatus.connectWiredProfile(modelData)
                }
            }

            QuickRow {
                visible: Wifi.device && !Wifi.enabled && NetworkStatus.networkingEnabled
                interactive: false
                title: "Wi-Fi desligado"
                subtitle: "Toque no botão principal para ligar"
            }

            QuickRow {
                visible: Wifi.device && Wifi.enabled
                title: Wifi.scanning ? "Buscando redes…" : "Buscar redes"
                subtitle: Wifi.scanning ? "Toque para parar" : "Atualizar a lista"
                glyph: "\uf1eb"
                onClicked: Wifi.device.scannerEnabled = !Wifi.device.scannerEnabled
            }

            StyledText {
                visible: Wifi.device && Wifi.enabled && Wifi.sortedNetworks.length > 0
                text: "Redes"
                font.pixelSize: 12
                opacity: 0.45
                Layout.leftMargin: 12
                Layout.topMargin: 4
            }

            Repeater {
                model: Wifi.enabled ? Wifi.sortedNetworks : []

                ColumnLayout {
                    id: entry

                    required property WifiNetwork modelData
                    readonly property bool hidden: modelData.name === ""
                    readonly property string shownName: Wifi.displayName(modelData)
                    readonly property bool askingPassword: !hidden && root.passwordFor === modelData.name
                    readonly property bool askingEnterprise: !hidden && root.enterpriseFor === modelData.name
                    readonly property bool confirmingForget: root.forgetFor === entry.forgetKey

                    readonly property string forgetKey: hidden ? ("hidden:" + modelData.signalStrength) : modelData.name

                    spacing: 4
                    Layout.fillWidth: true

                    function connectTo() {
                        root.forgetFor = "";
                        if (modelData.connected) {
                            modelData.disconnect();
                        } else if (entry.hidden) {
                            if (modelData.known)
                                modelData.connect();
                            else
                                root.hiddenOpen = true;
                        } else if (Wifi.requiresEnterprise(modelData) && !modelData.known) {
                            root.enterpriseFor = modelData.name;
                            root.passwordFor = "";
                        } else if (modelData.known || !Wifi.requiresPassword(modelData)) {
                            modelData.connect();
                        } else {
                            root.passwordFor = modelData.name;
                            root.enterpriseFor = "";
                        }
                    }

                    Connections {
                        target: entry.modelData

                        function onConnectionFailed(reason) {
                            NetworkStatus.error = NetworkStatus.failText(reason);
                            if (entry.hidden)
                                root.hiddenOpen = true;
                            else if (Wifi.requiresEnterprise(entry.modelData))
                                root.enterpriseFor = entry.modelData.name;
                            else if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout)
                                root.passwordFor = entry.modelData.name;
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: netRow.implicitHeight + 12
                        radius: 8
                        color: entry.modelData.connected ? Theme.alpha(Theme.selected, 0.16) : (netMouse.containsMouse ? Theme.alpha(Theme.selected, 0.12) : "transparent")

                        RowLayout {
                            id: netRow

                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: entry.modelData.known ? 86 : 8
                            anchors.topMargin: 8
                            anchors.bottomMargin: 8
                            spacing: 8

                            SignalMeter {
                                strength: entry.modelData.signalStrength
                                color: entry.modelData.connected ? Theme.selected : Theme.fg
                            }

                            ColumnLayout {
                                spacing: 0
                                Layout.fillWidth: true

                                StyledText {
                                    text: entry.shownName
                                    font.pixelSize: 18
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                StyledText {
                                    text: {
                                        const parts = [Math.round(entry.modelData.signalStrength * 100) + "%", Wifi.securityLabel(entry.modelData)];
                                        if (entry.modelData.state === ConnectionState.Connecting)
                                            parts.push("conectando…");
                                        else if (entry.modelData.connected)
                                            parts.push("conectado");
                                        else if (entry.modelData.known)
                                            parts.push("salva");
                                        else if (entry.hidden)
                                            parts.push("informe o nome");
                                        return parts.join(" · ");
                                    }
                                    font.pixelSize: 12
                                    opacity: 0.65
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            StyledText {
                                visible: Wifi.requiresPassword(entry.modelData)
                                text: "\uf023"
                                font.pixelSize: 16
                                opacity: 0.7
                            }
                        }

                        MouseArea {
                            id: netMouse

                            anchors.fill: parent
                            anchors.rightMargin: entry.modelData.known ? 78 : 0
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: entry.connectTo()
                        }

                        Rectangle {
                            visible: entry.modelData.known
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.rightMargin: 8
                            implicitWidth: forgetLabel.implicitWidth + 12
                            implicitHeight: 26
                            radius: 8
                            color: forgetMouse.containsMouse ? Theme.alpha(Theme.error, 0.22) : Theme.alpha(Theme.fg, 0.06)

                            StyledText {
                                id: forgetLabel

                                anchors.centerIn: parent
                                text: entry.confirmingForget ? "confirmar" : "esquecer"
                                font.pixelSize: 12
                                color: entry.confirmingForget ? Theme.error : Theme.fg
                            }

                            MouseArea {
                                id: forgetMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (entry.confirmingForget) {
                                        entry.modelData.forget();
                                        root.forgetFor = "";
                                    } else {
                                        root.forgetFor = entry.forgetKey;
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        visible: entry.askingPassword
                        spacing: 6
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8

                        TextField {
                            id: password

                            placeholderText: "Senha"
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

                    ColumnLayout {
                        visible: entry.askingEnterprise
                        spacing: 6
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8

                        TextField {
                            id: identity

                            placeholderText: "Usuário"
                            color: Theme.fg
                            placeholderTextColor: Theme.alpha(Theme.fg, 0.5)
                            font.family: Theme.fontFamily
                            font.pixelSize: 16
                            Layout.fillWidth: true
                            background: Rectangle {
                                radius: 8
                                color: Theme.alpha(Theme.fg, 0.08)
                            }
                            onVisibleChanged: if (visible) text = ""
                        }

                        TextField {
                            id: eapPassword

                            placeholderText: "Senha"
                            echoMode: TextInput.Password
                            color: Theme.fg
                            placeholderTextColor: Theme.alpha(Theme.fg, 0.5)
                            font.family: Theme.fontFamily
                            font.pixelSize: 16
                            Layout.fillWidth: true
                            background: Rectangle {
                                radius: 8
                                color: Theme.alpha(Theme.fg, 0.08)
                            }
                            onAccepted: enterpriseSubmit.clicked()
                            onVisibleChanged: if (visible) text = ""
                        }

                        QuickRow {
                            id: enterpriseSubmit

                            title: "Conectar"
                            onClicked: {
                                NetworkStatus.connectEnterprise(entry.modelData.name, identity.text, eapPassword.text);
                                root.enterpriseFor = "";
                            }
                        }
                    }
                }
            }

            Repeater {
                model: Wifi.enabled ? NetworkStatus.hiddenNetworks : []

                Rectangle {
                    id: hiddenRow

                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: hiddenBody.implicitHeight + 12
                    radius: 8
                    color: hiddenMouse.containsMouse ? Theme.alpha(Theme.selected, 0.12) : "transparent"

                    RowLayout {
                        id: hiddenBody

                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 8

                        SignalMeter {
                            strength: hiddenRow.modelData.signal
                        }

                        ColumnLayout {
                            spacing: 0
                            Layout.fillWidth: true

                            StyledText {
                                text: "Rede oculta"
                                font.pixelSize: 18
                                Layout.fillWidth: true
                            }

                            StyledText {
                                text: Math.round(hiddenRow.modelData.signal * 100) + "% · " + hiddenRow.modelData.security + " · informe o nome"
                                font.pixelSize: 12
                                opacity: 0.65
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        StyledText {
                            visible: hiddenRow.modelData.security !== "aberta"
                            text: "\uf023"
                            font.pixelSize: 16
                            opacity: 0.7
                        }
                    }

                    MouseArea {
                        id: hiddenMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.hiddenOpen = true
                    }
                }
            }

            QuickRow {
                visible: Wifi.device && Wifi.enabled && Wifi.sortedNetworks.length === 0 && NetworkStatus.hiddenNetworks.length === 0
                interactive: false
                title: "Nenhuma rede na lista"
                subtitle: Wifi.scanning ? "Varredura em andamento" : "Toque em buscar redes"
            }

            StyledText {
                visible: NetworkStatus.networkingEnabled
                text: "Outras opções"
                font.pixelSize: 12
                opacity: 0.45
                Layout.leftMargin: 12
                Layout.topMargin: 4
            }

            QuickRow {
                visible: Wifi.device && Wifi.enabled
                title: root.hiddenOpen ? "Cancelar rede oculta" : "Rede oculta"
                subtitle: "Entrar pelo nome, quando ela não aparece na lista"
                glyph: "\uf09c"
                onClicked: root.hiddenOpen = !root.hiddenOpen
            }

            ColumnLayout {
                visible: root.hiddenOpen
                spacing: 6
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8

                TextField {
                    id: hiddenSsid

                    placeholderText: "Nome da rede"
                    color: Theme.fg
                    placeholderTextColor: Theme.alpha(Theme.fg, 0.5)
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    Layout.fillWidth: true
                    background: Rectangle {
                        radius: 8
                        color: Theme.alpha(Theme.fg, 0.08)
                    }
                }

                TextField {
                    id: hiddenPassword

                    placeholderText: "Senha, se houver"
                    echoMode: TextInput.Password
                    color: Theme.fg
                    placeholderTextColor: Theme.alpha(Theme.fg, 0.5)
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    Layout.fillWidth: true
                    background: Rectangle {
                        radius: 8
                        color: Theme.alpha(Theme.fg, 0.08)
                    }
                }

                QuickRow {
                    title: "Conectar à rede oculta"
                    onClicked: {
                        NetworkStatus.connectHidden(hiddenSsid.text, hiddenPassword.text, "");
                        root.hiddenOpen = false;
                    }
                }
            }

            QuickRow {
                visible: Wifi.device && NetworkStatus.networkingEnabled
                title: NetworkStatus.hotspot ? "Desligar ponto de acesso" : (root.hotspotOpen ? "Cancelar ponto de acesso" : "Criar ponto de acesso")
                subtitle: NetworkStatus.hotspot ? (NetworkStatus.hotspotName || "Wi-Fi compartilhado") : "Outros aparelhos entram nesta rede"
                glyph: "\uf09e"
                onClicked: {
                    if (NetworkStatus.hotspot)
                        NetworkStatus.stopHotspot();
                    else
                        root.hotspotOpen = !root.hotspotOpen;
                }
            }

            ColumnLayout {
                visible: root.hotspotOpen && !NetworkStatus.hotspot
                spacing: 6
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8

                TextField {
                    id: hotspotSsid

                    placeholderText: "Nome do ponto"
                    text: "vibeshell"
                    color: Theme.fg
                    placeholderTextColor: Theme.alpha(Theme.fg, 0.5)
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    Layout.fillWidth: true
                    background: Rectangle {
                        radius: 8
                        color: Theme.alpha(Theme.fg, 0.08)
                    }
                }

                TextField {
                    id: hotspotPassword

                    placeholderText: "Senha com 8 caracteres ou mais"
                    echoMode: TextInput.Password
                    color: Theme.fg
                    placeholderTextColor: Theme.alpha(Theme.fg, 0.5)
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    Layout.fillWidth: true
                    background: Rectangle {
                        radius: 8
                        color: Theme.alpha(Theme.fg, 0.08)
                    }
                }

                QuickRow {
                    title: "Ligar ponto de acesso"
                    subtitle: hotspotPassword.text.length < 8 ? "A senha precisa de 8 caracteres" : ""
                    interactive: hotspotPassword.text.length >= 8 && hotspotSsid.text !== ""
                    onClicked: {
                        NetworkStatus.startHotspot(hotspotSsid.text, hotspotPassword.text);
                        root.hotspotOpen = false;
                    }
                }
            }

            QuickRow {
                visible: NetworkStatus.networkingEnabled
                title: "Desligar toda a rede"
                subtitle: "Corta Wi-Fi, cabo e VPN"
                glyph: "\u23fb"
                onClicked: NetworkStatus.setNetworking(false)
            }
        }
    }
}
