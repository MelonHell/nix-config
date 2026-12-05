import json
from io import BytesIO
import re
import sys
import zipfile
from pathlib import Path

from PIL import Image


def main(base, colors, background, output):
    palette_name = "colors.tdesktop-theme"
    with zipfile.ZipFile(base) as archive:
        palette = archive.read(palette_name).decode("utf-8")

    # Keep upstream roles and definition order so the app can resolve aliases.
    for key, color in json.loads(Path(colors).read_text()).items():
        if not re.fullmatch(r"#[0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?", color):
            raise ValueError(f"Invalid Telegram color for {key}: {color}")
        palette, count = re.subn(rf"(?m)^{key}: [^;]+;", f"{key}: {color};", palette)
        if count != 1:
            raise ValueError(f"Expected one definition of {key}, found {count}")

    image = BytesIO()
    Image.new("RGB", (8, 8), background).save(image, format="PNG")
    with zipfile.ZipFile(output, "w") as archive:
        archive.writestr(zipfile.ZipInfo(palette_name), palette)
        archive.writestr(zipfile.ZipInfo("tiled.png"), image.getvalue())


if __name__ == "__main__":
    main(*sys.argv[1:])
