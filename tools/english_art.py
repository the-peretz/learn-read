"""Run python3 tools/english_art.py /path/to/1ffb34c.zip to refresh bundled 3D art."""
import hashlib
import json
from pathlib import Path
import re
import sys
from zipfile import ZipFile

COMMIT = "1ffb34c752ecf5d402f04cfb4b392c77f57c54bc"
ARCHIVE = "8d38b364b5d7f258bbb19e0d548165fa7b4a9b2c8253c00407876301b58d70e0"
ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "App/English/Art"


def extract(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != ARCHIVE:
        raise ValueError("Expected https://github.com/microsoft/fluentui-emoji/archive/" + COMMIT + ".zip")
    cues = "".join(p.read_text() for p in (ROOT / "Sources").glob("Reading*/English*.swift"))
    cues = cues.replace("\ufe0f", "")
    DEST.mkdir(exist_ok=True)
    used = set()
    with ZipFile(path) as archive:
        prefix = "fluentui-emoji-" + COMMIT + "/"
        license_text = archive.read(prefix + "LICENSE").decode()
        (DEST / "LICENSE.txt").write_text(
            "Microsoft Fluent UI Emoji\nhttps://github.com/microsoft/fluentui-emoji/tree/" +
            COMMIT + "\n\n" + license_text)
        images = {}
        for name in archive.namelist():
            match = re.fullmatch(r"(.*/assets/[^/]+/)(?:(Default|Light)/)?3D/[^/]+\.png", name)
            if match:
                images[match.groups()] = name
        for (folder, tone), image in images.items():
            glyph = json.loads(archive.read(folder + "metadata.json"))["glyph"].replace("\ufe0f", "")
            if tone == "Light":
                glyph = glyph[0] + "🏻" + glyph[1:]
            if glyph not in cues or glyph[0].isascii():
                continue
            target = DEST / ("-".join(format(ord(c), "x") for c in glyph) + ".png")
            target.write_bytes(archive.read(image))
            used.add(target)
    for old in DEST.glob("*.png"):
        if old not in used:
            old.unlink()
    print(len(used), "illustrations")


if __name__ == "__main__":
    extract(Path(sys.argv[1]))
