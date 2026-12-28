#!/usr/bin/env python3
"""Lê e grava o Havit H2015 Pro usando a biblioteca instalada e imprime JSON.

Uso:
    havit.py status
    havit.py bar [--low N] [--critical N]
    havit.py eq 0-5
    havit.py custom V0..V9          (ganhos -12..+12 dB)
    havit.py effect 0-3
    havit.py surround 0|1
    havit.py monitor 0|1 VOLUME     (volume 0-100)

status e as gravações imprimem o estado completo. bar imprime uma linha no
formato do Waybar. Toda chamada sai com 0.
"""

import fcntl
import json
import os
import sys

sys.path.insert(0, os.environ.get("HAVIT_LIB", "/usr/lib/havit-slop-control"))
import havit as H  # noqa: E402


def lock_path() -> str:
    base = os.environ.get("XDG_RUNTIME_DIR") or f"/tmp/vibeshell-{os.getuid()}"
    os.makedirs(base, mode=0o700, exist_ok=True)
    return os.path.join(base, "vibeshell-havit.lock")


def open_headset() -> H.Havit:
    path = H.find_port()
    if path is None:
        raise FileNotFoundError("dongle não encontrado")
    return H.Havit(path, timeout=1.5)


def status_dict(h: H.Havit) -> dict:
    state = h.read_state().to_dict()
    pct, charging = state["battery"]["percentage"], state["battery"]["charging"]
    return {
        "available": True,
        "online": True,
        "battery": pct,
        "charging": charging,
        "eq": state["eq"],
        "effect": state["effect"]["id"],
        "surround": state["surround"]["surround_enable"],
        "monitor": state["microphone"]["monitor_enable"],
        "monitor_vol": state["microphone"]["monitor_vol"],
    }


def apply(h: H.Havit, args: list[str]) -> None:
    match args:
        case ["eq", preset] if 0 <= int(preset) <= 5:
            h.set_eq_preset(int(preset))
        case ["custom", *values] if len(values) == 10:
            h.set_eq_custom([int(v) for v in values])
        case ["effect", effect] if 0 <= int(effect) <= 3:
            h.set_effect(int(effect))
        case ["surround", on] if on in ("0", "1"):
            h.set_surround(on == "1")
        case ["monitor", on, volume] if on in ("0", "1") and 0 <= int(volume) <= 100:
            h.set_mic_monitor(on == "1", int(volume))
        case _:
            raise ValueError("comando inválido")


def emit(data: dict) -> None:
    print(json.dumps(data, ensure_ascii=False))


def main() -> None:
    args = sys.argv[1:] or ["status"]
    with open(lock_path(), "a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if args[0] == "bar":
            low = int(args[args.index("--low") + 1]) if "--low" in args else 20
            critical = int(args[args.index("--critical") + 1]) if "--critical" in args else 10
            emit(H.bar_status(None, low, critical))
            return
        try:
            h = open_headset()
        except Exception as ex:  # noqa: BLE001
            emit({"available": False, "online": False, "error": str(ex)})
            return
        error = None
        try:
            h.read_state()
            if args[0] != "status":
                try:
                    apply(h, args)
                except (IOError, ValueError) as ex:
                    error = str(ex)
            out = status_dict(h)
        except Exception as ex:  # noqa: BLE001
            out = {"available": True, "online": False, "error": str(ex)}
            error = error or str(ex)
        finally:
            h.close()
        if error:
            out["error"] = error
        emit(out)


if __name__ == "__main__":
    main()
