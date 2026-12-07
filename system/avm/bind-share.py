import os
from pathlib import Path
import pwd
import socket
import stat
import subprocess
import sys


def open_source(username, source):
    user = pwd.getpwnam(username)
    receiver, sender = socket.socketpair()
    pid = os.fork()
    if pid == 0:
        receiver.close()
        try:
            os.initgroups(username, user.pw_gid)
            os.setgid(user.pw_gid)
            os.setuid(user.pw_uid)
            fd = os.open(source, os.O_PATH)
            socket.send_fds(sender, [b"s"], [fd])
        except OSError as error:
            print(f"avm: {error}", file=sys.stderr, flush=True)
            os._exit(1)
        os._exit(0)

    sender.close()
    with receiver:
        _, fds, _, _ = socket.recv_fds(receiver, 1, 1)
    _, status = os.waitpid(pid, 0)
    if status or not fds:
        sys.exit(1)
    return fds[0]


def bind_share(username, source, destination, mode):
    # Resolve the source as the host user, then mount that same inode as root.
    fd = open_source(username, source)
    try:
        source_mode = os.fstat(fd).st_mode
        target = Path(destination)
        if stat.S_ISDIR(source_mode):
            target.mkdir(exist_ok=True)
        elif stat.S_ISREG(source_mode):
            target.touch(exist_ok=True)
        else:
            sys.exit(f"avm: share must be a directory or regular file: {source}")

        subprocess.run(
            ["mount", "--no-canonicalize", "--bind", "-o", mode,
             f"/proc/self/fd/{fd}", destination],
            pass_fds=(fd,), check=True,
        )
    finally:
        os.close(fd)


if __name__ == "__main__":
    bind_share(*sys.argv[1:])
