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

    // Uma entrada por SSID (a mais forte), rede conectada primeiro.
    readonly property var sortedNetworks: {
        const bySsid = new Map();
        for (const n of networks) {
            if (!n.name)
                continue;
            const existing = bySsid.get(n.name);
            if (!existing || n.connected || (!existing.connected && n.signalStrength > existing.signalStrength))
                bySsid.set(n.name, n);
        }
        return [...bySsid.values()].sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength));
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

    function toggle() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }
}
