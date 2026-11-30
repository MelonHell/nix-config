"""Tint Tahoe's translucent panel backgrounds for KWin's standard Blur effect."""

import gzip
import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def tint(node):
    style = dict(part.split(":", 1) for part in node.get("style", "").split(";") if part)
    style.update(fill="#20232a", opacity="0.42")
    node.set("style", ";".join(f"{key}:{value}" for key, value in style.items()))


theme = Path(sys.argv[1])
background = theme / "widgets/panel-background.svgz"
root = ET.fromstring(gzip.decompress(background.read_bytes()))
tiles = {node.get("id"): node for node in root.iter() if "id" in node.attrib}

for tile in ("center", "top", "bottom", "left", "right", "topleft", "topright", "bottomleft", "bottomright"):
    tint(tiles[f"north-{tile}"])
    # The dock's tiles also paint borders. Tint their fill separately.
    tint(next(node for node in tiles[f"south-{tile}"].iter() if node.get("class") == "ColorScheme-Background"))

ET.register_namespace("", "http://www.w3.org/2000/svg")
ET.register_namespace("xlink", "http://www.w3.org/1999/xlink")
background.write_bytes(gzip.compress(ET.tostring(root, encoding="utf-8", xml_declaration=True), mtime=0))

# Plasma uses the style version to invalidate its cached SVGs.
metadata_file = theme / "metadata.json"
metadata = json.loads(metadata_file.read_text())
metadata["KPlugin"]["Version"] += ".1"
metadata_file.write_text(json.dumps(metadata, ensure_ascii=False, indent=4) + "\n")
