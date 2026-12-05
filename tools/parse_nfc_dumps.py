#!/usr/bin/env python3
# Scan a folder of Flipper .nfc Tonie dumps, extract UID + 32-byte Data Content (cloud auth),
# emit one line per valid dump:  <rUIDdir> <ruid> <auth_hex> <relpath>
# Usage: python -I tools/parse_nfc_dumps.py <dumps_dir>
import os, re, sys

root = sys.argv[1]
uid_re = re.compile(r'(?m)^UID:\s*((?:[0-9A-Fa-f]{2}\s*){8})')
dat_re = re.compile(r'(?m)^Data Content:\s*((?:[0-9A-Fa-f]{2}\s*){32})')

seen = set()
ok = 0
skip = 0
for dirpath, _, files in os.walk(root):
    for fn in files:
        if not fn.lower().endswith('.nfc'):
            continue
        p = os.path.join(dirpath, fn)
        try:
            t = open(p, 'r', encoding='utf-8', errors='replace').read()
        except Exception:
            skip += 1; continue
        mu = uid_re.search(t); md = dat_re.search(t)
        if not mu or not md:
            skip += 1; continue
        uid = mu.group(1).split()
        data = md.group(1).split()
        if len(uid) != 8 or len(data) != 32:
            skip += 1; continue
        # rUID = UID byte-reversed; dir = first 4 bytes of rUID
        ruid_bytes = uid[::-1]
        ruid = ''.join(ruid_bytes).lower()
        d = ''.join(ruid_bytes[:4]).upper()
        auth = ''.join(data).lower()
        if ruid in seen:
            continue
        seen.add(ruid)
        rel = os.path.relpath(p, root).replace('\\', '/')
        print(f"{d} {ruid} {auth} {rel}")
        ok += 1
sys.stderr.write(f"parsed={ok} skipped={skip} unique={len(seen)}\n")
