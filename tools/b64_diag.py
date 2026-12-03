#!/usr/bin/env python3
"""CI diagnostic: report the position and kind of any non-base64 characters in the named
environment variables (never prints the base64 content itself)."""
import os
import re
import sys

for name in sys.argv[1:]:
    value = os.getenv(name, "")
    bad = [(m.start(), repr(m.group())) for m in re.finditer(r"[^A-Za-z0-9+/=]", value)]
    print(f"{name}: length {len(value)}, non-base64 characters: {bad}")
