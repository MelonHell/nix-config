"""Expose the focused window's com.canonical.dbusmenu branches to Quickshell."""
import asyncio
import json
import sys
import time
from collections import Counter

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
    cached = {}
    opened = Counter()
    layout_updates = set()
    property_updates = set()
    refresh_pending = False

    def schedule_refresh():
        nonlocal refresh_pending
        if not refresh_pending:
            refresh_pending = True
            commands.put_nowait(("refresh", 0))

    def changed(msg):
        if not (msg.message_type == MessageType.SIGNAL and msg.sender == owner
                and msg.path == path and msg.interface == INTERFACE):
            return
        if msg.member == "LayoutUpdated":
            _, parent = msg.body
            layout_updates.add(parent)
            schedule_refresh()
        elif msg.member == "ItemsPropertiesUpdated":
            updates, removals = msg.body
            property_updates.update(item[0] for item in updates + removals)
            schedule_refresh()

    async def load(key):
        try:
            _, layout = await call(bus, endpoint, "GetLayout", "iias", [key, 1, PROPERTIES])
            cached[key] = unpack(layout)["children"]
        except Exception as error:
            # A malformed tree from one application must not take down the helper for every window.
            print(f"appmenu: {service}{path}: {error!r}", file=sys.stderr, flush=True)
            cached.pop(key, None)

    async def refresh(layout, properties):
        visited = set()

        async def visit(key, parent_invalidated=False):
            if key in visited:
                return
            visited.add(key)
            invalidated = parent_invalidated or key in layout
            # The containing branch also carries the changed row's visibility and type.
            rows_changed = any(row["id"] in layout or row["id"] in properties for row in cached.get(key, []))
            if invalidated or rows_changed or (key == 0 and key not in cached):
                if key == 0 or opened[key]:
                    await load(key)
                else:
                    cached.pop(key, None)
            for row in cached.get(key, []):
                if row["visible"] and row["submenu"]:
                    await visit(row["id"], invalidated)

        await visit(0)

    def publish():
        found = set()

        def branch(key):
            if key in found:
                return []
            found.add(key)
            return [{
                **row,
                "children": branch(row["id"]) if row["visible"] and row["submenu"] else [],
            } for row in cached.get(key, [])]

        menus = branch(0)
        for key in cached.keys() - found:
            del cached[key]
        print(json.dumps({"version": version, "menus": menus}), flush=True)

    bus.add_message_handler(changed)
    try:
        await load(0)
        publish()
        while True:
            op, key = await commands.get()
            if op == "refresh":
                refresh_pending = False
                layout, layout_updates = layout_updates, set()
                props, property_updates = property_updates, set()
                await refresh(layout, props)
                publish()
            elif op == "open":
                opened[key] += 1
                try:
                    await call(bus, endpoint, "AboutToShow", "i", [key])
                except RuntimeError:
                    pass  # Static exporters may omit AboutToShow.
                await load(key)
                publish()
            elif op == "close":
                if opened[key] > 1:
                    opened[key] -= 1
                else:
                    opened.pop(key, None)
            elif op == "click":
                try:
                    await call(bus, endpoint, "Event", "isvu", [
                        key, "clicked", Variant("i", 0), int(time.time()) & 0xffffffff])
                except RuntimeError:
                    layout_updates.add(0)
                    schedule_refresh()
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
