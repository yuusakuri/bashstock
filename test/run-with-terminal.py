"""Run a test command with a controlling terminal and a 20-second timeout."""

import errno
import os
import pty
import select
import signal
import sys
import time

pid, terminal_fd = pty.fork()
if pid == 0:
    os.execvp(sys.argv[1], sys.argv[1:])

deadline = time.monotonic() + 20
try:
    while time.monotonic() < deadline:
        ready, _, _ = select.select([terminal_fd], [], [], 0.1)
        if not ready:
            continue
        try:
            data = os.read(terminal_fd, 65536)
        except OSError as error:
            if error.errno != errno.EIO:
                raise
            break
        if not data:
            break
        os.write(1, data)
    else:
        os.kill(pid, signal.SIGKILL)
        os.waitpid(pid, 0)
        sys.exit(124)
finally:
    os.close(terminal_fd)
_, status = os.waitpid(pid, 0)
sys.exit(os.WEXITSTATUS(status) if os.WIFEXITED(status) else 128 + os.WTERMSIG(status))
