#!/usr/bin/env python3
"""Explicit macOS installation of Alacritty's official stable DMG."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import time

API = 'https://api.github.com/repos/alacritty/alacritty/releases/latest'
RELEASE = 'https://github.com/alacritty/alacritty/releases/download/'
VERSION = re.compile(r'v?(\d+)\.(\d+)\.(\d+)')


def version(value):
    match = VERSION.fullmatch(value)
    if not match:
        raise ValueError(f'Unsupported version: {value!r}')
    return tuple(map(int, match.groups()))


def release_asset(data):
    tag = data['tag_name']
    if not isinstance(tag, str) or not tag.startswith('v') or data['draft'] or data['prerelease']:
        raise ValueError('Expected a stable upstream release')
    ver = version(tag)
    name = f'Alacritty-{tag}.dmg'
    matches = [a for a in data['assets'] if a['name'] == name]
    if len(matches) != 1:
        raise ValueError(f'Expected exactly one universal DMG: {name}')
    asset = matches[0]
    url = RELEASE + tag + '/' + name
    digest = asset.get('digest') or ''
    if asset.get('browser_download_url') != url or not re.fullmatch(r'sha256:[0-9a-fA-F]{64}', digest):
        raise ValueError('Unexpected download URL or missing SHA-256 digest; refusing installation')
    return ver, url, digest.split(':')[1].lower()


def verify(path, expected):
    sha = hashlib.sha256()
    with path.open('rb') as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b''):
            sha.update(chunk)
    if sha.hexdigest() != expected:
        raise ValueError('DMG SHA-256 mismatch; refusing installation')


def run(*args, **kwargs):
    return subprocess.run(args, check=True, **kwargs)


def download(url, target):
    run('/usr/bin/curl', '-q', '--fail', '--silent', '--show-error', '--location',
        '--proto', '=https', '--proto-redir', '=https', '--connect-timeout', '15',
        '--max-time', '300', '--retry', '2', '--output', str(target), url)


def executable(app):
    return app / 'Contents/MacOS/alacritty'


def app_version(app):
    if app.is_symlink() or not app.is_dir():
        raise ValueError(f'Not a normal app bundle: {app}')
    with (app / 'Contents/Info.plist').open('rb') as stream:
        info = plistlib.load(stream)
    if info.get('CFBundleIdentifier') != 'org.alacritty' or info.get('CFBundleExecutable') != 'alacritty':
        raise ValueError(f'Unexpected app identity: {app}')
    if not executable(app).is_file() or not os.access(executable(app), os.X_OK):
        raise ValueError(f'Missing executable: {app}')
    return version(info['CFBundleShortVersionString'])


def choose_app(home, system=Path('/Applications')):
    user = home / 'Applications'
    paths = [system / 'Alacritty.app', user / 'Alacritty.app']
    existing = [p for p in paths if os.path.lexists(p)]
    if len(existing) > 1:
        raise ValueError('Two Alacritty apps found. Choose one manually before continuing.')
    if existing:
        return existing[0]
    return paths[0] if os.access(system, os.W_OK) else paths[1]


def ensure_not_brew_managed():
    brew = shutil.which('brew')
    if not brew:
        return
    room = Path(run(brew, '--caskroom', stdout=subprocess.PIPE, text=True).stdout.strip())
    if os.path.lexists(room / 'alacritty'):
        raise ValueError('Homebrew Caskroom still contains alacritty; inspect and migrate it manually first.')


def ensure_stopped():
    result = subprocess.run(['/usr/bin/pgrep', '-ix', '-u', str(os.getuid()), 'alacritty'], stdout=subprocess.DEVNULL)
    if result.returncode == 0:
        raise ValueError('Quit Alacritty completely and run from Terminal.app.')
    if result.returncode != 1:
        raise ValueError('Unable to check running Alacritty processes')


def check_link(link, target):
    if os.path.lexists(link) and not (link.is_symlink() and link.resolve(strict=False) == target.resolve(strict=False)):
        raise ValueError(f'Existing CLI path points elsewhere: {link}; inspect manually')


def link_cli(link, target):
    check_link(link, target)
    if not os.path.lexists(link):
        link.parent.mkdir(parents=True, exist_ok=True)
        link.symlink_to(target)


def quarantine(app):
    # curl does not reliably mark downloaded files. Preserve any existing mark;
    # otherwise mark the bundle so Gatekeeper can assess it on first launch.
    key = 'com.apple.quarantine'
    found = subprocess.run(['/usr/bin/xattr', '-p', key, str(app)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if found.returncode != 0:
        run('/usr/bin/xattr', '-w', key, f'0081;{int(time.time()):x};dotfiles;', str(app))


def install_image(dmg, stage, expected):
    # Never recursively clean a mounted volume if detach fails.
    mount = Path(tempfile.mkdtemp(prefix='alacritty-mount-'))
    attached = False
    try:
        run('/usr/bin/hdiutil', 'attach', '-readonly', '-nobrowse', '-mountpoint', str(mount), str(dmg), stdout=subprocess.DEVNULL)
        attached = True
        source = mount / 'Alacritty.app'
        if app_version(source) != expected:
            raise ValueError('DMG app version differs from release')
        run('/usr/bin/ditto', str(source), str(stage))
        if app_version(stage) != expected:
            raise ValueError('Copied app version differs from release')
        archs = run('/usr/bin/lipo', '-archs', str(executable(stage)), stdout=subprocess.PIPE, text=True).stdout.split()
        if platform.machine() not in archs:
            raise ValueError('App does not support this Mac architecture')
        quarantine(stage)
    finally:
        if attached:
            run('/usr/bin/hdiutil', 'detach', str(mount), stdout=subprocess.DEVNULL)
        mount.rmdir()


def replace_app(stage, app, link):
    # Keep an old bundle outside the normal application scan; same filesystem.
    backup = None
    if os.path.lexists(app):
        backup = Path(tempfile.mkdtemp(prefix='.alacritty-backup-', dir=app.parent)) / 'Alacritty.app'
        try:
            app.rename(backup)
        except BaseException:
            backup.parent.rmdir()
            raise
    try:
        stage.rename(app)
        try:
            link_cli(link, executable(app))
        except BaseException:
            app.rename(stage)
            raise
    except BaseException:
        if backup is not None:
            backup.rename(app)
            backup.parent.rmdir()
        raise
    return backup


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['install', 'upgrade'])
    args = parser.parse_args()
    if platform.system() != 'Darwin' or os.getuid() == 0 or os.environ.get('CI', '').lower() == 'true':
        raise ValueError('Run as a regular user on a local macOS machine, not in CI')
    if platform.machine() not in ('arm64', 'x86_64'):
        raise ValueError('Unsupported Mac architecture')
    home = Path.home()
    ensure_not_brew_managed()
    app = choose_app(home)
    link = home / '.local/bin/alacritty'
    check_link(link, executable(app))
    old = app_version(app) if os.path.lexists(app) else None
    if old is not None and args.action == 'install':
        link_cli(link, executable(app))
        print(f'Already installed: {app} ({old}); use make upgrade-alacritty to update.')
        return
    app.parent.mkdir(parents=True, exist_ok=True)
    lock = app.parent / '.alacritty-dotfiles.lock'
    lock.mkdir()  # Refuse concurrent invocations; never remove another process's lock.
    try:
        with tempfile.TemporaryDirectory(prefix='.alacritty-stage-', dir=app.parent) as temp:
            tmp = Path(temp)
            download(API, tmp / 'release.json')
            ver, url, digest = release_asset(json.loads((tmp / 'release.json').read_text()))
            if old is not None and old >= ver:
                link_cli(link, executable(app))
                print(f'Already at or above latest stable release: {old}')
                return
            ensure_stopped()
            print(f'Downloading official Alacritty {ver} from {url}', flush=True)
            dmg = tmp / 'Alacritty.dmg'
            download(url, dmg)
            verify(dmg, digest)
            stage = tmp / 'Alacritty.app'
            install_image(dmg, stage, ver)
            ensure_stopped()
            if (app_version(app) if os.path.lexists(app) else None) != old:
                raise ValueError('Installed app changed while preparing upgrade')
            backup = replace_app(stage, app, link)
            print(f'Installed: {app}\nCLI: {link}')
            if backup:
                print(f'Previous app kept at: {backup}')
            print('Launch Alacritty from Finder. Follow your organization’s Gatekeeper policy; no security bypass was performed.')
    finally:
        lock.rmdir()


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError, subprocess.CalledProcessError) as exc:
        print(f'Alacritty: {exc}', file=sys.stderr)
        sys.exit(1)
