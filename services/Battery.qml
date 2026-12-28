pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    readonly property UPowerDevice device: UPower.devices.values.find(d => d.isLaptopBattery) ?? null
    readonly property bool available: device !== null && device.isPresent
    readonly property real percent: available ? device.percentage * 100 : NaN
    readonly property bool charging: available && (device.state === UPowerDeviceState.Charging || device.state === UPowerDeviceState.FullyCharged)
    readonly property string label: available ? `${Math.round(percent)}%` : "n/a"

    readonly property string iconName: {
        if (!available)
            return "battery-missing-symbolic";
        const suffix = charging ? "-charging-symbolic" : "-symbolic";
        if (percent >= 90)
            return `battery-full${suffix}`;
        if (percent >= 60)
            return `battery-good${suffix}`;
        if (percent >= 30)
            return `battery-medium${suffix}`;
        if (percent >= 10)
            return `battery-low${suffix}`;
        return `battery-caution${suffix}`;
    }
}
