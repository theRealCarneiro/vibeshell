#!/usr/bin/env python3
"""Lê e grava a configuração do Fallen Pantera (pantera-pro-linux) e imprime o estado em JSON.

Uso:
    pantera.py status
    pantera.py polling 125|250|500|1000
    pantera.py stage ÍNDICE           (estágio de DPI ativo, a partir de 0)
    pantera.py stages 1-8             (quantos estágios ficam ativos)
    pantera.py dpi ÍNDICE DPI
    pantera.py led MODO RRGGBB VELOCIDADE BRILHO   (níveis 1-10)
    pantera.py set lod|debounce|angle_snap|ripple|motion_sync|led_off_moving|sleep|auto_sleep VALOR

sleep e auto_sleep em segundos. Toda chamada imprime uma linha JSON e sai com 0.
"""

import json
import os
import sys

sys.path.insert(0, os.environ.get("PANTERA_LIB", "/usr/lib/pantera-pro-linux"))
import pantera as P  # noqa: E402

SETTINGS = {
    "lod": "lod", "debounce": "debounce", "angle_snap": "angle_snap", "ripple": "ripple",
    "motion_sync": "motion_sync", "led_off_moving": "led_off_moving",
}


def is_awake(m) -> bool:
    # Leitura curta da EEPROM: com o mouse dormindo só o receptor responde.
    try:
        r = m.transact([P.CMD_READ, 0, 0, 0, 1], timeout=0.3, retries=1)
        return r[1] == 0
    except IOError:
        return False


def status(m) -> dict:
    out = {"available": True, "online": False, "awake": False}
    try:
        r = m.transact([P.CMD_POWER], timeout=0.5, retries=2)
    except IOError:
        return out
    if r[1] != 0:
        return out
    out.update(online=True, battery=r[5], charging=bool(r[6]))
    if not is_awake(m):
        return out

    cfg = m.read_eeprom(0, P.CONFIG_SIZE)

    def pair(name):
        return cfg[P.PAIRS[name]]

    m_, r_, g_, b_, spd, bri = cfg[0xA0:0xA6]
    speed, brightness = P.led_levels(m_, spd, bri)
    out.update(
        awake=True,
        polling=P.CODE_TO_POLL.get(pair("polling")),
        stages=pair("stages"),
        current=pair("current"),
        dpi=[P.decode_dpi(cfg[0x0C + 4 * i: 0x10 + 4 * i])[0] for i in range(8)],
        led={
            "mode": P.LED_MODE_NAMES.get(m_, "off"),
            "color": f"{r_:02x}{g_:02x}{b_:02x}",
            "speed": speed,
            "brightness": brightness,
        },
        lod=pair("lod"),
        debounce=pair("debounce"),
        motion_sync=bool(pair("motion_sync")),
        angle_snap=bool(pair("angle_snap")),
        ripple=bool(pair("ripple")),
        led_off_moving=bool(pair("led_off_moving")),
        sleep_s=pair("sleep") * 10,
        auto_sleep_s=pair("auto_sleep") * 10,
    )
    return out


def apply(m, args: list[str]) -> None:
    match args:
        case ["polling", hz]:
            m.write_pair(P.PAIRS["polling"], P.POLL_TO_CODE[int(hz)])
        case ["stage", index]:
            n = m.read_eeprom(P.PAIRS["stages"], 1)[0]
            if not 0 <= int(index) < n:
                raise ValueError(f"estágio fora da faixa (0-{n - 1})")
            m.write_pair(P.PAIRS["current"], int(index))
        case ["stages", count]:
            count = int(count)
            if not 1 <= count <= 8:
                raise ValueError("estágios: 1 a 8")
            cur = m.read_eeprom(P.PAIRS["current"], 1)[0]
            m.write_pair(P.PAIRS["stages"], count)
            if cur >= count:
                m.write_pair(P.PAIRS["current"], 0)
        case ["dpi", index, dpi]:
            m.write_eeprom(0x0C + 4 * int(index), P.encode_dpi(int(dpi)))
        case ["led", mode, color, speed, brightness]:
            rgb = [int(color[i:i + 2], 16) for i in (0, 2, 4)]
            current = m.read_eeprom(0xA0, 7)
            m.write_eeprom(0xA0, P.encode_led(P.LED_MODES[mode], rgb, int(speed), int(brightness), current))
        case ["set", "sleep", seconds]:
            m.write_pair(P.PAIRS["sleep"], int(seconds) // 10)
        case ["set", "auto_sleep", seconds]:
            if int(seconds) // 10 not in P.AUTO_SLEEP_VALUES:
                raise ValueError("auto_sleep inválido")
            m.write_pair(P.PAIRS["auto_sleep"], int(seconds) // 10)
        case ["set", name, value] if name in SETTINGS:
            m.write_pair(P.PAIRS[SETTINGS[name]], int(value))
        case _:
            sys.exit(__doc__)


def main() -> None:
    args = sys.argv[1:] or ["status"]
    try:
        m = P.Pantera()
    except Exception as ex:  # noqa: BLE001 (sem receptor, sem permissão)
        print(json.dumps({"available": False, "error": str(ex)}))
        return
    error = None
    try:
        if args != ["status"]:
            try:
                apply(m, args)
            except (IOError, ValueError, KeyError) as ex:
                error = str(ex)
        out = status(m)
    except IOError as ex:
        out = {"available": True, "online": False, "awake": False}
        error = error or str(ex)
    finally:
        m.close()
    if error:
        out["error"] = error
    print(json.dumps(out, ensure_ascii=False))


if __name__ == "__main__":
    main()
