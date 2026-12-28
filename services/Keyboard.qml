pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Configurações que o próprio teclado anuncia, via kbd-settings (scripts/keyboard.py).
Singleton {
    id: root

    property bool installed: true
    property bool available: false
    property bool loaded: false
    property var settings: []
    property var groups: []
    // Só muda quando o teclado anuncia outras configurações, para não recriar os controles a cada leitura.
    property var groupMembers: ({})
    property string error: ""

    property bool running: false
    property var active: null
    property var queue: []
    property bool refreshPending: false

    readonly property bool saving: (active?.kind === "set") || queue.length > 0
    readonly property bool reading: active?.kind === "status"
    readonly property bool busy: running

    function find(name: string): var {
        return settings.find(s => s.name === name) ?? null;
    }

    function groupOf(name: string): string {
        const i = name.indexOf("/");
        return i >= 0 ? name.substring(0, i) : "";
    }

    function namesIn(group: string): var {
        return settings.filter(s => groupOf(s.name) === group).map(s => s.name);
    }

    function refresh() {
        if (running) {
            if (active?.kind !== "status")
                refreshPending = true;
            return;
        }
        start({
            kind: "status",
            args: ["status"]
        });
    }

    function setValue(name: string, value: int, text: string) {
        const setting = find(name);
        if (!setting || setting.read_only || !available)
            return;
        if (setting.type === "enum" ? setting.text === text : setting.value === value)
            return;

        error = "";
        settings = settings.map(s => s.name === name ? Object.assign({}, s, {
                value: value,
                text: text
            }) : s);

        // Só a última alteração de cada configuração precisa ir para o teclado.
        const rest = queue.filter(q => q.name !== name);
        queue = [...rest, {
                kind: "set",
                name: name,
                args: ["set", name, setting.type === "enum" ? text : String(value)]
            }];
        if (!running)
            next();
    }

    function start(job: var) {
        active = job;
        running = true;
        started = false;
        proc.command = ["python3", Quickshell.shellPath("scripts/keyboard.py"), ...job.args];
        proc.running = true;
    }

    function next() {
        if (queue.length > 0) {
            const job = queue[0];
            queue = queue.slice(1);
            start(job);
        } else if (refreshPending) {
            refreshPending = false;
            start({
                kind: "status",
                args: ["status"]
            });
        } else {
            active = null;
            running = false;
        }
    }

    property bool started: false

    function apply(data: var) {
        const job = active;
        if (!data)
            data = {
                installed: true,
                available: false,
                error: "Resposta inválida do kbd-settings"
            };
        installed = data.installed ?? true;

        if (!data.available) {
            error = data.error ?? "Falha ao ler o teclado";
            available = false;
            queue = [];
            // Uma escrita pode ter falhado por outro motivo; relê o estado real.
            if (job?.kind === "set")
                refreshPending = true;
            return;
        }

        available = true;
        if (job?.kind === "status") {
            let list = data.settings;
            // Mantém as alterações locais que ainda estão na fila.
            for (const q of queue) {
                const local = find(q.name);
                if (local)
                    list = list.map(s => s.name === q.name ? Object.assign({}, s, {
                            value: local.value,
                            text: local.text
                        }) : s);
            }
            settings = list;
            const nextGroups = [];
            for (const s of list) {
                const g = groupOf(s.name);
                if (!nextGroups.includes(g))
                    nextGroups.push(g);
            }
            if (JSON.stringify(nextGroups) !== JSON.stringify(groups))
                groups = nextGroups;
            const members = {};
            for (const g of nextGroups)
                members[g] = namesIn(g);
            if (JSON.stringify(members) !== JSON.stringify(groupMembers))
                groupMembers = members;
            loaded = true;
            if (!keepError)
                error = "";
            keepError = false;
        }
    }

    property bool keepError: false

    Process {
        id: proc

        stdout: StdioCollector {
            id: output
        }
        onStarted: root.started = true
        onRunningChanged: {
            if (running || !root.running)
                return;
            let data = null;
            if (root.started) {
                try {
                    data = JSON.parse(output.text);
                } catch (e) {}
            }
            if (root.active?.kind === "set" && !data?.available)
                root.keepError = true;
            root.apply(data);
            root.next();
        }
    }

    Component.onCompleted: refresh()
}
