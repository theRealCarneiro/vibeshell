pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool enabled: Networking.wifiEnabled
    readonly property bool scanning: device?.scannerEnabled ?? false
    readonly property var networks: device ? device.networks.values : []
    readonly property var active: networks.find(n => n.connected) ?? null
    readonly property bool connecting: networks.some(n => n.state === ConnectionState.Connecting)

    // Uma entrada por SSID (a mais forte). Rede sem nome entra como oculta.
    readonly property var sortedNetworks: {
        const bySsid = new Map();
        const hidden = [];
        for (const n of networks) {
            if (!n.name) {
                hidden.push(n);
                continue;
            }
            const existing = bySsid.get(n.name);
            if (!existing || n.connected || (!existing.connected && n.signalStrength > existing.signalStrength))
                bySsid.set(n.name, n);
        }
        const named = [...bySsid.values()];
        hidden.sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength));
        return named.concat(hidden).sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength));
    }

    function displayName(network): string {
        return network && network.name ? network.name : "Rede oculta";
    }

    readonly property string iconName: {
        if (!device || !enabled)
            return "network-wireless-disabled-symbolic";
        if (connecting)
            return "network-wireless-acquiring-symbolic";
        if (!active)
            return "network-wireless-offline-symbolic";
        return signalIcon(active.signalStrength);
    }

    function signalIcon(strength: real): string {
        if (strength >= 0.8)
            return "network-wireless-signal-excellent-symbolic";
        if (strength >= 0.55)
            return "network-wireless-signal-good-symbolic";
        if (strength >= 0.3)
            return "network-wireless-signal-ok-symbolic";
        if (strength > 0.05)
            return "network-wireless-signal-weak-symbolic";
        return "network-wireless-signal-none-symbolic";
    }

    function requiresPassword(network): bool {
        return network.security !== WifiSecurityType.Open && network.security !== WifiSecurityType.Owe;
    }

    function requiresEnterprise(network): bool {
        return network.security === WifiSecurityType.WpaEap || network.security === WifiSecurityType.Wpa2Eap || network.security === WifiSecurityType.Wpa3SuiteB192;
    }

    function securityLabel(network): string {
        if (requiresEnterprise(network))
            return "empresa";
        if (requiresPassword(network))
            return "senha";
        return "aberta";
    }

    function toggle() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }
}
