import asyncio
import os
import sys
from pathlib import Path

from dbus_next import DBusError
from dbus_next.aio import MessageBus

# The session may still be starting: plasma-kglobalaccel and plasmashell register late.
READY_TIMEOUT = 60


async def until_ready(attempt):
    async with asyncio.timeout(READY_TIMEOUT):
        while True:
            try:
                return await attempt()
            except DBusError as error:
                print("waiting for KDE:", error.text, file=sys.stderr, flush=True)
                await asyncio.sleep(1)


async def configure(desktop_id):
    bus = await MessageBus().connect()
    service = "org.kde.kglobalaccel"
    path = "/kglobalaccel"

    async def connect():
        proxy = bus.get_proxy_object(service, path, await bus.introspect(service, path))
        shortcuts = proxy.get_interface("org.kde.KGlobalAccel")
        # Plasma's own Meta binding exists only once its component is registered;
        # moving Meta earlier would let that default claim it again afterwards.
        if not any(name.endswith("/plasmashell") for name in await shortcuts.call_all_components()):
            raise DBusError("org.kde.kglobalaccel.NoComponent", "plasmashell has not registered its shortcuts")
        return shortcuts

    shortcuts = await until_ready(connect)

    spotlight = [desktop_id, "_launch", "", ""]
    plasma_launcher = ["plasmashell", "activate application launcher", "", ""]
    # QKeySequence is a D-Bus struct containing an array of four Qt key codes.
    bare_meta = [[0x01000022, 0, 0, 0]]

    owner = (await shortcuts.call_action_list(bare_meta))[:2]
    if owner == spotlight[:2]:
        return
    if owner and owner != plasma_launcher[:2]:
        print(f"Meta is assigned to {owner[0]}; leaving that shortcut in place")
        return

    configured = await shortcuts.call_shortcut_keys(spotlight)
    if configured and bare_meta not in configured:
        return

    config_home = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    config = config_home / "kglobalshortcutsrc"
    if config.exists():
        section = ""
        for line in config.read_text().splitlines():
            if line.startswith("["):
                section = line
            elif section in (f"[{desktop_id}]", f"[services][{desktop_id}]") and line.startswith("_launch="):
                # A profile can explicitly clear a shortcut, producing no active keys.
                if line.split("=", 1)[1].partition(",")[0] in ("", "none"):
                    return

    if bare_meta not in await shortcuts.call_default_shortcut_keys(spotlight):
        # The Shortcuts KCM uses an empty action to load a newly installed desktop file.
        await shortcuts.call_do_register([desktop_id, "", "", ""])
        await shortcuts.call_unregister(desktop_id, "")
        if bare_meta not in await shortcuts.call_default_shortcut_keys(spotlight):
            raise RuntimeError("KDE could not load the Spotlight shortcut")

    spotlight_keys = await shortcuts.call_shortcut_keys(spotlight)
    plasma_keys = await shortcuts.call_shortcut_keys(plasma_launcher)
    remaining_keys = [key for key in plasma_keys if key != bare_meta]
    try:
        if remaining_keys != plasma_keys:
            await shortcuts.call_set_foreign_shortcut_keys(plasma_launcher, remaining_keys)
        if bare_meta not in spotlight_keys:
            await shortcuts.call_set_foreign_shortcut_keys(spotlight, [*spotlight_keys, bare_meta])
        if (await shortcuts.call_action_list(bare_meta))[:2] != spotlight[:2]:
            raise RuntimeError("KDE did not route Meta to Spotlight")
    except (Exception, asyncio.CancelledError):
        async with asyncio.timeout(2):
            try:
                await shortcuts.call_set_foreign_shortcut_keys(spotlight, spotlight_keys)
            finally:
                if remaining_keys != plasma_keys:
                    await shortcuts.call_set_foreign_shortcut_keys(plasma_launcher, plasma_keys)
        raise


async def main():
    state_home = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state")
    marker = state_home / "quickshell/new-ui/spotlight-shortcut-v1"
    if marker.exists():
        return
    await configure(sys.argv[1])
    marker.parent.mkdir(parents=True, exist_ok=True)
    marker.touch()


if __name__ == "__main__":
    asyncio.run(main())
