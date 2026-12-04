"""Switch the QEMU outputs between the user's layout and the 2x Sequoia reference."""

import argparse
import fcntl
import json
import os
from pathlib import Path
import subprocess


def outputs():
    data = json.loads(subprocess.check_output(["kscreen-doctor", "--json"]))
    return {o["name"]: o for o in data["outputs"]
            if o["name"] in ("Virtual-1", "Virtual-2") and o["enabled"] and o["connected"]}


def configure(args):
    if args:
        subprocess.run(["kscreen-doctor", *args], check=True)


def save(path, values):
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(values))
    tmp.replace(path)


def mode_for(output, size, rate):
    return min((m for m in output["modes"] if m["size"] == size),
               key=lambda m: abs(m["refreshRate"] - rate), default=None)


def apply(reference, path):
    saved = json.loads(path.read_text()) if path.exists() else {}
    if not reference and not saved:
        return
    screens = outputs()
    target_size = {"width": 2880, "height": 1800}
    if reference:
        for name, screen in screens.items():
            if name not in saved:
                current = next(m for m in screen["modes"] if m["id"] == screen["currentModeId"])
                saved[name] = {"size": current["size"], "rate": current["refreshRate"],
                               "scale": screen["scale"], "pos": screen["pos"],
                               "preferred": current["id"] in screen["preferredModes"]}
        if saved:
            save(path, saved)
        missing = [f"output.{name}.addCustomMode.2880.1800.60000.reduced" for name, screen in screens.items()
                   if not mode_for(screen, target_size, 60)]
        if missing:
            configure(missing)
            screens = outputs()

    changes = []
    restored = []
    # Both preview tabs have their own absolute pointing device. Keep a contiguous desktop.
    for index, name in enumerate(sorted(screens.keys() & saved.keys(), key=lambda n: (saved[n]["pos"]["x"], n))):
        screen, old = screens[name], saved[name]
        mode = mode_for(screen, target_size if reference else old["size"], 60 if reference else old["rate"])
        if not mode and not reference and old["preferred"]:
            mode = next((m for m in screen["modes"] if m["id"] in screen["preferredModes"]), None)
        if not mode:
            raise RuntimeError(f"No matching display mode for {name}")
        scale = 2 if reference else old["scale"]
        pos = {"x": 1440 * index, "y": 0} if reference else old["pos"]
        if mode["id"] != screen["currentModeId"] or scale != screen["scale"] or pos != screen["pos"]:
            changes.extend([f"output.{name}.mode.{mode['id']}", f"output.{name}.scale.{scale}",
                            f"output.{name}.position.{pos['x']},{pos['y']}"])
        restored.append(name)

    configure(changes)
    if not reference:
        for name in restored:
            del saved[name]
        if saved:
            save(path, saved)
        else:
            path.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile", choices=["reference", "restore"])
    args = parser.parse_args()
    folder = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state")) / "quickshell/new-ui"
    folder.mkdir(parents=True, exist_ok=True)
    with (folder / "preview-display.lock").open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        apply(args.profile == "reference", folder / "preview-displays.json")


if __name__ == "__main__":
    main()
