"""Open or reuse a project window in a shared Linux tmux session."""
import fcntl
import os
from pathlib import Path
import re
import subprocess as sp
import sys
import tomllib

HOME = Path.home()
CACHE = Path(os.environ.get("XDG_CACHE_HOME", HOME / ".cache")) / "ide"
WINDOWS = "Windows (ssh windows)"


def tmux(*args):
    return sp.check_output(["tmux", *args], text=True).rstrip("\n")


def projects():
    result = sp.run(["ghq", "list", "-p"], text=True, stdout=sp.PIPE, check=True)
    paths = [Path(line) for line in result.stdout.splitlines()]
    paths.extend([HOME / "config", HOME / "keiba/analysis", HOME / "wallpaper-lab"])
    return sorted({p.resolve() for p in paths if p.is_dir() and (p / ".git").exists()
                   and not any(c in str(p) for c in "\t\n\r")})


def repo_name(path):
    origin = sp.run(["git", "-C", str(path), "config", "--get", "remote.origin.url"],
                    text=True, capture_output=True).stdout.strip().rstrip("/")
    name = re.split(r"[:/]", origin)[-1].removesuffix(".git")
    return name if re.fullmatch(r"[\w.-]+", name) else path.name


def windows(session):
    rows = tmux("list-windows", "-t", session, "-F",
                "#{window_id}\t#{window_name}\t#{@ide-root}")
    return [row.split("\t", 2) for row in rows.splitlines()]


def identify(wid, path):
    tmux("set-option", "-w", "-t", wid, "automatic-rename", "off")
    tmux("set-option", "-w", "-t", wid, "allow-rename", "off")
    tmux("set-option", "-w", "-t", wid, "@ide-root", str(path))
    tmux("rename-window", "-t", wid, repo_name(path))


def disambiguate(session):
    groups = {}
    for wid, _, root in windows(session):
        if root:
            path = Path(root)
            groups.setdefault(repo_name(path), []).append((wid, path))
    for name, group in groups.items():
        for wid, path in group:
            label = name if len(group) == 1 else f"{path.parent.name}/{name}"
            tmux("rename-window", "-t", wid, label)


def migrate(session):
    if tmux("show-options", "-qv", "-t", session + ":", "@ide-dynamic") == "1":
        return
    # Only map the old launcher's known names. Leave all processes and splits alone.
    root = HOME / "ghq/github.com/syamaguc"
    old = {"Jupyter": [HOME / "keiba/analysis", root / "keiba-analysis"],
           "Blog": [root / "keiba-science", root / "keiba-blog"],
           "Wallpaper": [root / "wallpaper-lab", HOME / "wallpaper-lab"],
           "Manga": [root / "manga-lab"], "Config": [HOME / "config", root / "config"]}
    for wid, name, current in windows(session):
        for path in old.get(name, []):
            if not current and (path / ".git").exists():
                identify(wid, path.resolve())
                break
    disambiguate(session)
    tmux("set-option", "-t", session + ":", "@ide-dynamic", "1")


def roles(path):
    config = path / ".ide.toml"
    if config.is_file():
        with config.open("rb") as source:
            items = tomllib.load(source)["layout"]["panes"]
        if (not isinstance(items, list) or not 1 <= len(items) <= 5
                or items[0] != "shell" or any(not isinstance(x, str) or
                not re.fullmatch(r"[a-zA-Z0-9_-]{1,32}", x) for x in items)):
            raise ValueError("layout.panes は shell から始まる 1〜5 個のラベルを指定してください")
        return items
    items = ["shell", "run"]
    makefile = path / "Makefile"
    if makefile.is_file():
        with makefile.open("rb") as source:
            if re.search(rb"^comfy-run\s*:", source.read(65536), re.M):
                items.append("comfy-run")
    return items + ["codex"]


def open_window(session, path):
    target = session + ":"
    for wid, name, root in windows(session):
        if (path and root == str(path)) or (not path and name == "Windows"):
            tmux("select-window", "-t", session + ":" + wid)
            return
    if not path:
        tmux("new-window", "-t", target, "-n", "Windows", "-c", str(HOME),
             "bash", "-c", 'ssh windows; exec "${SHELL:-/bin/bash}" -l')
        return
    items = roles(path)
    wid = tmux("new-window", "-dP", "-F", "#{window_id}", "-t", target,
               "-n", repo_name(path), "-c", str(path))
    identify(wid, path)
    disambiguate(session)
    work = tmux("display-message", "-p", "-t", wid, "#{pane_id}")
    pane = work
    for i, role in enumerate(items):
        if i:
            # Split the remainder so that each right-hand pane has equal height.
            percent = 40 if i == 1 else 100 - 100 // (len(items) - i + 1)
            pane = tmux("split-window", "-dP", "-F", "#{pane_id}", "-t", pane,
                        "-h" if i == 1 else "-v", "-p", str(percent), "-c", str(path))
        label = role if role in ("shell", "codex") else "make " + role
        tmux("set-option", "-p", "-t", pane, "@ide-role", label)
    tmux("set-option", "-w", "-t", wid, "pane-border-status", "top")
    tmux("set-option", "-w", "-t", wid, "pane-border-format", "#{?@ide-role,#{@ide-role},#{pane_title}}")
    tmux("select-pane", "-t", work)
    tmux("select-window", "-t", session + ":" + wid)


def main():
    action = sys.argv[1]
    if action == "pick":
        # Popup environment values are not expanded as formats by older tmux.
        sessions = tmux("list-sessions", "-F", "#{session_name} #{@ide-shared}").splitlines()
        session = next((name for name in ("ide", "ide-shared") if name + " 1" in sessions), "")
    else:
        session = sys.argv[2]
    if session not in ("ide", "ide-shared") or tmux(
            "show-options", "-qv", "-t", session + ":", "@ide-shared") != "1":
        raise ValueError("共有 ide セッションで実行してください")
    if action == "migrate":
        migrate(session)
        return
    options = {os.path.relpath(p, HOME): p for p in projects()}
    options[WINDOWS] = None
    # SSH-created tmux servers may never have inherited interactive Zsh options.
    # tmux supplies the size, fzf draws the only border against its own background.
    env = os.environ.copy()
    theme = Path(env.get("ZDOTDIR") or HOME / ".config/zsh") / "fzf-theme"
    if theme.is_file():
        env.pop("FZF_DEFAULT_OPTS_FILE", None)
        env["FZF_DEFAULT_OPTS"] = theme.read_text(encoding="utf-8")
    # Explicit popup colors override the shell palette's terminal-default (-1) background.
    result = sp.run(["fzf", "--no-multi", "--reverse", "--border=rounded", "--prompt=Project > ",
                     "--color=bg:#1a1b26,gutter:#1a1b26,bg+:#292e42,fg:#c0caf5,fg+:#c0caf5,border:#414868"],
                    env=env, input="\n".join(options), text=True, stdout=sp.PIPE)
    if result.returncode in (1, 130):
        return
    result.check_returncode()
    CACHE.mkdir(parents=True, exist_ok=True)
    with (CACHE / "setup.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        open_window(session, options[result.stdout.rstrip("\n")])


if __name__ == "__main__":
    try:
        main()
    except (OSError, KeyError, ValueError, sp.CalledProcessError) as exc:
        sys.exit(f"ide: {exc}")
