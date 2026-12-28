#!/bin/sh
# Estado de rede para o shell: uma chave por linha.
set -eu

emit() {
    printf '%s=%s\n' "$1" "$2"
}

networking=$(nmcli -t networking 2>/dev/null || echo unknown)
emit networking "$networking"

connectivity=$(nmcli -t -f CONNECTIVITY general 2>/dev/null || echo unknown)
emit connectivity "$connectivity"

wifi_dev=""
wired_dev=""
primary=""
primary_type=""
primary_dev=""

while IFS=: read -r dev type state connection; do
    [ -n "$dev" ] || continue
    case "$type" in
    wifi)
        [ -z "$wifi_dev" ] && wifi_dev=$dev
        ;;
    ethernet)
        [ -z "$wired_dev" ] && wired_dev=$dev
        ;;
    esac
    if [ "$state" = "connected" ] && [ "$type" != "loopback" ] && [ "$type" != "wifi-p2p" ]; then
        # Prefere cabo quando os dois estão ativos; senão, a primeira conexão útil.
        if [ -z "$primary" ] || [ "$type" = "ethernet" ]; then
            primary=$connection
            primary_type=$type
            primary_dev=$dev
        fi
    fi
done <<EOF
$(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status)
EOF

emit wifi_dev "$wifi_dev"
emit wired_dev "$wired_dev"
emit primary "$primary"
emit primary_type "$primary_type"
emit primary_dev "$primary_dev"

if [ -n "$wired_dev" ]; then
    wired_state=$(nmcli -t -f GENERAL.STATE device show "$wired_dev" | cut -d: -f2-)
    wired_connection=$(nmcli -t -f GENERAL.CONNECTION device show "$wired_dev" | cut -d: -f2-)
    emit wired_state "$wired_state"
    emit wired_connection "$wired_connection"
    if [ -r "/sys/class/net/$wired_dev/speed" ]; then
        emit wired_speed "$(cat "/sys/class/net/$wired_dev/speed" 2>/dev/null || true)"
    fi
    carrier=$(cat "/sys/class/net/$wired_dev/carrier" 2>/dev/null || echo 0)
    emit wired_carrier "$carrier"
fi

wired_profiles=$(nmcli -t -f NAME,TYPE connection show | awk -F: '$2 == "802-3-ethernet" { print $1 }' | paste -sd '|' -)
emit wired_profiles "$wired_profiles"

detail_dev=$primary_dev
[ -n "$detail_dev" ] || detail_dev=$wifi_dev
if [ -n "$detail_dev" ]; then
    ip=$(nmcli -t -f IP4.ADDRESS device show "$detail_dev" | head -1 | cut -d: -f2- | cut -d/ -f1)
    gateway=$(nmcli -t -f IP4.GATEWAY device show "$detail_dev" | cut -d: -f2-)
    dns=$(nmcli -t -f IP4.DNS device show "$detail_dev" | cut -d: -f2- | paste -sd, -)
    emit ip "$ip"
    emit gateway "$gateway"
    emit dns "$dns"
    emit iface "$detail_dev"
fi

hotspot=no
if [ -n "$wifi_dev" ] && iw dev "$wifi_dev" info 2>/dev/null | grep -q 'type AP'; then
    hotspot=yes
fi
emit hotspot "$hotspot"

if [ -n "$wifi_dev" ] && [ "$hotspot" = no ]; then
    rate=$(iw dev "$wifi_dev" link 2>/dev/null | awk '/tx bitrate:/ { print $3 " " $4; exit }')
    emit wifi_rate "$rate"
fi

hotspot_name=""
if [ "$hotspot" = yes ] && [ -n "$wifi_dev" ]; then
    hotspot_name=$(nmcli -t -f GENERAL.CONNECTION device show "$wifi_dev" | cut -d: -f2-)
fi
emit hotspot_name "$hotspot_name"

# O backend do Quickshell descarta SSID vazio; o nmcli ainda enxerga a rede oculta.
hidden=""
if [ -n "$wifi_dev" ]; then
    hidden=$(nmcli -t -f SSID,SIGNAL,SECURITY device wifi list --rescan no | awk -F: '
        $1 == "" {
            signal = $2
            security = $3
            for (i = 4; i <= NF; i++)
                security = security ":" $i
            if (hidden != "")
                hidden = hidden "|"
            hidden = hidden signal ":" security
        }
        END { print hidden }
    ')
fi
emit hidden "$hidden"
