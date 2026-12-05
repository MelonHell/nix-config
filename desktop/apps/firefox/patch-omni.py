"""Append Sequoia's browser chrome rules to Firefox's packaged stylesheet."""

import io
import struct
import sys
import zipfile
from pathlib import Path


STYLESHEET = "chrome/browser/skin/classic/browser/browser.css"
END_RECORD = struct.Struct("<4s4H2IH")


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


def patch_omni(source, stylesheet, output):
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


if __name__ == "__main__":
    patch_omni(*map(Path, sys.argv[1:]))
