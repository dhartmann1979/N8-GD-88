#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Die N8schicht
"""Write the N8 CPS's codec data for the GD-88 (cps/assets/codec_gd88.json): the stock file profiles, the board layouts and
the codec maps from tools/hrc7000_codec.py and tools/rfoundry. Addresses, lengths and hashes only, never codec bytes.

    tools/n8_cps_assets.py            write cps/assets/codec_gd88.json
    tools/n8_cps_assets.py --vectors  also write cps/test/codec_vectors.json (a synthetic codec merged by the Python tool,
                                      which the Dart test must reproduce byte for byte)
"""
import json
import os
import random
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "rfoundry"))
import hrc7000_codec as h  # noqa: E402
from rfoundry import codecmap  # noqa: E402

BOARDS = ("gd88", "gd88b")


def assets():
    profiles = {}
    for sha, p in h.PROFILES.items():
        if p["board"] not in BOARDS or p.get("kind") == "progmem":
            continue
        profiles[sha] = {"name": p["name"], "board": p["board"], "tag": p["tag"], "size": p["size"],
                         "hdr": p.get("hdr", h.STOCK_HEADER), "code": list(p["code"]), "tables": list(p["tables"]),
                         "code_sha256": p["code_sha256"], "tables_sha256": p["tables_sha256"],
                         "entries": [p["entries"][k] for k in h.ENTRIES]}
    boards = {b: {"slot": list(h.BOARDS[b]["slot"]), "run": list(h.BOARDS[b]["run"]),
                  "tables": list(h.BOARDS[b]["tables"]), "app_base": h.BOARDS[b]["app_base"],
                  "codec_boards": list(h.BOARDS[b]["codec_boards"])} for b in BOARDS}
    maps = []
    for m in codecmap.load_maps().values():
        if m["board"] not in BOARDS:
            continue
        maps.append({"profile": m["profile"], "code_sha256": m["code"]["sha256"], "run": m["code"]["run"],
                     "len": m["code"]["len"], "move_alignment": m["code"].get("move_alignment", 4),
                     "self_refs": [[r["off"], r["value"]] for r in m["self_refs"]]})
    return {"format": "n8-gd88-codec/1", "app_base": h.APP_BASE, "slot_magic": h.SLOT_MAGIC,
            "slot_version": h.SLOT_VERSION, "header_len": h.HEADER_LEN, "signature": list(h.CODEC_SIG),
            "boards": boards, "profiles": profiles, "maps": maps}


def vectors():
    """A synthetic codec for each board, merged by hrc7000_codec.merge: the Dart port must give the same bytes"""
    rnd = random.Random(88)
    out = []
    for board in BOARDS:
        code = bytearray(rnd.getrandbits(8) for _ in range(0x2000))
        struct.pack_into("<2I", code, 0, *h.CODEC_SIG)
        run = 0x1CEB0
        refs = [(0x100, run + 0x40), (0x204, run + 0x3F0)]
        for off, v in refs:
            struct.pack_into("<I", code, off, v)
        tables = bytes(rnd.getrandbits(8) for _ in range(0x2D0))
        prof = {"name": "synthetic", "board": "gd88", "tag": 2501, "code": (0x030C0EFC, len(code), run),
                "tables": (0x0307F064, len(tables), 0x180015D4), "entries": dict(h._GD88_ENTRIES)}
        prof = h.for_board(prof, board)
        maps = h.synthetic_map(prof, bytes(code), refs)
        image = bytes([0x2C, 0x11, 0x01, 0xC0]) + bytes(rnd.getrandbits(8) for _ in range(0x2000))
        merged = h.merge(image, prof, bytes(code), tables, maps)
        m = list(maps.values())[0]
        out.append({"board": board, "image": image.hex(), "code": bytes(code).hex(), "tables": tables.hex(),
                    "profile": {"tag": prof["tag"], "code": list(prof["code"]), "tables": list(prof["tables"]),
                                "entries": [prof["entries"][k] for k in h.ENTRIES]},
                    "map": {"profile": m["profile"], "code_sha256": m["code"]["sha256"], "run": m["code"]["run"],
                            "len": m["code"]["len"], "move_alignment": 4,
                            "self_refs": [[r["off"], r["value"]] for r in m["self_refs"]]},
                    "merged_len": len(merged), "merged_sha256": h.sha256(merged),
                    "slot": merged[h.BOARDS[board]["slot"][0] - h.BOARDS[board]["app_base"]:].hex()})
    return out


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "cps", "assets"), exist_ok=True)
    with open(os.path.join(ROOT, "cps", "assets", "codec_gd88.json"), "w") as f:
        json.dump(assets(), f, indent=1, sort_keys=True)
    if "--vectors" in sys.argv:
        os.makedirs(os.path.join(ROOT, "cps", "test"), exist_ok=True)
        with open(os.path.join(ROOT, "cps", "test", "codec_vectors.json"), "w") as f:
            json.dump(vectors(), f)
    print("ok")
