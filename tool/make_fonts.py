#!/usr/bin/env python3
"""Makes the small fonts of assets/google_fonts: python3 tool/make_fonts.py

Needs `pip install fonttools`. Downloads each font, checks it, and keeps only the characters of
Latin languages and the symbols that the docs use. Any other character still works: Flutter
downloads a fallback font for it. The file names are the ones that the google_fonts package looks
for; a weight that isn't here is downloaded while the site runs, so add it to FONTS.
"""
import hashlib
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets/google_fonts"
UNICODES = "U+0020-024F,U+02C6-02DD,U+2000-206F,U+20AC,U+2122,U+2190-2199,U+21B5,U+2212,U+2248,U+2260,U+2264-2265,U+2318,U+2500-259F,U+25A0-25FF,U+2713-2717"
# name -> sha256, from google_fonts 8.0.2 (it is also the address of the file)
FONTS = {
    "Poppins-Regular": "2dd6eb23c4972b346197d272c4e2479b89ed240ece4d2b0e0cd89f0c1caa2710",
    "Poppins-Italic": "269c0b1ed19ae25d8b499778df368bb5c7a32dc1b1343048b1c54544cc3f6387",
    "Poppins-Medium": "c0ba5609d6562c76ab7db73fa9c9b283d210598cb318a45d4085f540e4753d60",
    "Poppins-SemiBold": "ec23e010878cf0841f910ef94f62294e40c7d77ce99be250dba2911d0a1a61cd",
    "Poppins-Bold": "ed709f2ba2be295030614990104cb4c9c62bc2a2445c25ccb19a1500158a5a8b",
    "JosefinSans-SemiBold": "0f2e625b905d42fd6e95e622810704c82a827f423674ffec5ec9c132a12caf88",
    "JosefinSans-Bold": "22b2e1768321c2385a2ce2311b935ea4dbf754492de6754ff0dcbca41640dc16",
    "JetBrainsMono-Regular": "fc34426314d00825ccc768a0c4b1178fe704f04bd947882ef10c2b71b7e355e7",
    "Roboto-Regular": "7f3ec5073a282c666c9a0063573345841229caf50ed34d33017e20d441bf5caf",  # the default font of Flutter
}

OUT.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory() as tmp:
    for name, sha in FONTS.items():
        data = urllib.request.urlopen(f"https://fonts.gstatic.com/s/a/{sha}.ttf", timeout=30).read()
        if hashlib.sha256(data).hexdigest() != sha:
            sys.exit(f"{name}: the download is not the expected file")
        source, target = Path(tmp) / f"{name}.ttf", OUT / f"{name}.ttf"
        source.write_bytes(data)
        subprocess.run(
            [sys.executable, "-m", "fontTools.subset", source, f"--unicodes={UNICODES}",
             f"--output-file={target}"],
            check=True,
        )
        print(f"{name}: {len(data)} -> {target.stat().st_size} bytes")
