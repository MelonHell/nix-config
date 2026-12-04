"""Forward Unity LauncherEntry badges and progress from the session bus to QML."""

import asyncio
import json
from urllib.parse import unquote

from dbus_next import Message, MessageType
from dbus_next.aio import MessageBus


async def main():
    bus = await MessageBus().connect()
    entries = {}
    interface = "com.canonical.Unity.LauncherEntry"
    allowed = {"count", "count-visible", "progress", "progress-visible"}

    def handle(message):
        if message.message_type != MessageType.SIGNAL:
            return
        if message.interface == interface and message.member == "Update" and message.signature == "sa{sv}":
            uri, changes = message.body
            if not uri.startswith("application://"):
                return
            app = unquote(uri.removeprefix("application://")).removesuffix(".desktop")
            entry = entries.setdefault((message.sender, app), {})
            entry.update({key: val.value for key, val in changes.items() if key in allowed})
        elif message.interface == "org.freedesktop.DBus" and message.member == "NameOwnerChanged":
            name, old, new = message.body
            if name != old or new:
                return
            expired = [key for key in entries if key[0] == old]
            if not expired:
                return
            for key in expired:
                del entries[key]
        else:
            return

        merged = {}
        for (_, app), props in entries.items():
            merged.setdefault(app, {}).update(props)
        print(json.dumps(merged), flush=True)

    bus.add_message_handler(handle)
    for rule in [
        f"type='signal',interface='{interface}',member='Update'",
        "type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged'",
    ]:
        reply = await bus.call(Message(destination="org.freedesktop.DBus", path="/org/freedesktop/DBus",
                                       interface="org.freedesktop.DBus", member="AddMatch",
                                       signature="s", body=[rule]))
        if reply.message_type == MessageType.ERROR:
            raise RuntimeError(reply.body)
    await bus.wait_for_disconnect()


if __name__ == "__main__":
    asyncio.run(main())
