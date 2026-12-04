"""Expose the focused window's com.canonical.dbusmenu tree to Quickshell."""
import asyncio
import json
import sys
import time

from dbus_next import Message, MessageType, Variant
from dbus_next.aio import MessageBus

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


async def main():
    bus = await MessageBus().connect()
    # KDE's appmenu daemon publishes the Wayland registrar while a view is present.
    await bus.request_name("org.kde.kappmenuview")
    await call(bus, DBUS, "AddMatch", "s", [f"type='signal',interface='{INTERFACE}'"])
    refresh = asyncio.Event()
    endpoint = None
    generation = 0

    def changed(msg):
        if (endpoint and msg.message_type == MessageType.SIGNAL and msg.sender == endpoint[0]
                and msg.path == endpoint[1] and msg.interface == INTERFACE
                and msg.member in ("LayoutUpdated", "ItemsPropertiesUpdated")):
            refresh.set()

    bus.add_message_handler(changed)

    async def publish():
        while True:
            await refresh.wait()
            refresh.clear()
            target, version = endpoint, generation
            children = []
            if target:
                try:
                    _, layout = await call(bus, target, "GetLayout", "iias", [0, -1, PROPERTIES])
                    children = unpack(layout)["children"]
                except RuntimeError:
                    pass  # A window can disappear between focus and GetLayout.
            if version == generation:
                print(json.dumps({"version": version, "menus": children}), flush=True)

    reader = asyncio.StreamReader()
    await asyncio.get_running_loop().connect_read_pipe(lambda: asyncio.StreamReaderProtocol(reader), sys.stdin)
    publisher = asyncio.create_task(publish())
    try:
        while line := await reader.readline():
            cmd = json.loads(line)
            if cmd["op"] == "watch":
                generation, endpoint = cmd["version"], None
                if cmd["service"] and cmd["path"]:
                    try:
                        owner, = await call(bus, DBUS, "GetNameOwner", "s", [cmd["service"]])
                        endpoint = (owner, cmd["path"], INTERFACE)
                    except RuntimeError:
                        pass
                refresh.set()
            elif endpoint and cmd["version"] == generation:
                try:
                    if cmd["op"] == "open":
                        await call(bus, endpoint, "AboutToShow", "i", [cmd["id"]])
                        refresh.set()
                    elif cmd["op"] == "click":
                        await call(bus, endpoint, "Event", "isvu", [
                            cmd["id"], "clicked", Variant("i", 0), int(time.time()) & 0xffffffff])
                except RuntimeError:
                    refresh.set()
    finally:
        publisher.cancel()
        bus.disconnect()


if __name__ == "__main__":
    asyncio.run(main())
