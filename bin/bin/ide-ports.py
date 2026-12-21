"""Linux listener discovery and macOS SSH forwarding for the shared IDE."""
import ipaddress
import json
import os
from pathlib import Path
import re
import selectors
import subprocess as sp
import sys
import tempfile
import time


def listeners():
    # Resolve the listening socket inode rather than trusting process names or logs.
    sockets = {}
    for table in (Path("/proc/net/tcp"), Path("/proc/net/tcp6")):
        if not table.exists():
            continue
        for line in table.read_text().splitlines()[1:]:
            fields = line.split()
            if fields[3] != "0A":
                continue
            addr, port = fields[1].split(":")
            ip = ipaddress.ip_address(b"".join(int(addr[i:i+8], 16).to_bytes(4, sys.byteorder)
                                                for i in range(0, len(addr), 8)))
            if int(port, 16) >= 1024 and (ip.is_unspecified or ip in (
                    ipaddress.ip_address("127.0.0.1"), ipaddress.ip_address("::1"))):
                sockets[fields[9]] = (int(port, 16), ip.version)
    return sockets


def discover():
    panes = sp.check_output(["tmux", "list-panes", "-a", "-F",
                             "#{@ide-shared}\t#{@ide-root}\t#{pane_pid}\t#{@ide-role}"],
                            text=True)
    roots = set()
    for line in panes.splitlines():
        shared, project, pid, role = line.split("\t", 3)
        if shared == "1" and project and role.startswith("make "):
            roots.add(int(pid))
    if not roots:
        return {}
    children = {}
    for row in sp.check_output(["ps", "-eo", "pid=,ppid="], text=True).splitlines():
        pid, parent = map(int, row.split())
        children.setdefault(parent, []).append(pid)
    sockets = listeners()
    ports = {}
    seen = set()
    while roots:
        pid = roots.pop()
        if pid in seen:
            continue
        seen.add(pid)
        roots.update(children.get(pid, []))
        directory = Path(f"/proc/{pid}/fd")
        try:
            descriptors = list(directory.iterdir())
        except OSError:
            continue
        for fd in descriptors:
            try:
                link = os.readlink(fd)
            except OSError:
                continue
            match = re.fullmatch(r"socket:\[(\d+)\]", link)
            if match and match[1] in sockets:
                port, family = sockets[match[1]]
                ports[port] = min(family, ports.get(port, 6))
    return ports


def parse(data):
    ports = json.loads(data)
    if not isinstance(ports, dict) or not all(
            re.fullmatch(r"[1-9][0-9]{3,4}", port) and 1024 <= int(port) <= 65535
            and family in (4, 6) for port, family in ports.items()):
        raise ValueError("invalid port list")
    return {int(p): family for p, family in ports.items()}


def reconcile(active, wanted, control):
    for port, family in list(active.items()):
        if wanted.get(port) != family and control("cancel", port, family):
            del active[port]
    for port, family in wanted.items():
        if port not in active and control("forward", port, family):
            active[port] = family


def connect():
    # Keep the interactive client separate: the long-lived monitor must never hold it open.
    with tempfile.TemporaryDirectory(prefix="ide-", dir="/tmp") as tmp:
        socket = tmp + "/master"
        ssh = ["ssh", "-S", socket]
        master = sp.Popen([*ssh, "-M", "-o", "ControlPersist=no",
                           "-o", "ServerAliveInterval=30", "-o", "ServerAliveCountMax=3",
                           "-N", "linux"])
        session = None
        active = {}
        client = [*ssh, "-o", "ControlMaster=no", "-o", "BatchMode=yes",
                  "-o", "ProxyCommand=false"]
        log = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "ide/ports.log"

        def control(action, port, family):
            host = "127.0.0.1" if family == 4 else "[::1]"
            spec = f"127.0.0.1:{port}:{host}:{port}"
            result = sp.run([*client, "-O", action, "-L", spec, "linux"], timeout=5,
                            stdin=sp.DEVNULL, capture_output=True)
            return result.returncode == 0

        def status(message):
            try:
                log.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
                log.write_text(message + "\n")
            except OSError:
                pass

        def monitor():
            # A single multiplexed channel keeps discovery off the interactive TTY.
            with sp.Popen([*client, "-T", "linux", 'python3 -u "$HOME/bin/ide-ports.py" watch'],
                          stdin=sp.DEVNULL, stdout=sp.PIPE, stderr=sp.DEVNULL) as remote:
                try:
                    with selectors.DefaultSelector() as selector:
                        selector.register(remote.stdout, selectors.EVENT_READ)
                        while session.poll() is None:
                            if not selector.select(timeout=10):
                                raise TimeoutError
                            line = remote.stdout.readline()
                            if not line:
                                raise EOFError
                            wanted = parse(line)
                            reconcile(active, wanted, control)
                            status(f"転送中 {sorted(active)} / 転送失敗 {sorted(wanted.keys() - active.keys())}")
                finally:
                    remote.terminate()

        try:
            while not Path(socket).exists():
                if master.poll() is not None:
                    return master.returncode or 1
                time.sleep(.1)
            session = sp.Popen([*client, "-t", "linux", 'bash "$HOME/bin/ide.sh" --remote'])
            while session.poll() is None:
                try:
                    monitor()
                except (OSError, EOFError, ValueError, sp.SubprocessError):
                    status("転送の検出に失敗。Linux の ide-ports.py と SSH 設定を確認してください。")
                    try:
                        reconcile(active, {}, control)
                    except (OSError, sp.SubprocessError):
                        pass
                try:
                    session.wait(timeout=2)
                except sp.TimeoutExpired:
                    pass
            return session.returncode
        finally:
            if master.poll() is None:
                master.terminate()
                try:
                    master.wait(3)
                except sp.TimeoutExpired:
                    master.kill()
                    master.wait()
            if session is not None and session.poll() is None:
                session.terminate()
                session.wait()
            status("SSH 接続終了")


if __name__ == "__main__":
    if sys.argv[1:] == ["scan"]:
        print(json.dumps(discover()))
    elif sys.argv[1:] == ["watch"]:
        while True:
            print(json.dumps(discover()), flush=True)
            time.sleep(3)
    elif sys.argv[1:] == ["connect"]:
        sys.exit(connect())
    else:
        sys.exit("usage: ide-ports.py scan|watch|connect")
