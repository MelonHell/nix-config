"""Forward KWin's focused window PID from the session bus to the scheduler."""

import asyncio
import logging

from dbus_next import BusType, Message, MessageType, NameFlag, RequestNameReply
from dbus_next.aio import MessageBus
from dbus_next.errors import DBusError
from dbus_next.service import ServiceInterface, method

BUS_NAME = "org.melonhell.System76SchedulerFocus"
PATH = "/org/melonhell/System76SchedulerFocus"
SCHEDULER = "com.system76.Scheduler"
DBUS = "org.freedesktop.DBus"
DBUS_PATH = "/org/freedesktop/DBus"


class FocusBridge(ServiceInterface):
    def __init__(self):
        super().__init__(BUS_NAME)
        self.pid = None
        self.pending = asyncio.Event()

    @method()
    def SetForegroundProcess(self, pid: "i"):
        if pid <= 0:
            raise DBusError("org.freedesktop.DBus.Error.InvalidArgs", "Expected a positive PID")
        self.pid = pid
        self.pending.set()

    def scheduler_owner_changed(self, message):
        if (
            message.message_type == MessageType.SIGNAL
            and message.sender == DBUS
            and message.path == DBUS_PATH
            and message.interface == DBUS
            and message.member == "NameOwnerChanged"
            and message.signature == "sss"
            and message.body[0] == SCHEDULER
            and message.body[2]
            and self.pid is not None
        ):
            self.pending.set()

    async def forward(self, bus):
        while True:
            await self.pending.wait()
            self.pending.clear()
            try:
                async with asyncio.timeout(5):
                    reply = await bus.call(Message(
                        destination=SCHEDULER,
                        path="/com/system76/Scheduler",
                        interface=SCHEDULER,
                        member="SetForegroundProcess",
                        signature="u",
                        body=[self.pid],
                    ))
            except TimeoutError:
                logging.warning("System76 Scheduler did not respond to SetForegroundProcess")
                continue

            if reply.message_type == MessageType.ERROR and reply.error_name not in (
                f"{DBUS}.Error.ServiceUnknown",
                f"{DBUS}.Error.NameHasNoOwner",
            ):
                logging.warning("SetForegroundProcess failed: %s %s", reply.error_name, reply.body)


async def watch_connection(bus, name):
    await bus.wait_for_disconnect()
    raise ConnectionError(f"Disconnected from the {name} D-Bus")


async def main():
    bridge = FocusBridge()
    system = await MessageBus(bus_type=BusType.SYSTEM).connect()
    system.add_message_handler(bridge.scheduler_owner_changed)
    reply = await system.call(Message(
        destination=DBUS,
        path=DBUS_PATH,
        interface=DBUS,
        member="AddMatch",
        signature="s",
        body=[f"type='signal',sender='{DBUS}',path='{DBUS_PATH}',interface='{DBUS}',"
              f"member='NameOwnerChanged',arg0='{SCHEDULER}'"],
    ))
    if reply.message_type == MessageType.ERROR:
        raise RuntimeError(f"Cannot watch System76 Scheduler: {reply.error_name} {reply.body}")

    session = await MessageBus().connect()
    session.export(PATH, bridge)
    if await session.request_name(BUS_NAME, NameFlag.DO_NOT_QUEUE) != RequestNameReply.PRIMARY_OWNER:
        raise RuntimeError(f"Cannot own {BUS_NAME}")

    async with asyncio.TaskGroup() as tasks:
        tasks.create_task(bridge.forward(system))
        tasks.create_task(watch_connection(system, "system"))
        tasks.create_task(watch_connection(session, "session"))


if __name__ == "__main__":
    asyncio.run(main())
