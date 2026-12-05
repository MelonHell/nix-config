import asyncio
import sys

from dbus_next.aio import MessageBus


async def configure(desktop_id):
    bus = await MessageBus().connect()
    service = "org.kde.kglobalaccel"
    path = "/kglobalaccel"
    proxy = bus.get_proxy_object(service, path, await bus.introspect(service, path))
    shortcuts = proxy.get_interface("org.kde.KGlobalAccel")

    spotlight = [desktop_id, "_launch", "", ""]
    plasma_launcher = ["plasmashell", "activate application launcher", "", ""]
    # QKeySequence is a D-Bus struct containing an array of four Qt key codes.
    bare_meta = [[0x01000022, 0, 0, 0]]

    if bare_meta not in await shortcuts.call_default_shortcut_keys(spotlight):
        # The Shortcuts KCM uses an empty action to load a newly installed desktop file.
        await shortcuts.call_do_register([desktop_id, "", "", ""])
        await shortcuts.call_unregister(desktop_id, "")
        if bare_meta not in await shortcuts.call_default_shortcut_keys(spotlight):
            raise RuntimeError("KDE could not load the Spotlight shortcut")

    spotlight_keys = await shortcuts.call_shortcut_keys(spotlight)
    if bare_meta not in spotlight_keys:
        await shortcuts.call_set_foreign_shortcut_keys(spotlight, [*spotlight_keys, bare_meta])
        if bare_meta not in await shortcuts.call_shortcut_keys(spotlight):
            raise RuntimeError("KDE rejected Meta for Spotlight")

    plasma_keys = await shortcuts.call_shortcut_keys(plasma_launcher)
    remaining_keys = [key for key in plasma_keys if key != bare_meta]
    moved = False
    try:
        if remaining_keys != plasma_keys:
            await shortcuts.call_set_foreign_shortcut_keys(plasma_launcher, remaining_keys)
        moved = (await shortcuts.call_action_list(bare_meta))[:2] == spotlight[:2]
        if not moved:
            raise RuntimeError("KDE did not route Meta to Spotlight")
    finally:
        if not moved and remaining_keys != plasma_keys:
            await shortcuts.call_set_foreign_shortcut_keys(plasma_launcher, plasma_keys)


async def main():
    async with asyncio.timeout(5):
        await configure(sys.argv[1])


if __name__ == "__main__":
    asyncio.run(main())
