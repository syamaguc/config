#!/usr/bin/env python3
"""Link only the explicitly selected Firefox profile's userChrome.css."""
import argparse
import configparser
import os
from pathlib import Path
import sys
import tempfile

ROOT = Path(__file__).resolve().parent
SOURCES = {"minimal": ROOT / "chrome/userChrome.css",
           "safe": ROOT / "chrome/userChrome-safe.css"}


def present(path):
    return os.path.lexists(path)


def profile_bases():
    home = Path.home()
    return [home / "Library/Application Support/Firefox", home / ".mozilla/firefox",
            home / ".config/mozilla/firefox", home / ".var/app/org.mozilla.firefox/.mozilla/firefox"]


def list_profiles():
    found = set()
    for base in profile_bases():
        ini = base / "profiles.ini"
        if not ini.is_file():
            continue
        cfg = configparser.ConfigParser(interpolation=None)
        cfg.read(ini, encoding="utf-8")
        for section in cfg.sections():
            if not section.startswith("Profile") or not cfg.has_option(section, "Path"):
                continue
            p = Path(cfg[section]["Path"])
            if cfg[section].get("IsRelative", "1") == "1":
                p = base / p
            p = p.resolve()
            if p not in found:
                found.add(p)
                print(f"{cfg[section].get('Name', section)}: {p}")
    if not found:
        print("No profiles found. Open about:support in Firefox and copy the Profile Folder path.")
    print("Select the active profile yourself using about:support; no automatic selection.")


def managed(path):
    if not path.is_symlink():
        return False
    return path.resolve(strict=False) in SOURCES.values()


def link_atomic(source, target):
    with tempfile.TemporaryDirectory(prefix=".dotfiles-link-", dir=target.parent) as tmp:
        stage = Path(tmp) / "userChrome.css"
        stage.symlink_to(source)
        os.replace(stage, target)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("action", choices=["list", "install", "uninstall", "status"], nargs="?", default="list")
    p.add_argument("--profile", help="Exact Profile Folder from about:support")
    p.add_argument("--mode", choices=SOURCES, default="minimal")
    p.add_argument("--replace", action="store_true", help="Back up an existing unmanaged userChrome.css, then replace it")
    args = p.parse_args()
    if args.action == "list":
        list_profiles()
        return
    if not args.profile:
        p.error("--profile is required; use about:support to select it")
    profile = Path(args.profile).expanduser().resolve(strict=True)
    if not profile.is_dir() or not (profile / "prefs.js").is_file():
        p.error("Not an existing Firefox profile (prefs.js missing)")
    chrome = profile / "chrome"
    if chrome.is_symlink():
        p.error("chrome is a symlink; inspect it manually to avoid writing outside the profile")
    target = chrome / "userChrome.css"
    backup = chrome / "userChrome.css.before-dotfiles"
    if args.action == "status":
        print(f"Profile: {profile}\nCSS: {target}")
        print(f"Managed: {managed(target)}\nBackup: {present(backup)}")
        if target.is_symlink():
            print(f"Link: {os.readlink(target)}")
        return
    if args.action == "uninstall":
        if not managed(target):
            if present(target):
                p.error("Current CSS is not managed by this repository; no changes made")
            if present(backup):
                backup.rename(target)
                print(f"Restored: {target}")
            else:
                print("Nothing to uninstall")
            return
        if present(backup):
            os.replace(backup, target)
            print(f"Restored: {target}")
        else:
            target.unlink()
            print(f"Removed managed symlink: {target}")
        return
    source = SOURCES[args.mode]
    if not source.is_file():
        p.error(f"Missing source: {source}")
    chrome.mkdir(mode=0o700, exist_ok=True)
    backed_up = False
    if present(target) and not managed(target):
        if target.is_dir() and not target.is_symlink():
            p.error("userChrome.css is a directory; no changes made")
        if not args.replace:
            p.error("Existing CSS is unmanaged. Use --replace only after reviewing it; it will be backed up.")
        if present(backup):
            p.error(f"Backup already exists: {backup}; no changes made")
        target.rename(backup)
        backed_up = True
        print(f"Backed up: {backup}")
    try:
        link_atomic(source, target)
    except BaseException:
        if backed_up and not present(target):
            backup.rename(target)
        raise
    print(f"Linked: {target} -> {source}")
    print("Enable toolkit.legacyUserProfileCustomizations.stylesheets in about:config, then fully restart Firefox.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, configparser.Error) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        sys.exit(1)
