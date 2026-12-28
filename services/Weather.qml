pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Clima via Open-Meteo (sem chave). Localização: config > cache 24h > IP > fallback.
Singleton {
    id: root

    readonly property var cfg: Config.clock.weather ?? {}

    property string locationName: "Localizando…"
    property string temperature: "…"
    property string summary: ""
    property string details: ""
    property string iconName: "weather-few-clouds-symbolic"

    readonly property string cacheDir: `${Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache"}/vibeshell`
    readonly property string cacheFile: `${cacheDir}/weather-geo.json`
    readonly property int cacheMaxAgeSec: 24 * 60 * 60
    readonly property var geoEndpoints: ["https://ipwho.is/", "https://ipapi.co/json/"]
    readonly property var fallback: ({
            lat: -19.9167,
            lon: -43.9345,
            name: "Belo Horizonte"
        })

    property var coords: null

    function request(url: string, callback) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let data = null;
            if (xhr.status === 200) {
                try {
                    data = JSON.parse(xhr.responseText);
                } catch (e) {}
            }
            callback(data);
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function resolveCoords() {
        if (cfg.latitude != null && cfg.longitude != null) {
            coords = {
                lat: cfg.latitude,
                lon: cfg.longitude,
                name: cfg.location_name ?? ""
            };
            return;
        }

        try {
            const cached = JSON.parse(cacheView.text());
            const age = Date.now() / 1000 - cached.ts;
            if (typeof cached.lat === "number" && typeof cached.lon === "number" && age < cacheMaxAgeSec) {
                coords = cached;
                return;
            }
        } catch (e) {}

        fetchCoordsByIp(0);
    }

    function fetchCoordsByIp(index: int) {
        if (index >= geoEndpoints.length) {
            coords = fallback;
            return;
        }

        request(geoEndpoints[index], data => {
            const lat = data?.latitude ?? data?.lat;
            const lon = data?.longitude ?? data?.lon;
            if (!data || data.success === false || typeof lat !== "number" || typeof lon !== "number") {
                fetchCoordsByIp(index + 1);
                return;
            }

            const found = {
                lat,
                lon,
                name: data.city ?? "",
                ts: Math.floor(Date.now() / 1000)
            };
            cacheWriter.command = ["sh", "-c", 'mkdir -p "$1" && printf %s "$2" > "$3"', "sh", cacheDir, JSON.stringify(found), cacheFile];
            cacheWriter.running = true;
            coords = found;
        });
    }

    function refresh() {
        if (!coords)
            return;

        const url = "https://api.open-meteo.com/v1/forecast" + `?latitude=${coords.lat}&longitude=${coords.lon}` + "&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m,wind_direction_10m,is_day" + "&timezone=auto";

        request(url, data => {
            const current = data?.current;
            if (!current) {
                locationName = coords.name || "Clima";
                temperature = "Sem conexão";
                summary = "";
                details = "";
                iconName = "weather-severe-alert-symbolic";
                retryTimer.restart();
                return;
            }

            const info = describe(current.weather_code, current.is_day === 1);
            locationName = coords.name || "Clima";
            temperature = `${Math.round(current.temperature_2m)}°`;
            summary = info.text;
            iconName = info.icon;
            details = [`Vento ${Math.round(current.wind_speed_10m)} km/h ${cardinal(current.wind_direction_10m)}`, `Umidade ${Math.round(current.relative_humidity_2m)}%`].join(" · ");
        });
    }

    function cardinal(degrees: real): string {
        const names = ["N", "NE", "L", "SE", "S", "SO", "O", "NO"];
        return names[Math.round(((degrees % 360) + 360) % 360 / 45) % 8];
    }

    // Códigos WMO: https://open-meteo.com/en/docs#weathervariables
    function describe(code: int, isDay: bool): var {
        const clear = isDay ? "weather-clear-symbolic" : "weather-clear-night-symbolic";
        const few = isDay ? "weather-few-clouds-symbolic" : "weather-few-clouds-night-symbolic";
        const table = {
            0: ["Céu limpo", clear],
            1: ["Predominantemente limpo", few],
            2: ["Parcialmente nublado", few],
            3: ["Nublado", "weather-overcast-symbolic"],
            45: ["Nevoeiro", "weather-fog-symbolic"],
            48: ["Nevoeiro com geada", "weather-fog-symbolic"],
            51: ["Garoa fraca", "weather-showers-scattered-symbolic"],
            53: ["Garoa", "weather-showers-scattered-symbolic"],
            55: ["Garoa forte", "weather-showers-scattered-symbolic"],
            56: ["Garoa congelante", "weather-showers-scattered-symbolic"],
            57: ["Garoa congelante forte", "weather-showers-scattered-symbolic"],
            61: ["Chuva fraca", "weather-showers-symbolic"],
            63: ["Chuva", "weather-showers-symbolic"],
            65: ["Chuva forte", "weather-showers-symbolic"],
            66: ["Chuva congelante", "weather-showers-symbolic"],
            67: ["Chuva congelante forte", "weather-showers-symbolic"],
            71: ["Neve fraca", "weather-snow-symbolic"],
            73: ["Neve", "weather-snow-symbolic"],
            75: ["Neve forte", "weather-snow-symbolic"],
            77: ["Grãos de neve", "weather-snow-symbolic"],
            80: ["Pancadas de chuva fracas", "weather-showers-symbolic"],
            81: ["Pancadas de chuva", "weather-showers-symbolic"],
            82: ["Pancadas de chuva fortes", "weather-showers-symbolic"],
            85: ["Pancadas de neve", "weather-snow-symbolic"],
            86: ["Pancadas de neve fortes", "weather-snow-symbolic"],
            95: ["Trovoada", "weather-storm-symbolic"],
            96: ["Trovoada com granizo", "weather-storm-symbolic"],
            99: ["Trovoada com granizo forte", "weather-storm-symbolic"]
        };
        const entry = table[code] ?? ["", few];
        return {
            text: entry[0],
            icon: entry[1]
        };
    }

    onCoordsChanged: refresh()
    Component.onCompleted: resolveCoords()

    FileView {
        id: cacheView

        path: root.cacheFile
        blockLoading: true
        printErrors: false
    }

    Process {
        id: cacheWriter
    }

    Timer {
        interval: (root.cfg.refresh_minutes ?? 30) * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Timer {
        id: retryTimer

        interval: 5 * 60 * 1000
        onTriggered: {
            if (root.coords === root.fallback)
                root.resolveCoords();
            else
                root.refresh();
        }
    }
}
