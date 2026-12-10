#!/usr/bin/env python3
"""Run a smoke-test command in its own POSIX session, then stop its children.

Only signal the newly created process group, never the user's Neovim processes.
Keep the real command's status; a timeout returns 124.
"""
import os
import signal
import subprocess
import sys
import time


def group_exists(pgid):
    try:
        os.killpg(pgid, 0)
    except ProcessLookupError:
        return False
    return True


def wait_group(pgid, seconds):
    deadline = time.monotonic() + seconds
    while group_exists(pgid) and time.monotonic() < deadline:
        time.sleep(0.05)
    return not group_exists(pgid)


def signal_group(pgid, sig):
    try:
        os.killpg(pgid, sig)
    except ProcessLookupError:
        pass


def main(argv):
    if not argv:
        raise SystemExit('Usage: nvim-process.py command [args...]')
    proc = subprocess.Popen(argv, start_new_session=True)
    status = 1
    try:
        try:
            status = proc.wait(timeout=720)
        except subprocess.TimeoutExpired:
            print('[FAIL] Neovim smoke command timed out (12m)', file=sys.stderr)
            status = 124
        except KeyboardInterrupt:
            status = 130
    finally:
        # Tree-sitter may leave compiler/extractor children after :qa!. Give
        # them a short grace period, then terminate the isolated group.
        if not wait_group(proc.pid, 2):
            print('[INFO] Stopping remaining smoke-test child processes', file=sys.stderr)
            signal_group(proc.pid, signal.SIGTERM)
            if not wait_group(proc.pid, 2):
                signal_group(proc.pid, signal.SIGKILL)
        proc.wait(timeout=5)
    return status if status >= 0 else 128 - status


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
