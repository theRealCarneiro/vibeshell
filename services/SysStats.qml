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
    property var cpuCores: []
    property real cpuKhzAvg: NaN
    property real cpuKhzMax: NaN
    property var loadAvg: null
    property var mem: null
    property real diskReadRate: NaN
    property real diskWriteRate: NaN
    property real netDownRate: NaN
    property real netUpRate: NaN
    property string netIface: ""
    property var mounts: ["/"]
    property var diskUsage: ({})
    // Temperaturas em °C, lidas do dell_smm e do NVMe. NaN enquanto não houver leitura.
    property real cpuTemp: NaN
    property real gpuTemp: NaN
    property real ambientTemp: NaN
    property real ramTemp: NaN
    property real nvmeTemp: NaN
    property real nvmeTemp2: NaN
    property real nvmeTemp3: NaN
    property var dimmTemps: []
    property real wifiTemp: NaN
    property int cpuFan: -1
    property int boardFan: -1
    property real amdBusy: NaN
    property real amdTemp: NaN
    property real amdVramUsed: NaN
    property real amdVramTotal: NaN
    property real amdGttUsed: NaN
    property real amdPowerW: NaN
    property real amdSclkMhz: NaN
    property string nvStatus: ""
    property string nvPower: ""
    property bool nvQuery: true
    // Enquanto a NVIDIA está ociosa, a próxima consulta espera esse instante.
    property double nvPauseUntil: 0
    readonly property int nvIdlePauseMs: 20000
    property real nvUtil: NaN
    property real nvMemUtil: NaN
    property real nvMemUsedMiB: NaN
    property real nvMemTotalMiB: NaN
    property real nvTemp: NaN
    property real nvClockMhz: NaN
    property real nvPowerW: NaN
    property string nvPstate: ""

    // A discreta só manda na barra enquanto está em D0 e a consulta está ligada.
    readonly property bool nvidiaLive: nvPower === "D0" && nvQuery && Number.isFinite(nvUtil)
    readonly property real gpuPercent: nvidiaLive ? nvUtil : amdBusy
    readonly property real gpuTempShown: nvidiaLive && Number.isFinite(nvTemp) ? nvTemp : (Number.isFinite(amdTemp) ? amdTemp : gpuTemp)

    function watchNvidia() {
        if (nvPower === "D0") {
            nvQuery = true;
            nvPauseUntil = 0;
        }
    }

    property var prevCpu: null
    property var prevIo: null
    property var prevNet: null

    readonly property var diskFsTypes: ["ext4", "ext3", "ext2", "btrfs", "xfs", "f2fs", "vfat", "exfat", "ntfs", "ntfs3", "zfs", "fuseblk", "fuse.rclone", "fuse.sshfs", "overlay", "nilfs2", "reiserfs"]
    readonly property var skipMountPrefixes: ["/proc", "/sys", "/dev", "/run/credentials", "/run/user", "/tmp", "/var/lib/nfs", "/var/lib/docker", "/var/lib/containers"]

    function formatTemp(value: real): string {
        return Number.isFinite(value) ? `${Math.round(value)}°` : "…";
    }

    // Mesmas faixas visuais da waybar: frio, morno, quente.
    function tempGlyph(value: real): string {
        if (!Number.isFinite(value) || value < 50)
            return "\uf2cb";
        if (value < 60)
            return "\uf2ca";
        if (value < 70)
            return "\uf2c9";
        if (value < 80)
            return "\uf2c8";
        return "\uf2c7";
    }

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

    function formatKhz(khz: real): string {
        if (!Number.isFinite(khz) || khz <= 0)
            return "n/a";
        return khz >= 1000000 ? `${(khz / 1000000).toFixed(2)} GHz` : `${Math.round(khz / 1000)} MHz`;
    }

    function formatMhz(mhz: real): string {
        if (!Number.isFinite(mhz) || mhz < 0)
            return "n/a";
        return mhz >= 1000 ? `${(mhz / 1000).toFixed(2)} GHz` : `${Math.round(mhz)} MHz`;
    }

    function formatWatts(watts: real): string {
        return Number.isFinite(watts) ? `${watts.toFixed(1)} W` : "n/a";
    }

    function formatRpm(rpm: int): string {
        return rpm >= 0 ? `${rpm} rpm` : "n/a";
    }

    function tempColor(value: real): color {
        if (!Number.isFinite(value) || value < 70)
            return Theme.fg;
        if (value < 80)
            return Theme.warning;
        return Theme.error;
    }

    function loadLines(): var {
        if (!loadAvg)
            return ["n/a"];
        return [loadAvg[0].toFixed(2), `${loadAvg[1].toFixed(2)}  ·  ${loadAvg[2].toFixed(2)}`, "1  ·  5  ·  15 min"];
    }

    function nvidiaLines(): var {
        if (nvPower === "")
            return ["…"];
        if (nvPower === "D3cold")
            return ["D3cold", "desligada"];
        if (nvPower !== "D0")
            return [nvPower, "sem consulta"];
        if (!nvQuery || !Number.isFinite(nvUtil))
            return ["ociosa", "aguardando D3cold"];
        return [formatPercent(nvUtil), Number.isFinite(nvMemUsedMiB) && Number.isFinite(nvMemTotalMiB) ? `${Math.round(nvMemUsedMiB)} / ${Math.round(nvMemTotalMiB)} MiB` : "", Number.isFinite(nvTemp) ? formatTemp(nvTemp) : "", Number.isFinite(nvClockMhz) ? formatMhz(nvClockMhz) : "", Number.isFinite(nvPowerW) ? formatWatts(nvPowerW) : "", nvPstate];
    }

    function updateNvidiaPoll(queried: bool) {
        if (nvPower !== "D0") {
            nvQuery = false;
            nvPauseUntil = 0;
            return;
        }
        if (queried) {
            if (Number.isFinite(nvUtil) && nvUtil > 0) {
                nvQuery = true;
                nvPauseUntil = 0;
            } else {
                // Uma leitura em 0% já segura a placa acordada. A pausa precisa ser
                // maior que o tempo de suspensão, uns 10 a 20 s, senão ela nunca dorme.
                nvQuery = false;
                nvPauseUntil = Date.now() + nvIdlePauseMs;
            }
            return;
        }
        // Continua em D0 depois da pausa: outro cliente segura a placa, então amostra de novo.
        if (Date.now() >= nvPauseUntil)
            nvQuery = true;
    }

    function amdLines(): var {
        if (!Number.isFinite(amdBusy))
            return ["…"];
        const vram = Number.isFinite(amdVramUsed) && Number.isFinite(amdVramTotal) ? `${formatBytes(amdVramUsed)} / ${formatBytes(amdVramTotal)}` : "";
        return [formatPercent(amdBusy), vram, Number.isFinite(amdGttUsed) ? `GTT ${formatBytes(amdGttUsed)}` : "", Number.isFinite(amdTemp) ? formatTemp(amdTemp) : "", Number.isFinite(amdSclkMhz) ? formatMhz(amdSclkMhz) : "", Number.isFinite(amdPowerW) ? formatWatts(amdPowerW) : ""];
    }

    function nvmeLines(): var {
        if (!Number.isFinite(nvmeTemp))
            return ["…"];
        const lines = [formatTemp(nvmeTemp), "composto"];
        if (Number.isFinite(nvmeTemp2))
            lines.push(`sensor 1  ${formatTemp(nvmeTemp2)}`);
        if (Number.isFinite(nvmeTemp3))
            lines.push(`sensor 2  ${formatTemp(nvmeTemp3)}`);
        return lines;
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

    function cpuSample(line: string): var {
        const values = line.trim().split(/\s+/).slice(1).map(Number).filter(Number.isFinite);
        if (values.length < 4)
            return null;
        return {
            idle: values[3] + (values[4] ?? 0),
            total: values.reduce((sum, v) => sum + v, 0)
        };
    }

    function cpuDelta(sample: var, prev: var): real {
        if (!sample || !prev)
            return NaN;
        const totalDelta = sample.total - prev.total;
        const idleDelta = sample.idle - prev.idle;
        return totalDelta > 0 ? Math.max(0, Math.min(100, (totalDelta - idleDelta) / totalDelta * 100)) : 0;
    }

    function parseCpu(text: string) {
        let aggregate = null;
        const cores = [];
        for (const line of text.split("\n")) {
            if (line.startsWith("cpu "))
                aggregate = cpuSample(line);
            else if (/^cpu[0-9]+ /.test(line))
                cores.push(cpuSample(line));
        }
        if (!aggregate)
            return;
        if (prevCpu) {
            cpuPercent = cpuDelta(aggregate, prevCpu);
            cpuCores = cores.map((sample, i) => cpuDelta(sample, prevCpu.cores?.[i]));
        }
        prevCpu = {
            idle: aggregate.idle,
            total: aggregate.total,
            cores
        };
    }

    function parseLoad(text: string) {
        const parts = text.trim().split(/\s+/).slice(0, 3).map(Number);
        if (parts.length === 3 && parts.every(Number.isFinite))
            loadAvg = parts;
    }

    function hwNumber(value: string): real {
        if (value === undefined || value === "" || value === "[N/A]" || value === "N/A")
            return NaN;
        const n = Number(value);
        return Number.isFinite(n) ? n : NaN;
    }

    function parseHw(text: string) {
        const map = {};
        for (const line of text.split("\n")) {
            const i = line.indexOf("=");
            if (i <= 0)
                continue;
            map[line.slice(0, i)] = line.slice(i + 1).trim();
        }
        const milli = key => {
            const n = hwNumber(map[key]);
            return Number.isFinite(n) ? n / 1000 : NaN;
        };
        cpuTemp = milli("cpu_temp");
        gpuTemp = milli("gpu_temp");
        ramTemp = milli("ram_temp");
        ambientTemp = milli("ambient_temp");
        nvmeTemp = milli("nvme_temp");
        nvmeTemp2 = milli("nvme_temp2");
        nvmeTemp3 = milli("nvme_temp3");
        wifiTemp = milli("wifi_temp");
        amdTemp = milli("amd_temp");
        const dimms = [];
        for (let i = 0; map[`dimm${i}`] !== undefined; i++)
            dimms.push(milli(`dimm${i}`));
        dimmTemps = dimms;
        cpuKhzAvg = hwNumber(map.cpu_khz_avg);
        cpuKhzMax = hwNumber(map.cpu_khz_max);
        const fanCpu = hwNumber(map.fan_cpu);
        const fanBoard = hwNumber(map.fan_board);
        cpuFan = Number.isFinite(fanCpu) ? fanCpu : -1;
        boardFan = Number.isFinite(fanBoard) ? fanBoard : -1;
        amdBusy = hwNumber(map.amd_busy);
        amdVramUsed = hwNumber(map.amd_vram_used);
        amdVramTotal = hwNumber(map.amd_vram_total);
        amdGttUsed = hwNumber(map.amd_gtt_used);
        const amdPower = hwNumber(map.amd_power_uw);
        amdPowerW = Number.isFinite(amdPower) ? amdPower / 1000000 : NaN;
        const amdSclk = hwNumber(map.amd_sclk_hz);
        amdSclkMhz = Number.isFinite(amdSclk) ? amdSclk / 1000000 : NaN;
        nvStatus = map.nv_status ?? "";
        nvPower = map.nv_power ?? "";
        const queried = map.nv_queried === "1";
        if (queried) {
            nvUtil = hwNumber(map.nv_util);
            nvMemUtil = hwNumber(map.nv_mem_util);
            nvMemUsedMiB = hwNumber(map.nv_mem_used);
            nvMemTotalMiB = hwNumber(map.nv_mem_total);
            nvTemp = hwNumber(map.nv_temp);
            nvClockMhz = hwNumber(map.nv_clock);
            nvPowerW = hwNumber(map.nv_power_w);
            nvPstate = map.nv_pstate ?? "";
        } else {
            nvUtil = NaN;
            nvTemp = NaN;
        }
        updateNvidiaPoll(queried);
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
        id: loadavg

        path: "/proc/loadavg"
        onLoaded: root.parseLoad(text())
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
        id: hwstats

        command: root.nvQuery ? ["sh", Quickshell.shellPath("scripts/hwstats.sh"), "query"] : ["sh", Quickshell.shellPath("scripts/hwstats.sh")]
        stdout: StdioCollector {
            onStreamFinished: root.parseHw(text)
        }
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
            loadavg.reload();
            diskstats.reload();
            route.reload();
            netdev.reload();
            if (!df.running)
                df.running = true;
            if (!hwstats.running)
                hwstats.running = true;
        }
    }
}
