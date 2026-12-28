#!/usr/bin/env python3
"""Lê ou altera as configurações anunciadas pelo teclado via kbd-settings.

Uso:
    keyboard.py status
    keyboard.py set NOME VALOR
    keyboard.py exec COMANDO...   (roda o comando com a mesma trava, ex.: kbd-settings bar)

Toda chamada de leitura ou escrita imprime uma linha JSON e sai com 0.
"""

import fcntl
import json
import os
import shutil
import subprocess
import sys


def lock_path() -> str:
    base = os.environ.get("XDG_RUNTIME_DIR") or f"/tmp/vibeshell-{os.getuid()}"
    os.makedirs(base, mode=0o700, exist_ok=True)
    return os.path.join(base, "vibeshell-keyboard.lock")


def run(args: list[str]) -> dict:
    if not shutil.which("kbd-settings"):
        return {"installed": False, "available": False, "error": "kbd-settings não encontrado"}
    try:
        result = subprocess.run(["kbd-settings", *args], capture_output=True, text=True, timeout=60)
    except subprocess.TimeoutExpired:
        return {"installed": True, "available": False, "error": "O teclado demorou demais para responder"}
    except OSError as ex:
        return {"installed": True, "available": False, "error": str(ex)}

    if result.returncode != 0:
        error = result.stderr.strip() or f"kbd-settings saiu com código {result.returncode}"
        if "no raw HID keyboard found" in error:
            error = "Teclado não encontrado"
        elif "no answer" in error or "does not answer" in error:
            error = "Teclado sem resposta: ele pode estar dormindo ou desligado"
        else:
            error = error.removeprefix("kbd-settings: ")
        return {"installed": True, "available": False, "error": error}

    if args[0] == "list":
        try:
            settings = json.loads(result.stdout)
            if not isinstance(settings, list):
                raise ValueError()
        except ValueError:
            return {"installed": True, "available": False, "error": "Resposta inválida do kbd-settings"}
        return {"installed": True, "available": True, "settings": settings}
    return {"installed": True, "available": True}


def main() -> None:
    # Leituras simultâneas misturam as respostas do teclado; uma por vez.
    with open(lock_path(), "a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        match sys.argv[1:] or ["status"]:
            case ["status"]:
                out = run(["list", "--json"])
            case ["set", name, value]:
                out = run(["set", "--", name, value])
            case ["exec", *command] if command:
                try:
                    sys.exit(subprocess.run(command).returncode)
                except OSError:
                    sys.exit(127)
            case _:
                sys.exit(__doc__)
    print(json.dumps(out, ensure_ascii=False))


if __name__ == "__main__":
    main()
