"""Add Sequoia's browser chrome rules and window buttons to Firefox."""

import io
import struct
import sys
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path, PurePosixPath


STYLESHEET = "chrome/browser/skin/classic/browser/browser.css"
END_RECORD = struct.Struct("<4s4H2IH")
SVG = "http://www.w3.org/2000/svg"
BUTTONS = ("close", "minimize", "maximize", "restore")
BUTTON_STATES = ("active", "inactive", "hover", "hover-inactive", "pressed")
ET.register_namespace("", SVG)


def open_omni(path):
    # Mozilla's optimized ZIP puts the directory and a copy of the end
    # record before the file entries. Give zipfile a directory at EOF.
    archive = path.read_bytes()
    if archive[4:8] != b"PK\x01\x02":
        return zipfile.ZipFile(io.BytesIO(archive))

    record = list(END_RECORD.unpack_from(archive, len(archive) - END_RECORD.size))
    signature, _, _, _, _, size, offset, comment_size = record
    if signature != b"PK\x05\x06" or offset != 4 or comment_size:
        raise ValueError(f"Unexpected Firefox omnijar layout in {path}")

    directory = archive[offset:offset + size]
    record[6] = len(archive)
    return zipfile.ZipFile(io.BytesIO(archive + directory + END_RECORD.pack(*record)))


def write_buttons(archive, assets):
    destination = PurePosixPath(STYLESHEET).parent / "sequoia-buttons"
    for button in BUTTONS:
        source = ET.parse(assets / f"{button}.svg").getroot()
        definitions = source.find(f"{{{SVG}}}defs")
        for state in BUTTON_STATES:
            group = source.find(f".//{{{SVG}}}g[@id='{state}-center']")
            bounds = group.find(f"{{{SVG}}}rect") if group is not None else None
            if (
                bounds is None
                or not {"x", "y"} <= bounds.attrib.keys()
                or any(bounds.get(key) != "16" for key in ("width", "height"))
            ):
                raise ValueError(f"Expected a 16px canvas for Sequoia's {button} ({state})")

            # KDE renders each named group separately. The transparent
            # rectangle defines its local canvas before the sheet offset.
            del group.attrib["transform"]
            icon = ET.Element(f"{{{SVG}}}svg", viewBox=f"{bounds.get('x')} {bounds.get('y')} 16 16")
            if definitions is not None:
                icon.append(definitions)
            icon.append(group)
            entry = zipfile.ZipInfo(str(destination / f"{button}-{state}.svg"))
            archive.writestr(entry, ET.tostring(icon))


def patch_omni(source, stylesheet, assets, output):
    with open_omni(source) as original:
        try:
            original_css = original.read(STYLESHEET)
        except KeyError as error:
            raise ValueError(f"Firefox moved {STYLESHEET}; update the Sequoia theme") from error

        if b'@import url("chrome://browser/skin/browser-shared.css");' not in original_css:
            raise ValueError(f"Firefox changed {STYLESHEET}; update the Sequoia theme")

        replacement = original_css + b"\n" + stylesheet.read_bytes()
        with zipfile.ZipFile(output, "w") as patched:
            for entry in original.infolist():
                contents = replacement if entry.filename == STYLESHEET else original.read(entry)
                patched.writestr(entry, contents)
            write_buttons(patched, assets)


if __name__ == "__main__":
    patch_omni(*map(Path, sys.argv[1:]))
