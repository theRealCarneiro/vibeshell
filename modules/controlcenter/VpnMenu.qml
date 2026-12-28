import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services

Submenu {
    id: root

    iconName: "vpn-symbolic"
    title: "VPN"
    settingsTitle: "Configurações de rede"
    settingsCommand: "sh -c 'command -v nm-gtk >/dev/null && exec nm-gtk --connections; exec python3 /home/gabriel/.config/quickshell/vibeshell/scripts/nm_gtk.py --connections'"

    QuickRow {
        visible: Vpn.profiles.length === 0
        interactive: false
        title: "Nenhuma VPN"
        subtitle: "Crie um perfil no NetworkManager"
    }

    QuickRow {
        visible: Vpn.error !== ""
        interactive: false
        title: "Não deu para alterar a VPN"
        subtitle: Vpn.error
    }

    Repeater {
        model: Vpn.profiles

        QuickRow {
            required property var modelData

            title: modelData.name
            subtitle: {
                if (Vpn.busy && Vpn.pendingUuid === modelData.uuid)
                    return modelData.active ? "Desconectando…" : "Conectando…";
                if (modelData.active)
                    return "Conectada · toque para desligar";
                return modelData.type === "wireguard" ? "WireGuard · toque para ligar" : "Toque para ligar";
            }
            glyph: modelData.active ? "\uf023" : "\uf09c"
            onClicked: Vpn.toggle(modelData)
        }
    }
}
