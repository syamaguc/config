"""Real disposable SSH keys with local fake GitHub CLI / Git. No network."""
import os
import subprocess
import tempfile
from pathlib import Path

tool = Path(__file__).resolve().parents[2] / "bin/bin/automation-key"
with tempfile.TemporaryDirectory(prefix="deploy key ") as tmp:
    home = Path(tmp)
    env = dict(os.environ, HOME=tmp, PATH=tmp + ":" + os.environ["PATH"],
               SSH_AUTH_SOCK="unavailable", GH_TOKEN="example")
    ssh = home / ".ssh"
    ssh.mkdir(mode=0o700)
    personal = ssh / "syamaguc_ed25519"
    personal.write_text("untouched")

    def run(*args, ok=True):
        result = subprocess.run([str(tool), *args], env=env, text=True, capture_output=True,
                                check=False)
        assert (result.returncode == 0) == ok, (args, result.stderr)
        return result.stdout.strip()

    for name in ("git", "gh"):
        stub = home / name
        stub.write_text("""#!/bin/sh
case "$0" in
  */git) test -z "$SSH_AUTH_SOCK$GH_TOKEN" && echo "$GIT_SSH_COMMAND $*" ;;
  */gh) case "$*" in
    *--paginate*) cat "$HOME/keys" ;;
    *) echo "$*" >> "$HOME/log" ;;
  esac ;;
esac
""")
        stub.chmod(0o700)
    public = run("create", "demo")
    assert public.startswith("ssh-ed25519 ") and public == run("show", "syamaguc/demo")
    assert run("list") == "syamaguc/demo"
    run("create", "demo", ok=False)
    run("create", "../oops", ok=False)
    folder = ssh / "automation/syamaguc/demo"
    assert (folder / "id_ed25519").stat().st_mode & 0o777 == 0o600
    result = run("test", "demo")
    assert "IdentityAgent=none" in result and "git@github.com:syamaguc/demo.git HEAD" in result
    assert "StrictHostKeyChecking=yes" in run("run", "demo", "--", "git", "fetch")
    (home / "keys").write_text('{"id":3,"key":"ssh-ed25519 other"}\n')
    run("register", "demo", "--write")
    assert "read_only=false" in (home / "log").read_text()
    run("revoke", "demo", "--yes")
    assert "DELETE" not in (home / "log").read_text()
    (home / "keys").write_text('{"id":7,"key":"' + public + '"}\n')
    run("revoke", "demo", "--yes")
    assert "repos/syamaguc/demo/keys/7 --method DELETE" in (home / "log").read_text()
    run("delete", "demo", ok=False)
    run("delete", "demo", "--yes")
    folder.symlink_to(ssh, target_is_directory=True)
    run("create", "demo", ok=False)
    run("delete", "demo", "--yes", ok=False)
    assert personal.read_text() == "untouched"
    print("PASS: repository key lifecycle")
