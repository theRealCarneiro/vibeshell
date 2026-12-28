pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// VPNs do NetworkManager: perfis vpn e wireguard.
Singleton {
    id: root

    property var profiles: []
    property bool busy: false
    property string pendingUuid: ""
    property string error: ""

    readonly property var active: profiles.filter(p => p.active)
    readonly property bool connected: active.length > 0
    readonly property string summary: {
        if (profiles.length === 0)
            return "Nenhuma VPN";
        if (busy)
            return connected ? "Desconectando…" : "Conectando…";
        if (active.length === 1)
            return active[0].name;
        if (active.length > 1)
            return `${active.length} ativas`;
        if (profiles.length === 1)
            return profiles[0].name;
        return `${profiles.length} configuradas`;
    }

    function refresh() {
        if (!list.running)
            list.running = true;
    }

    function toggle(profile) {
        if (busy || !profile)
            return;
        busy = true;
        pendingUuid = profile.uuid;
        error = "";
        action.command = ["nmcli", "connection", profile.active ? "down" : "up", "uuid", profile.uuid];
        action.running = true;
    }

    // Um perfil só: o botão principal liga e desliga. Vários: quem chama abre a lista.
    function togglePrimary() {
        if (profiles.length === 1)
            toggle(profiles[0]);
        else if (active.length === 1)
            toggle(active[0]);
    }

    function parse(text: string, activeText: string) {
        const activeIds = {};
        for (const line of activeText.split("\n")) {
            const uuid = line.trim();
            if (uuid)
                activeIds[uuid] = true;
        }
        const next = [];
        for (const line of text.split("\n")) {
            if (!line)
                continue;
            const parts = line.split(":");
            if (parts.length < 3)
                continue;
            const type = parts[1];
            if (type !== "vpn" && type !== "wireguard")
                continue;
            next.push({
                uuid: parts[0],
                type,
                name: parts.slice(2).join(":").replace(/\\:/g, ":"),
                active: activeIds[parts[0]] === true
            });
        }
        next.sort((a, b) => (b.active - a.active) || a.name.localeCompare(b.name));
        profiles = next;
    }

    Process {
        id: list

        command: ["nmcli", "-t", "-f", "UUID,TYPE,NAME", "connection", "show"]
        stdout: StdioCollector {
            id: listOut

            onStreamFinished: activeList.pending = text
        }
        onRunningChanged: {
            if (!running && activeList.pending !== null && !activeList.running)
                activeList.running = true;
        }
    }

    Process {
        id: activeList

        property var pending: null

        command: ["nmcli", "-t", "-f", "UUID", "connection", "show", "--active"]
        stdout: StdioCollector {
            id: activeOut

            onStreamFinished: {
                root.parse(listOut.text, text);
                activeList.pending = null;
            }
        }
    }

    Process {
        id: action

        stderr: StdioCollector {
            id: actionErr
        }
        onRunningChanged: {
            if (running)
                return;
            root.busy = false;
            root.pendingUuid = "";
            const err = actionErr.text.trim();
            if (err)
                root.error = err.split("\n").slice(-1)[0];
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
