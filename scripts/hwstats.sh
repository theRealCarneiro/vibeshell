#!/bin/sh
# Leituras de hardware em linhas chave=valor. Temperaturas de hwmon em miligraus.
# A NVIDIA só é consultada quando já está ativa, para não tirá-la de D3cold.

emit() {
    printf '%s=%s\n' "$1" "$2"
}

sum=0
n=0
max=0
for f in /sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq; do
    [ -r "$f" ] || continue
    v=$(cat "$f") || continue
    sum=$((sum + v))
    n=$((n + 1))
    [ "$v" -gt "$max" ] && max=$v
done
if [ "$n" -gt 0 ]; then
    emit cpu_khz_avg $((sum / n))
    emit cpu_khz_max "$max"
fi

dimm=0
for h in /sys/class/hwmon/hwmon*; do
    [ -r "$h/name" ] || continue
    name=$(cat "$h/name")
    case $name in
    dell_smm)
        [ -r "$h/temp1_input" ] && emit cpu_temp "$(cat "$h/temp1_input")"
        [ -r "$h/temp2_input" ] && emit gpu_temp "$(cat "$h/temp2_input")"
        [ -r "$h/temp3_input" ] && emit ram_temp "$(cat "$h/temp3_input")"
        [ -r "$h/temp5_input" ] && emit ambient_temp "$(cat "$h/temp5_input")"
        [ -r "$h/fan1_input" ] && emit fan_cpu "$(cat "$h/fan1_input")"
        [ -r "$h/fan2_input" ] && emit fan_board "$(cat "$h/fan2_input")"
        ;;
    nvme)
        [ -r "$h/temp1_input" ] && emit nvme_temp "$(cat "$h/temp1_input")"
        [ -r "$h/temp2_input" ] && emit nvme_temp2 "$(cat "$h/temp2_input")"
        [ -r "$h/temp3_input" ] && emit nvme_temp3 "$(cat "$h/temp3_input")"
        ;;
    spd5118)
        [ -r "$h/temp1_input" ] && emit "dimm${dimm}" "$(cat "$h/temp1_input")"
        dimm=$((dimm + 1))
        ;;
    amdgpu)
        [ -r "$h/temp1_input" ] && emit amd_temp "$(cat "$h/temp1_input")"
        if [ -r "$h/power1_average" ]; then
            emit amd_power_uw "$(cat "$h/power1_average")"
        elif [ -r "$h/power1_input" ]; then
            emit amd_power_uw "$(cat "$h/power1_input")"
        fi
        [ -r "$h/freq1_input" ] && emit amd_sclk_hz "$(cat "$h/freq1_input")"
        ;;
    mt7921_phy0)
        [ -r "$h/temp1_input" ] && emit wifi_temp "$(cat "$h/temp1_input")"
        ;;
    esac
done

for card in /sys/class/drm/card[0-9]*; do
    dev=$card/device
    [ -r "$dev/vendor" ] || continue
    [ "$(cat "$dev/vendor")" = "0x1002" ] || continue
    [ -r "$dev/gpu_busy_percent" ] || continue
    emit amd_busy "$(cat "$dev/gpu_busy_percent")"
    [ -r "$dev/mem_info_vram_used" ] && emit amd_vram_used "$(cat "$dev/mem_info_vram_used")"
    [ -r "$dev/mem_info_vram_total" ] && emit amd_vram_total "$(cat "$dev/mem_info_vram_total")"
    [ -r "$dev/mem_info_gtt_used" ] && emit amd_gtt_used "$(cat "$dev/mem_info_gtt_used")"
    break
done

nv_status=absent
nv_power=absent
for card in /sys/class/drm/card[0-9]*; do
    [ -r "$card/device/vendor" ] || continue
    [ "$(cat "$card/device/vendor")" = "0x10de" ] || continue
    if [ -r "$card/device/power_state" ]; then
        nv_power=$(cat "$card/device/power_state")
    else
        nv_power=unknown
    fi
    if [ -r "$card/device/power/runtime_status" ]; then
        nv_status=$(cat "$card/device/power/runtime_status")
    else
        nv_status=unknown
    fi
    break
done
emit nv_status "$nv_status"
emit nv_power "$nv_power"

# nvidia-smi só entra quando a GPU já está em D0 e o shell pediu a consulta.
# A consulta reinicia o tempo de ociosidade, então ela não pode se repetir enquanto a placa tenta suspender.
if [ "$1" = "query" ] && [ "$nv_power" = "D0" ] && command -v nvidia-smi >/dev/null 2>&1; then
    emit nv_queried 1
    line=$(timeout 2 nvidia-smi --query-gpu=utilization.gpu,utilization.memory,memory.used,memory.total,temperature.gpu,clocks.current.graphics,power.draw,pstate --format=csv,noheader,nounits 2>/dev/null | head -n 1)
    if [ -n "$line" ]; then
        oldifs=$IFS
        IFS=,
        # shellcheck disable=SC2086
        set -- $line
        IFS=$oldifs
        emit nv_util "$(echo "$1" | tr -d ' ')"
        emit nv_mem_util "$(echo "$2" | tr -d ' ')"
        emit nv_mem_used "$(echo "$3" | tr -d ' ')"
        emit nv_mem_total "$(echo "$4" | tr -d ' ')"
        emit nv_temp "$(echo "$5" | tr -d ' ')"
        emit nv_clock "$(echo "$6" | tr -d ' ')"
        emit nv_power_w "$(echo "$7" | tr -d ' ')"
        emit nv_pstate "$(echo "$8" | tr -d ' ')"
    fi
else
    emit nv_queried 0
fi
