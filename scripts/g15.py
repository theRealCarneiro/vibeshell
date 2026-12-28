#!/usr/bin/env python3
"""Fala com o daemon do g15pc (Dell G15 Power Control) pelo socket e imprime o estado em JSON.

Uso:
    g15.py status
    g15.py mode USTT_QUIET|USTT_BATTERYSAVER|USTT_BALANCED|USTT_PERFORMANCE|USTT_FULLSPEED|MANUAL|G_MODE
    g15.py fan1 0-255
    g15.py fan2 0-255

Toda chamada imprime uma linha JSON com o estado e sai com 0; sem daemon, {"available": false}.
"""

import json
import os
import socket
import sys

SOCKET_PATH = os.environ.get("G15_SOCKET", "/tmp/g15.sock")
LEN_SIZE = 4


def recv_exact(conn: socket.socket, size: int) -> bytes:
    data = b""
    while len(data) < size:
        chunk = conn.recv(size - len(data))
        if not chunk:
            raise ConnectionError("daemon fechou a conexão")
        data += chunk
    return data


def request(msg: str) -> str:
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as conn:
        conn.settimeout(5)
        conn.connect(SOCKET_PATH)
        payload = msg.encode()
        conn.sendall(str(len(payload)).zfill(LEN_SIZE).encode() + payload)
        size = int(recv_exact(conn, LEN_SIZE))
        return recv_exact(conn, size).decode()


def g_mode() -> bool:
    return request("get_G_mode") == "True"


def set_mode(mode: str) -> None:
    # G-Mode é um toggle no firmware: sair dele exige desligar o toggle antes de trocar o modo.
    if mode == "G_MODE":
        if not g_mode():
            request("toggle_G_mode")
        return
    if g_mode():
        request("toggle_G_mode")
    request(f"set_power_mode {mode}")


def status() -> dict:
    def number(cmd: str):
        try:
            return int(request(cmd))
        except ValueError:
            return None

    return {
        "available": True,
        "mode": request("get_power_mode"),
        "g_mode": g_mode(),
        "cpu_temp": number("get_cpu_temp"),
        "gpu_temp": number("get_gpu_temp"),
        "fan1_rpm": number("get_fan1_rpm"),
        "fan2_rpm": number("get_fan2_rpm"),
        "fan1_boost": number("get_fan1_boost"),
        "fan2_boost": number("get_fan2_boost"),
    }


def main() -> None:
    args = sys.argv[1:] or ["status"]
    try:
        match args:
            case ["mode", mode]:
                set_mode(mode.upper())
            case ["fan1" | "fan2" as fan, speed] if 0 <= int(speed) <= 255:
                request(f"set_{fan}_boost {int(speed)}")
            case ["status"]:
                pass
            case _:
                sys.exit(__doc__)
        print(json.dumps(status()))
    except (OSError, ValueError) as ex:
        print(json.dumps({"available": False, "error": str(ex)}))


if __name__ == "__main__":
    main()
