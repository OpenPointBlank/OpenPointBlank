#!/usr/bin/env python3
"""Extract Point Blank MissionCard (.mqf) files from a Client Quest.i3Pack into GameServer MissionCard directories."""

import argparse
import os
import struct
import sys


def bit_rotate_decrypt(buf: bytearray, shift: int) -> bytearray:
    length = len(buf)
    if length == 0:
        return buf
    inv = 8 - shift
    last = buf[length - 1]
    for i in range(length - 1, -1, -1):
        d1 = buf[i]
        d2 = buf[i - 1] if i > 0 else last
        buf[i] = ((d1 >> shift) & 0xFF) | ((d2 << inv) & 0xFF)
    return buf


def extract_entry(data: bytes, offset: int, size: int, attr: int) -> bytes:
    raw = bytearray(data[offset : offset + size])
    if attr & 0x08000000:
        out = bytearray()
        for pos in range(0, size, 2048):
            chunk = bytearray(raw[pos : min(size, pos + 2048)])
            bit_rotate_decrypt(chunk, 3)
            out.extend(chunk)
        return bytes(out)
    return bytes(raw)


def unpack_mqf_files(pack_path: str) -> dict[str, bytes]:
    data = open(pack_path, "rb").read()
    extracted: dict[str, bytes] = {}
    for pos in range(len(data) - 8):
        hdr = bit_rotate_decrypt(bytearray(data[pos : pos + 8]), 3)
        if hdr[:4] != b"PFN2":
            continue
        count = struct.unpack_from("<I", hdr, 4)[0]
        if not (0 < count < 500):
            continue
        cur = pos + 8
        for _ in range(count):
            if cur + 92 > len(data):
                break
            fbuf = bit_rotate_decrypt(bytearray(data[cur : cur + 92]), 2)
            name = fbuf[:64].split(b"\x00", 1)[0].decode("latin1", errors="replace")
            attr, _c0, s0, o1, s1, _cs1, _c1, o0, _cs0 = struct.unpack_from("<I8H", fbuf, 64)
            size = s0 | (s1 << 16)
            offset = o0 | (o1 << 16)
            if name.lower().endswith(".mqf") and 0 <= offset <= len(data) - size:
                extracted[name] = extract_entry(data, offset, size, attr)
            cur += 92
    return extracted


def write_quest_config_ini(target_dir: str, default_event_mqf: str) -> None:
    ini_path = os.path.join(target_dir, "QuestConfig.ini")
    if os.path.exists(ini_path):
        return
    lines = ["[EventQuestCard]"]
    for locale_idx in range(32):
        if default_event_mqf:
            lines.append(f"{locale_idx} = MissionCard\\{default_event_mqf}")
        else:
            lines.append(f"{locale_idx} = ")
    with open(ini_path, "w", encoding="utf-8", newline="\r\n") as f:
        f.write("\n".join(lines) + "\n")


def main() -> int:
    parser = argparse.ArgumentParser(description="Extract .mqf files from Quest.i3Pack for GameServer.")
    parser.add_argument("quest_pack", help="Path to Client Pack/Quest.i3Pack")
    parser.add_argument(
        "target_dirs",
        nargs="+",
        help="Target GameServer directories (MissionCard subfolder will be created inside each)",
    )
    args = parser.parse_args()

    if not os.path.isfile(args.quest_pack):
        print(f"Error: Quest.i3Pack not found: {args.quest_pack}", file=sys.stderr)
        return 1

    files = unpack_mqf_files(args.quest_pack)
    if not files:
        print(f"Error: No .mqf entries found in {args.quest_pack}", file=sys.stderr)
        return 1

    event_candidates = sorted(k for k in files if k.lower().startswith("eventcard"))
    default_event = event_candidates[0] if event_candidates else ""

    for game_dir in args.target_dirs:
        mcard_dir = os.path.join(game_dir, "MissionCard")
        os.makedirs(mcard_dir, exist_ok=True)
        for name, content in files.items():
            with open(os.path.join(mcard_dir, name), "wb") as out_f:
                out_f.write(content)
        write_quest_config_ini(mcard_dir, default_event)
        print(f"Extracted {len(files)} .mqf file(s) + QuestConfig.ini -> {mcard_dir}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
