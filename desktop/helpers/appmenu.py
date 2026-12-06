"""Expose the focused window's com.canonical.dbusmenu tree to Quickshell."""
import asyncio
import json
import sys
import time

from dbus_next import Message, MessageType, RequestNameReply, Variant
from dbus_next.aio import MessageBus

from bus_commands import run_commands

INTERFACE = "com.canonical.dbusmenu"
DBUS = ("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus")
PROPERTIES = ["label", "type", "visible", "enabled", "children-display",
              "toggle-type", "toggle-state", "shortcut"]


def unpack(layout):
    key, variants, children = layout
    props = {k: v.value for k, v in variants.items()}
    label = props.get("label", "").replace("__", "\0").replace("_", "").replace("\0", "_")
    return {
        "id": key, "text": label, "enabled": props.get("enabled", True),
        "visible": props.get("visible", True), "separator": props.get("type") == "separator",
        "submenu": props.get("children-display") == "submenu" or bool(children),
        "checkable": bool(props.get("toggle-type")), "checked": props.get("toggle-state") == 1,
        "shortcut": ", ".join("+".join(seq) for seq in props.get("shortcut", [])),
        "children": [unpack(child.value) for child in children],
    }


async def call(bus, endpoint, member, signature="", body=None):
    reply = await bus.call(Message(destination=endpoint[0], path=endpoint[1],
                                   interface=endpoint[2], member=member,
                                   signature=signature, body=body or []))
    if reply.message_type == MessageType.ERROR:
        raise RuntimeError(reply.error_name)
    return reply.body


async def watch_menu(bus, service, path, version, commands):
    try:
        owner, = await call(bus, DBUS, "GetNameOwner", "s", [service])
    except RuntimeError:
        return  # The window disappeared before its menu could be read.
    endpoint = owner, path, INTERFACE
    refresh_pending = False

    def refresh():
        nonlocal refresh_pending
        if not refresh_pending:
            refresh_pending = True
            commands.put_nowait(("refresh", 0))

    def changed(msg):
        if (msg.message_type == MessageType.SIGNAL and msg.sender == owner and msg.path == path
                and msg.interface == INTERFACE and msg.member in ("LayoutUpdated", "ItemsPropertiesUpdated")):
            refresh()

    bus.add_message_handler(changed)
    try:
        refresh()
        while True:
            op, key = await commands.get()
            if op == "refresh":
                refresh_pending = False
                try:
                    _, layout = await call(bus, endpoint, "GetLayout", "iias", [0, -1, PROPERTIES])
                    menus = unpack(layout)["children"]
                except Exception as error:
                    # A malformed tree from one application must not take down the helper for every window.
                    print(f"appmenu: {service}{path}: {error!r}", file=sys.stderr, flush=True)
                    menus = []
                print(json.dumps({"version": version, "menus": menus}), flush=True)
            else:
                try:
                    if op == "open":
                        await call(bus, endpoint, "AboutToShow", "i", [key])
                        refresh()
                    elif op == "click":
                        await call(bus, endpoint, "Event", "isvu", [
                            key, "clicked", Variant("i", 0), int(time.time()) & 0xffffffff])
                except RuntimeError:
                    refresh()
    finally:
        bus.remove_message_handler(changed)


async def handle_commands(bus, requests):
    # KDE's appmenu daemon publishes the Wayland registrar while a view is present.
    reply = await bus.request_name("org.kde.kappmenuview")
    if reply not in (RequestNameReply.PRIMARY_OWNER, RequestNameReply.ALREADY_OWNER):
        print(f"appmenu: org.kde.kappmenuview is held by another client ({reply.name}); GTK and Qt menus may not arrive",
              file=sys.stderr, flush=True)
    await call(bus, DBUS, "AddMatch", "s", [f"type='signal',interface='{INTERFACE}'"])

    async with asyncio.TaskGroup() as group:
        watcher = None
        version = None
        async for cmd in requests:
            if cmd["op"] == "watch":
                # A stalled exporter must not hold the next window's menu or receive its actions.
                if watcher is not None:
                    watcher.cancel()
                    watcher = None
                version = cmd["version"]
                if cmd["service"] and cmd["path"]:
                    commands = asyncio.Queue()
                    watcher = group.create_task(watch_menu(bus, cmd["service"], cmd["path"], version, commands))
            elif watcher is not None and not watcher.done() and cmd["version"] == version:
                commands.put_nowait((cmd["op"], cmd["id"]))
        if watcher is not None:
            watcher.cancel()


async def main():
    bus = await MessageBus().connect()
    await run_commands(bus, lambda requests: handle_commands(bus, requests))


if __name__ == "__main__":
    asyncio.run(main())
