pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    readonly property int intervalMs: (Config.quickStats.interval_seconds ?? 2) * 1000
    readonly property var diskConfig: Config.quickStats.disk ?? {}

    property real cpuPercent: NaN
    property var mem: null
    property real diskReadRate: NaN
    property real diskWriteRate: NaN
    property real netDownRate: NaN
    property real netUpRate: NaN
    property string netIface: ""
    property var mounts: ["/"]
    property var diskUsage: ({})

    property var prevCpu: null
    property var prevIo: null
    property var prevNet: null

    readonly property var diskFsTypes: ["ext4", "ext3", "ext2", "btrfs", "xfs", "f2fs", "vfat", "exfat", "ntfs", "ntfs3", "zfs", "fuseblk", "fuse.rclone", "fuse.sshfs", "overlay", "nilfs2", "reiserfs"]
    readonly property var skipMountPrefixes: ["/proc", "/sys", "/dev", "/run/credentials", "/run/user", "/tmp", "/var/lib/nfs", "/var/lib/docker", "/var/lib/containers"]

    function formatPercent(value: real): string {
        return Number.isFinite(value) ? `${Math.round(value)}%` : "n/a";
    }

    function formatBytes(bytes: real): string {
        if (!Number.isFinite(bytes) || bytes < 0)
            return "n/a";
        const units = ["B", "KiB", "MiB", "GiB", "TiB"];
        let value = bytes;
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        const digits = value >= 100 || unit === 0 ? 0 : value >= 10 ? 1 : 2;
        return `${value.toFixed(digits)} ${units[unit]}`;
    }

    function formatRate(bytesPerSecond: real): string {
        return Number.isFinite(bytesPerSecond) && bytesPerSecond >= 0 ? `${formatBytes(bytesPerSecond)}/s` : "n/a";
    }

    function memPercent(): real {
        return mem ? (mem.memTotal - mem.memAvailable) / mem.memTotal * 100 : NaN;
    }

    function memoryLines(): var {
        if (!mem)
            return ["n/a"];
        const used = mem.memTotal - mem.memAvailable;
        return [formatPercent(memPercent()), `${formatBytes(used)} / ${formatBytes(mem.memTotal)}`, `${formatBytes(mem.memFree)} livre`, `${formatBytes(mem.cached)} cache`];
    }

    function swapLines(): var {
        if (!mem)
            return ["n/a"];
        if (mem.swapTotal <= 0)
            return ["—", "sem swap"];
        const used = mem.swapTotal - mem.swapFree;
        return [formatPercent(used / mem.swapTotal * 100), `${formatBytes(used)} / ${formatBytes(mem.swapTotal)}`, `${formatBytes(mem.swapFree)} livre`, `${formatBytes(mem.swapCached)} cache`];
    }

    function diskIoLines(): var {
        if (!Number.isFinite(diskReadRate))
            return ["…", "", "leitura / escrita"];
        return [`↓ ${formatRate(diskReadRate)}`, `↑ ${formatRate(diskWriteRate)}`, "leitura / escrita"];
    }

    function networkLines(): var {
        if (!Number.isFinite(netDownRate))
            return ["…", "", netIface || "rede"];
        return [`↓ ${formatRate(netDownRate)}`, `↑ ${formatRate(netUpRate)}`, netIface || "rede"];
    }

    function diskLines(mount: string): var {
        const usage = diskUsage[mount];
        if (!usage)
            return ["n/a"];
        return [formatPercent(usage.percent), `${formatBytes(usage.used)} / ${formatBytes(usage.total)}`, `${formatBytes(usage.free)} livre`];
    }

    function parseCpu(text: string) {
        const line = text.split("\n").find(row => row.startsWith("cpu "));
        if (!line)
            return;
        const values = line.trim().split(/\s+/).slice(1).map(Number).filter(Number.isFinite);
        if (values.length < 4)
            return;
        const sample = {
            idle: values[3] + (values[4] ?? 0),
            total: values.reduce((sum, v) => sum + v, 0)
        };
        if (prevCpu) {
            const totalDelta = sample.total - prevCpu.total;
            const idleDelta = sample.idle - prevCpu.idle;
            cpuPercent = totalDelta > 0 ? Math.max(0, Math.min(100, (totalDelta - idleDelta) / totalDelta * 100)) : 0;
        }
        prevCpu = sample;
    }

    function parseMem(text: string) {
        const read = key => {
            const match = text.match(new RegExp(`^${key}:\\s+(\\d+)`, "m"));
            return match ? Number(match[1]) * 1024 : 0;
        };
        const memTotal = read("MemTotal");
        if (memTotal <= 0)
            return;
        mem = {
            memTotal,
            memAvailable: read("MemAvailable"),
            memFree: read("MemFree"),
            cached: read("Buffers") + read("Cached"),
            swapTotal: read("SwapTotal"),
            swapFree: read("SwapFree"),
            swapCached: read("SwapCached")
        };
    }

    function parseDiskIo(text: string) {
        const skip = /^(loop|ram|dm-|zram|md\d|sr\d|fd\d)/;
        let read = 0;
        let write = 0;
        for (const line of text.split("\n")) {
            const parts = line.trim().split(/\s+/);
            if (parts.length < 14 || skip.test(parts[2]))
                continue;
            read += Number(parts[5]) * 512;
            write += Number(parts[9]) * 512;
        }
        const now = Date.now();
        if (prevIo) {
            const dt = (now - prevIo.time) / 1000;
            diskReadRate = dt > 0 ? Math.max(0, read - prevIo.read) / dt : 0;
            diskWriteRate = dt > 0 ? Math.max(0, write - prevIo.write) / dt : 0;
        }
        prevIo = {
            read,
            write,
            time: now
        };
    }

    function parseRoute(text: string) {
        for (const line of text.split("\n").slice(1)) {
            const parts = line.trim().split(/\s+/);
            if (parts.length >= 2 && parts[1] === "00000000" && parts[0] !== "lo") {
                netIface = parts[0];
                return;
            }
        }
        netIface = "";
    }

    function parseNetDev(text: string) {
        let rx = 0;
        let tx = 0;
        let matched = false;
        for (const line of text.split("\n").slice(2)) {
            const colon = line.indexOf(":");
            if (colon < 0)
                continue;
            const name = line.slice(0, colon).trim();
            if (netIface) {
                if (name !== netIface)
                    continue;
            } else if (name === "lo" || /^(docker|veth|br-|virbr)/.test(name)) {
                continue;
            }
            const values = line.slice(colon + 1).trim().split(/\s+/).map(Number);
            if (values.length < 16)
                continue;
            rx += values[0];
            tx += values[8];
            matched = true;
        }
        if (!matched)
            return;
        const now = Date.now();
        if (prevNet && prevNet.iface === netIface) {
            const dt = (now - prevNet.time) / 1000;
            netDownRate = dt > 0 ? Math.max(0, rx - prevNet.rx) / dt : 0;
            netUpRate = dt > 0 ? Math.max(0, tx - prevNet.tx) / dt : 0;
        }
        prevNet = {
            rx,
            tx,
            iface: netIface,
            time: now
        };
    }

    function listMounts(text: string): var {
        if (diskConfig.mounts?.length)
            return [...new Set(diskConfig.mounts)];

        const exclude = diskConfig.exclude ?? [];
        const found = [];
        for (const line of text.split("\n")) {
            const parts = line.split(/\s+/);
            if (parts.length < 3)
                continue;
            const mount = parts[1].replace(/\\040/g, " ");
            if (!diskFsTypes.includes(parts[2]) || exclude.includes(mount))
                continue;
            if (skipMountPrefixes.some(prefix => mount === prefix || mount.startsWith(`${prefix}/`)))
                continue;
            if (mount.startsWith("/snap/") || found.includes(mount))
                continue;
            found.push(mount);
        }
        found.sort((a, b) => a === "/" ? -1 : b === "/" ? 1 : a.localeCompare(b));
        return found.length > 0 ? found : ["/"];
    }

    function parseDf(text: string) {
        const usage = {};
        for (const line of text.trim().split("\n").slice(1)) {
            const parts = line.trim().split(/\s+/);
            if (parts.length < 3)
                continue;
            const free = Number(parts[parts.length - 1]);
            const total = Number(parts[parts.length - 2]);
            const mount = parts.slice(0, parts.length - 2).join(" ");
            if (!(total > 0))
                continue;
            usage[mount] = {
                total,
                free,
                used: total - free,
                percent: (total - free) / total * 100
            };
        }
        diskUsage = usage;
    }

    Component.onCompleted: mounts = listMounts(mountsView.text())

    FileView {
        id: mountsView

        path: "/proc/mounts"
        blockLoading: true
    }

    FileView {
        id: stat

        path: "/proc/stat"
        onLoaded: root.parseCpu(text())
    }

    FileView {
        id: meminfo

        path: "/proc/meminfo"
        onLoaded: root.parseMem(text())
    }

    FileView {
        id: diskstats

        path: "/proc/diskstats"
        onLoaded: root.parseDiskIo(text())
    }

    FileView {
        id: route

        path: "/proc/net/route"
        onLoaded: root.parseRoute(text())
    }

    FileView {
        id: netdev

        path: "/proc/net/dev"
        onLoaded: root.parseNetDev(text())
    }

    Process {
        id: df

        command: ["timeout", "5", "df", "-B1", "--output=target,size,avail", ...root.mounts]
        stdout: StdioCollector {
            onStreamFinished: root.parseDf(text)
        }
    }

    Timer {
        interval: root.intervalMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            diskstats.reload();
            route.reload();
            netdev.reload();
            if (!df.running)
                df.running = true;
        }
    }
}
