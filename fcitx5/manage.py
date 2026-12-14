#!/usr/bin/env python3
"""Manage four Fcitx5 config files; never manage dictionary or learning data."""
import argparse
import difflib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

TEMPLATES = Path(__file__).resolve().parent / 'templates'
FILES = ('config', 'profile', 'conf/classicui.conf', 'conf/skk.conf')


def check_path(path):
    for part in (path, *path.parents):
        if part.is_symlink():
            raise ValueError(f'Refusing symlink: {part}')
    if path.exists() and not path.is_file():
        raise ValueError(f'Not a regular file: {path}')


def settings(content):
    """Fcitx INI has root-level keys, case-sensitive keys, and slash sections."""
    section = ''
    result = {}
    for raw in content.decode('utf-8').splitlines():
        line = raw.strip()
        if not line or line.startswith(('#', ';')):
            continue
        if line.startswith('[') and line.endswith(']'):
            section = line[1:-1]
            continue
        key, sep, value = line.partition('=')
        if not sep:
            raise ValueError(f'Invalid config line: {raw!r}')
        item = (section, key.strip())
        if item in result:
            raise ValueError(f'Duplicate config key: {item}')
        result[item] = value.strip()
    return result


def matches(name, old, desired):
    try:
        actual, expected = settings(old), settings(desired)
    except (ValueError, UnicodeError):
        return False
    # The UI may expand its defaults; only the three fonts are managed here.
    if name == 'conf/classicui.conf':
        return all(actual.get(k) == v for k, v in expected.items())
    # Fcitx may emit a commented or explicitly empty per-item Layout.
    if name == 'profile':
        actual = {k: v for k, v in actual.items()
                  if not (k[0].startswith('Groups/') and '/Items/' in k[0]
                          and k[1] == 'Layout' and not v)}
    return actual == expected


def changes(target):
    pending = []
    for name in FILES:
        dst = target / name
        check_path(dst)
        desired = (TEMPLATES / name).read_bytes()
        settings(desired)  # Validate templates before any mutation.
        if not dst.exists() or not matches(name, dst.read_bytes(), desired):
            pending.append((name, dst, desired))
    return pending


def report(target, pending):
    changed = {name: (dst, data) for name, dst, data in pending}
    for name in FILES:
        if name not in changed:
            print(f'[OK] {name}')
            continue
        dst, data = changed[name]
        if not dst.exists():
            print(f'[MISSING] {name}')
            continue
        print(f'[DIFF] {name}')
        old = dst.read_text(encoding='utf-8', errors='replace').splitlines(keepends=True)
        new = data.decode('utf-8').splitlines(keepends=True)
        print(''.join(difflib.unified_diff(old, new, fromfile=f'local/{name}',
                                         tofile=f'template/{name}')), end='')
    if pending:
        print('To synchronize: stop Fcitx5, then make apply-fcitx5.')


def atomic_write(dst, content):
    dst.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix='.dotfiles-', dir=dst.parent)
    try:
        with os.fdopen(fd, 'wb') as stream:
            stream.write(content)
        os.replace(tmp, dst)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


def apply(target, state, *, initial=False):
    pending = changes(target)
    if initial and any((target / name).exists() for name in FILES):
        print('Existing Fcitx5 settings; bootstrap leaves them unchanged.')
        return None
    if not pending:
        print('Already up to date.')
        return None
    state.mkdir(parents=True, exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix='fcitx5-', dir=state))
    absent = []
    for name, dst, _ in pending:
        if dst.exists():
            old = backup / name
            old.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(dst, old)
        else:
            absent.append(name)
    (backup / 'absent.txt').write_text('\n'.join(absent) + '\n', encoding='utf-8')
    print(f'Backup: {backup}', flush=True)
    written = []
    try:
        for name, dst, content in pending:
            atomic_write(dst, content)
            written.append((name, dst))
    except BaseException:
        for name, dst in reversed(written):
            old = backup / name
            if old.exists():
                atomic_write(dst, old.read_bytes())
                shutil.copymode(old, dst)
            else:
                dst.unlink()
        raise
    return backup


def stopped():
    proc = subprocess.run(['pgrep', '-u', str(os.getuid()), '-x', 'fcitx5'],
                          stdout=subprocess.DEVNULL, check=False)
    if proc.returncode != 1:
        raise RuntimeError('Stop Fcitx5 first (fcitx5-remote -e), then retry. '
                           'If it respawns, apply from a logged-out TTY.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=('status', 'apply', 'init'))
    args = parser.parse_args()
    if args.action != 'status' and os.getuid() == 0:
        parser.error('Run as your normal user, not root.')
    config = Path(os.environ.get('XDG_CONFIG_HOME') or Path.home() / '.config')
    state = Path(os.environ.get('XDG_STATE_HOME') or Path.home() / '.local/state') / 'dotfiles-fcitx5'
    target = config / 'fcitx5'
    try:
        if not config.is_absolute() or not state.is_absolute():
            raise ValueError('XDG paths must be absolute.')
        pending = changes(target)
        if args.action == 'status':
            report(target, pending)
            return
        if args.action == 'init' and any((target / name).exists() for name in FILES):
            print('Existing Fcitx5 settings; bootstrap leaves them unchanged.')
            return
        if not pending:
            print('Already up to date.')
            return
        stopped()
        if not (config / 'libskk/rules/StickyShift/metadata.json').is_file():
            raise RuntimeError('StickyShift rule missing; run make relink first.')
        apply(target, state, initial=args.action == 'init')
        print('Applied. Start Fcitx5 in your desktop session (fcitx5 -d).')
    except (OSError, ValueError, RuntimeError) as exc:
        parser.exit(1, f'fcitx5: {exc}\n')


if __name__ == '__main__':
    main()
