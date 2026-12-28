#!/usr/bin/env python3
"""Busca caracteres que existem na Cozette pelo nome.

Uso:
    tools/cozette-glyphs.py wifi battery     # termos (regex, sem diferenciar maiúsculas)
    tools/cozette-glyphs.py --all            # tudo que tem nome

Nomes vêm do glyphnames.json do Nerd Fonts (baixado uma vez para
~/.cache/vibeshell/) e da base Unicode. Precisa de python-fonttools.
"""

import argparse
import json
import re
import sys
import unicodedata
import urllib.request
from pathlib import Path

from fontTools.ttLib import TTFont

FONT = Path("/usr/share/fonts/TTF/CozetteVector.ttf")
NAMES_URL = "https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/glyphnames.json"
CACHE = Path.home() / ".cache/vibeshell/nerd-glyphnames.json"


def nerd_names() -> dict[int, list[str]]:
    if not CACHE.exists():
        CACHE.parent.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(NAMES_URL, timeout=20) as resp:
            CACHE.write_bytes(resp.read())
    by_cp: dict[int, list[str]] = {}
    for name, info in json.loads(CACHE.read_text()).items():
        if name != "METADATA":
            by_cp.setdefault(int(info["code"], 16), []).append(name)
    return by_cp


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("terms", nargs="*")
    parser.add_argument("--all", action="store_true")
    args = parser.parse_args()
    if not args.terms and not args.all:
        parser.error("passe um termo ou --all")

    cmap = TTFont(FONT).getBestCmap()
    nerd = nerd_names()
    patterns = [re.compile(t, re.I) for t in args.terms]

    for cp in sorted(cmap):
        names = nerd.get(cp, []) + [unicodedata.name(chr(cp), "").lower()]
        names = [n for n in names if n]
        if not names:
            continue
        if args.all or any(p.search(n) for p in patterns for n in names):
            escape = f"\\u{{{cp:x}}}" if cp > 0xFFFF else f"\\u{cp:04x}"
            print(f"{chr(cp)}  {escape:<12} {' '.join(names)}")


if __name__ == "__main__":
    sys.exit(main())
