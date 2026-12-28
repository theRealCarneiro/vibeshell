pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// Cabo, detalhes da conexão ativa e ações que o backend de Wi-Fi não cobre.
Singleton {
    id: root

    property bool networkingEnabled: true
    property string connectivity: ""
    property string primary: ""
    property string primaryType: ""
    property string ip: ""
    property string gateway: ""
    property string dns: ""
    property string iface: ""
    property string wifiRate: ""
    property string wiredDevice: ""
    property string wiredState: ""
    property string wiredConnection: ""
    property string wiredSpeed: ""
    property bool wiredCarrier: false
    property bool hotspot: false
    property string hotspotName: ""
    property var wiredProfiles: []
    property var hiddenNetworks: []
    property string error: ""
    property bool busy: false
    property string notice: ""
    property int lastExit: 0

    property bool primed: false
    property string lastPrimary: ""
    property string lastConnectivity: ""

    readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wiredPresent: wiredDevice !== ""
    readonly property bool wiredConnected: primaryType === "ethernet" || wiredState.indexOf("conectado") >= 0 || wiredState.indexOf("connected") >= 0
    readonly property bool portal: connectivity === "portal"
    readonly property bool limited: connectivity === "limited"
    readonly property string connectivityLabel: {
        switch (connectivity) {
        case "full":
            return "Internet";
        case "portal":
            return "Portal cativo";
        case "limited":
            return "Sem internet";
        case "none":
            return "Desconectado";
        default:
            return connectivity === "" ? "" : connectivity;
        }
    }

    function refresh() {
        if (!status.running)
            status.running = true;
    }

    function clearError() {
        error = "";
    }

    function run(command: var, doneNotice: string) {
        if (busy)
            return;
        busy = true;
        error = "";
        notice = "";
        action.doneNotice = doneNotice;
        action.command = command;
        action.running = true;
    }

    function setNetworking(on: bool) {
        run(["nmcli", "networking", on ? "on" : "off"], on ? "Rede ligada" : "Rede desligada");
    }

    function connectWired() {
        if (wiredDevice === "")
            return;
        run(["nmcli", "device", "connect", wiredDevice], "Cabo conectado");
    }

    function connectWiredProfile(name: string) {
        if (wiredDevice === "" || name === "")
            return;
        run(["nmcli", "connection", "up", name, "ifname", wiredDevice], "Cabo conectado");
    }

    function disconnectWired() {
        if (wiredDevice === "")
            return;
        run(["nmcli", "device", "disconnect", wiredDevice], "Cabo desconectado");
    }

    function connectHidden(ssid: string, password: string, enterpriseUser: string) {
        if (ssid === "")
            return;
        const cmd = ["nmcli", "device", "wifi", "connect", ssid, "hidden", "yes"];
        if (wifiDevice)
            cmd.push("ifname", wifiDevice.name);
        if (enterpriseUser !== "") {
            // Perfil WPA enterprise: o nmcli pede identidade e senha na ativação.
            run(["nmcli", "connection", "add", "type", "wifi", "con-name", ssid, "ssid", ssid, "wifi.hidden", "yes", "wifi-sec.key-mgmt", "wpa-eap", "802-1x.eap", "peap", "802-1x.phase2-auth", "mschapv2", "802-1x.identity", enterpriseUser, "802-1x.password", password], "Rede oculta salva");
            pendingUp = ssid;
            return;
        }
        if (password !== "")
            cmd.push("password", password);
        run(cmd, "Conectado a " + ssid);
    }

    function connectEnterprise(ssid: string, identity: string, password: string) {
        if (ssid === "" || identity === "" || password === "")
            return;
        pendingUp = ssid;
        run(["nmcli", "connection", "add", "type", "wifi", "con-name", ssid, "ssid", ssid, "wifi-sec.key-mgmt", "wpa-eap", "802-1x.eap", "peap", "802-1x.phase2-auth", "mschapv2", "802-1x.identity", identity, "802-1x.password", password], "Rede salva");
    }

    function startHotspot(ssid: string, password: string) {
        if (!wifiDevice || ssid === "" || password.length < 8)
            return;
        run(["nmcli", "device", "wifi", "hotspot", "ifname", wifiDevice.name, "ssid", ssid, "password", password], "Ponto de acesso ligado");
    }

    function stopHotspot() {
        if (!wifiDevice)
            return;
        run(["nmcli", "device", "disconnect", wifiDevice.name], "Ponto de acesso desligado");
    }

    function failText(reason: int): string {
        switch (reason) {
        case ConnectionFailReason.NoSecrets:
            return "A rede pediu senha";
        case ConnectionFailReason.WifiAuthTimeout:
            return "A senha não foi aceita a tempo";
        case ConnectionFailReason.WifiNetworkLost:
            return "A rede sumiu durante a conexão";
        case ConnectionFailReason.WifiClientDisconnected:
            return "A conexão caiu";
        case ConnectionFailReason.WifiClientFailed:
            return "Não deu para conectar";
        default:
            return "Falha na conexão";
        }
    }

    function apply(text: string) {
        const data = {};
        for (const line of text.split("\n")) {
            const cut = line.indexOf("=");
            if (cut < 0)
                continue;
            data[line.slice(0, cut)] = line.slice(cut + 1);
        }
        networkingEnabled = data.networking !== "disabled";
        connectivity = data.connectivity ?? "";
        primary = data.primary ?? "";
        primaryType = data.primary_type ?? "";
        ip = data.ip ?? "";
        gateway = data.gateway ?? "";
        dns = data.dns ?? "";
        iface = data.iface ?? "";
        wifiRate = data.wifi_rate ?? "";
        wiredDevice = data.wired_dev ?? "";
        wiredState = data.wired_state ?? "";
        wiredConnection = data.wired_connection ?? "";
        wiredSpeed = data.wired_speed ?? "";
        wiredCarrier = data.wired_carrier === "1";
        hotspot = data.hotspot === "yes";
        hotspotName = data.hotspot_name ?? "";
        wiredProfiles = (data.wired_profiles ?? "").split("|").filter(name => name !== "");
        hiddenNetworks = (data.hidden ?? "").split("|").filter(item => item !== "").map(item => {
            const cut = item.indexOf(":");
            const signal = cut < 0 ? item : item.slice(0, cut);
            const security = cut < 0 ? "" : item.slice(cut + 1);
            return {
                signal: Math.max(0, Math.min(1, Number(signal) / 100)),
                security: security.indexOf("802.1X") >= 0 || security.indexOf("WPA2-EAP") >= 0 ? "empresa" : (security === "" || security === "--" ? "aberta" : "senha")
            };
        }).sort((a, b) => b.signal - a.signal);

        if (!primed) {
            primed = true;
            lastPrimary = primary;
            lastConnectivity = connectivity;
            return;
        }
        if (primary !== lastPrimary) {
            if (primary !== "")
                notify("Rede", "Conectado a " + primary);
            else if (lastPrimary !== "")
                notify("Rede", "Desconectado de " + lastPrimary);
            lastPrimary = primary;
        }
        if (connectivity !== lastConnectivity) {
            if (connectivity === "portal")
                notify("Rede", "Esta rede pede login no portal");
            else if (connectivity === "limited")
                notify("Rede", "Conectado, mas sem internet");
            lastConnectivity = connectivity;
        }
    }

    function notify(title: string, body: string) {
        Quickshell.execDetached(["notify-send", "-a", "vibeshell", title, body]);
    }

    property string pendingUp: ""

    Process {
        id: status

        command: ["sh", Quickshell.shellPath("scripts/network-status.sh")]
        stdout: StdioCollector {
            onStreamFinished: root.apply(text)
        }
    }

    Process {
        id: action

        property string doneNotice: ""

        stderr: StdioCollector {
            id: actionErr
        }
        stdout: StdioCollector {
            id: actionOut
        }
        onExited: (exitCode, exitStatus) => {
            root.lastExit = exitCode;
        }
        onRunningChanged: {
            if (running)
                return;
            root.busy = false;
            const err = actionErr.text.trim();
            const out = actionOut.text.trim();
            if (err !== "" || root.lastExit !== 0) {
                const message = err !== "" ? err : out;
                root.error = message !== "" ? message.split("\n").slice(-1)[0] : "O NetworkManager recusou a ação";
                root.pendingUp = "";
            } else {
                root.notice = doneNotice;
                if (root.pendingUp !== "") {
                    const name = root.pendingUp;
                    root.pendingUp = "";
                    root.run(["nmcli", "connection", "up", name], "Conectado a " + name);
                    return;
                }
            }
            root.refresh();
        }
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
