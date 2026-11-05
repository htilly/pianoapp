#!/usr/bin/env python3
"""Kontrollerar att texterna i Metadata.md håller App Stores längdgränser."""
import pathlib
import re
import sys

text = (pathlib.Path(__file__).parent / "Metadata.md").read_text(encoding="utf-8")
fields = re.findall(r"<!-- field:(\w+):(\w+):(\d+) -->\n```\n(.*?)\n```", text, re.S)
failed = False
for lang, name, limit, value in fields:
    ok = len(value) <= int(limit)
    failed |= not ok
    print(f"{'ok ' if ok else 'FEL'} {lang} {name:<12} {len(value):>4}/{limit}")
sys.exit(1 if failed or not fields else 0)
