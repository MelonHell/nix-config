"""Verify the keys, color values and substitutions used by the shell's QML resources."""

import json
import re
import sys
from pathlib import Path


def entries(data, prefix=""):
    for key, value in data.items():
        name = prefix + key
        if isinstance(value, dict):
            yield from entries(value, name + ".")
        else:
            yield name, value


def validate(directory, keys, *, palette=False):
    placeholders = {}
    files = sorted(directory.glob("*.qml.json"))
    if not files:
        sys.exit(f"{directory}: no shell resources found")
    for path in files:
        values = dict(entries(json.loads(path.read_text())))
        if values.keys() != keys:
            sys.exit(f"{path}: missing {sorted(keys - values.keys())}, extra {sorted(values.keys() - keys)}")
        for key, value in values.items():
            if not isinstance(value, str) or not value.strip():
                sys.exit(f"{path}: empty or invalid {key}")
            if palette:
                if not re.fullmatch(r"#[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?", value):
                    sys.exit(f"{path}: invalid color for {key}")
            else:
                args = sorted(re.findall(r"%[1-9]\d*", value))
                if placeholders.setdefault(key, args) != args:
                    sys.exit(f"{path}: substitution parameters differ for {key}")


root = Path(sys.argv[1])
qml = "\n".join(path.read_text() for path in root.rglob("*.qml"))
validate(root / "i18n/catalogs", {"nativeName", *re.findall(r"\bI18n\.strings\.(\w+)", qml)})
palette_roles = set(re.findall(r"\bTheme\.colors\.([\w.]+)", qml))
controls = (root / "design/ShellPalette.qml").read_text()
palette_roles.update(re.findall(r"\bcolors\.(controls\.\w+)", controls))
validate(root / "design/palettes", palette_roles, palette=True)
