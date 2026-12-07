import contextlib
import fcntl
import json
import os
from pathlib import Path
import stat
import sys
import tempfile


def stamp(info):
    return info.st_dev, info.st_ino, info.st_size, info.st_mtime_ns, info.st_ctime_ns


def read_config(path):
    with os.fdopen(os.open(path, os.O_RDONLY | os.O_NONBLOCK), "rb") as file:
        before = os.fstat(file.fileno())
        if not stat.S_ISREG(before.st_mode):
            raise ValueError("configuration is not a regular file")
        data = file.read()
        if stamp(os.fstat(file.fileno())) != stamp(before):
            raise ValueError("configuration changed while reading")
    return data, stamp(before)


def write_private(directory, prefix, data):
    fd, name = tempfile.mkstemp(dir=directory, prefix=prefix)
    path = Path(name)
    try:
        with os.fdopen(fd, "wb") as file:
            file.write(data)
            file.flush()
            os.fsync(file.fileno())
    except OSError:
        path.unlink()
        raise
    return path


def sync_dir(path):
    fd = os.open(path, os.O_RDONLY | os.O_DIRECTORY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


def source_for(target, state, legacy):
    if target.exists():
        return target
    adjacent_backup = target.with_name(target.name + ".before-home-manager")
    if adjacent_backup.is_file() and not adjacent_backup.is_symlink():
        return adjacent_backup
    if legacy and legacy.is_file():
        return legacy
    backups = [
        path for path in state.glob("before-home-manager-*") if path.is_file() and not path.is_symlink()
    ]
    if backups:
        return max(backups, key=lambda path: path.stat().st_mtime_ns)
    if target.is_symlink():
        raise ValueError("legacy link is dangling and no recovery copy exists")
    return None


def object_from_pairs(pairs):
    obj = dict(pairs)
    if len(obj) != len(pairs):
        raise ValueError("configuration contains duplicate fields")
    return obj


def activate(settings, target, state, legacy):
    try:
        target_stamp = stamp(target.lstat())
    except FileNotFoundError:
        target_stamp = None
    migrating = target.is_symlink()
    source = source_for(target, state, legacy)
    if source is None:
        config = settings["seed"]
    else:
        data, source_stamp = read_config(source)
        if migrating or (source != target and source.parent != state):
            write_private(state, "before-home-manager-", data)
            sync_dir(state)
        config = json.loads(data, object_pairs_hook=object_from_pairs)

    if not isinstance(config, dict):
        raise ValueError("configuration is not an object")
    changed = False
    for section, managed in settings["managed"].items():
        current = config.setdefault(section, {})
        if not isinstance(current, dict):
            raise ValueError("managed section is not an object")
        for key, value in managed.items():
            old = current.get(key)
            if type(old) is not type(value) or old != value:
                current[key] = value
                changed = True

    if source == target and not migrating and not changed:
        if stat.S_IMODE(target.stat().st_mode) != 0o600:
            target.chmod(0o600)
        return

    if source == target and not migrating:
        write_private(state, "before-home-manager-", data)
        sync_dir(state)

    # Keep the old bytes when no preferences need changing during migration.
    payload = (
        data
        if source is not None and not changed
        else (json.dumps(config, ensure_ascii=True, allow_nan=False, indent=2) + "\n").encode()
    )
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = write_private(target.parent, ".config_ui.", payload)
    try:
        try:
            current_stamp = stamp(target.lstat())
        except FileNotFoundError:
            current_stamp = None
        if current_stamp != target_stamp or (source and stamp(source.stat()) != source_stamp):
            raise ValueError("configuration changed during activation, retry Home Manager")
        os.replace(temporary, target)
        sync_dir(target.parent)
    finally:
        with contextlib.suppress(FileNotFoundError):
            temporary.unlink()


def main():
    settings_path, target, state, legacy = sys.argv[1:]
    state = Path(state)
    os.umask(0o077)
    try:
        state.mkdir(parents=True, exist_ok=True)
        state.chmod(0o700, follow_symlinks=False)
        with (state / "activation.lock").open("a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            settings = json.loads(Path(settings_path).read_text())
            activate(settings, Path(target), state, Path(legacy) if legacy else None)
    except (OSError, ValueError, NotImplementedError) as error:
        detail = error.args[0] if type(error) is ValueError else type(error).__name__
        print(f"GPU Screen Recorder configuration kept: {detail}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
