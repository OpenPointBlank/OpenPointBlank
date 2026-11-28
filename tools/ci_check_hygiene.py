#!/usr/bin/env python3
"""Repository hygiene & encoding check for OpenPointBlank CI."""

from __future__ import annotations

import os
import subprocess
import sys

FORBIDDEN_EXTS = {
    ".exe", ".dll", ".lib", ".pdb", ".obj", ".pch", ".ilk", ".exp", ".idb",
    ".tlog", ".suo", ".user", ".ncb", ".sdf", ".ipch", ".opt", ".plg",
    ".i3pack", ".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx",
    ".pdf", ".chm", ".vsd", ".zip", ".rar", ".7z", ".iso", ".jar", ".old",
}

MAX_FILE_BYTES = 5 * 1024 * 1024  # 5 MB

# Files that require UTF-8 with BOM when containing non-ASCII bytes (MSVC C4819 / SSMS)
UTF8_BOM_EXTS = {".c", ".cc", ".cpp", ".cxx", ".h", ".hh", ".hpp", ".hxx", ".inl", ".sql"}

# Files that must be valid UTF-8 WITHOUT BOM (DX9 fxc, Lua 5.1, GetPrivateProfileString, cmd.exe)
UTF8_NOBOM_EXTS = {".hlsl", ".lua", ".ini", ".cfg", ".bat", ".md"}

# Third-party / vendor prefixes exempt from strict BOM enforcement (still checked for valid UTF-8)
VENDOR_PREFIXES = (
    "Client/Source/ClientSource/Source/Steam/include/",
    "Server/Source/ShopInvenAgent/SIA/steam/",
    "Client/Source/ClientSource/Source/Arario/",
    "Client/i3/include/boost/",
    "Server/i3Server/include/boost/",
    "Client/i3/FMOD/",
    "Client/Source/BugTrap/",
)

UTF8_BOM = b"\xef\xbb\xbf"


def get_tracked_files() -> list[str]:
    out = subprocess.check_output(
        ["git", "-c", "core.quotepath=false", "ls-files", "-z"],
        stderr=subprocess.DEVNULL,
    )
    return [p for p in out.decode("utf-8", errors="replace").split("\0") if p]


def main() -> int:
    files = get_tracked_files()
    if not files:
        print("No tracked files found.")
        return 0

    errors: list[str] = []

    for rel in files:
        if not os.path.isfile(rel):
            continue

        name = os.path.basename(rel)
        _, ext = os.path.splitext(name)
        ext_l = ext.lower()

        # 1. Forbidden Office temp lock files & extensions
        if name.startswith("~$"):
            errors.append(f"[FORBIDDEN TEMP FILE] {rel}")
            continue
        if ext_l in FORBIDDEN_EXTS:
            errors.append(f"[FORBIDDEN EXTENSION {ext_l}] {rel}")
            continue

        # 2. File size guard
        size = os.path.getsize(rel)
        if size > MAX_FILE_BYTES:
            errors.append(f"[OVERSIZED {size / (1024 * 1024):.2f} MB > 5 MB] {rel}")

        # 3. Encoding checks
        if ext_l not in UTF8_BOM_EXTS and ext_l not in UTF8_NOBOM_EXTS:
            continue

        with open(rel, "rb") as fh:
            data = fh.read()
        if not data:
            continue

        # Skip UTF-16 BOM files (e.g., certain VS SQL/Unicode templates)
        if data.startswith((b"\xff\xfe", b"\xfe\xff")):
            continue

        has_bom = data.startswith(UTF8_BOM)
        body = data[3:] if has_bom else data

        try:
            text = body.decode("utf-8")
        except UnicodeDecodeError as exc:
            errors.append(f"[INVALID UTF-8] {rel} ({exc})")
            continue

        has_non_ascii = any(ord(ch) > 0x7F for ch in text)
        is_vendor = rel.startswith(VENDOR_PREFIXES)

        if ext_l in UTF8_BOM_EXTS and has_non_ascii and not has_bom and not is_vendor:
            errors.append(f"[MISSING UTF-8 BOM] {rel} (non-ASCII {ext_l} must use UTF-8 with BOM for MSVC)")
        elif ext_l in UTF8_NOBOM_EXTS and has_bom:
            errors.append(f"[UNEXPECTED UTF-8 BOM] {rel} ({ext_l} must be UTF-8 without BOM)")

    print(f"Checked {len(files)} tracked file(s).")
    if errors:
        print(f"Found {len(errors)} issue(s):")
        for err in errors[:100]:
            print(f"  {err}")
        if len(errors) > 100:
            print(f"  ... and {len(errors) - 100} more.")
        return 1

    print("All hygiene and encoding checks passed!")
    return 0


if __name__ == "__main__":
    sys.exit(main())
