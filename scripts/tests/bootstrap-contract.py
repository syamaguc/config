#!/usr/bin/env python3
"""Run real Makefile/wrappers against deterministic mock external executables.
No network, package installs, real Stow or actual HOME mutation. CI additionally
runs the unmocked integration scenario on each supported OS.
"""
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def executable(path, body):
    path.write_text('#!/bin/bash\nset -eu\n' + body + '\n')
    path.chmod(0o755)


with tempfile.TemporaryDirectory(prefix='bootstrap-contract-') as temp:
    # macOS TMPDIR may pass through /var -> /private/var.
    base = Path(temp).resolve()
    repo, home, bin_dir = base / 'repo', base / 'home', base / 'bin'
    repo.mkdir(); home.mkdir(); bin_dir.mkdir()
    shutil.copy(ROOT / 'Makefile', repo)
    shutil.copytree(ROOT / 'scripts', repo / 'scripts')
    shutil.copytree(ROOT / 'pkg', repo / 'pkg')
    shutil.copytree(ROOT / 'fcitx5', repo / 'fcitx5')
    rule = home / '.config/libskk/rules/StickyShift/metadata.json'
    rule.parent.mkdir(parents=True)
    rule.write_text('{}\n')
    (home / '.config/mise').mkdir(parents=True)
    (home / '.config/mise/config.toml').write_text('[tools]\n')
    (home / '.local/bin').mkdir(parents=True)
    mise = home / '.local/bin/mise'
    log = base / 'log'
    executable(bin_dir / 'id', 'echo "${FAKE_UID:-1000}"')
    executable(bin_dir / 'pgrep', 'exit 1')
    executable(bin_dir / 'sudo', 'printf "sudo %s\\n" "$*" >> "$LOG"; [[ ${FAIL_PKG:-0} == 0 ]]')
    executable(bin_dir / 'pacman', '''[[ $1 == -Q && $2 == -- ]]
[[ -f "$HOME/.mock-aur/$3" ]]''')
    executable(bin_dir / 'paru', '''if [[ $1 == --version ]]; then exit 0; fi
printf 'paru %s\\n' "$*" >> "$LOG"
[[ ${FAIL_AUR:-0} == 0 ]] || exit 1
while [[ $1 != -- ]]; do shift; done
shift
mkdir -p "$HOME/.mock-aur"
for pkg in "$@"; do touch "$HOME/.mock-aur/$pkg"; done''')
    executable(bin_dir / 'brew', 'printf "brew HOME=%s %s\\n" "$HOME" "$*" >> "$LOG"; [[ ${FAIL_PKG:-0} == 0 ]]')
    executable(bin_dir / 'stow', '''printf 'stow %s\\n' "$*" >> "$LOG"
[[ ${FAIL_STOW:-0} == 0 ]]''')
    executable(bin_dir / 'zsh', 'printf "zsh %s\\n" "$*" >> "$LOG"')
    executable(bin_dir / 'curl', '''printf 'curl %s\\n' "$*" >> "$LOG"
[[ ${FAIL_CURL:-0} == 0 ]] || exit 1
while [[ $# -gt 0 ]]; do
  if [[ $1 == -o ]]; then output=$2; shift 2; else shift; fi
done
cat > "$output" <<'INSTALL'
#!/bin/sh
set -eu
cat > "$MISE_INSTALL_PATH" <<'MISE'
#!/bin/sh
printf 'mise %s\\n' "$*" >> "$LOG"
[ "${FAIL_MISE:-}" != "${1:-}" ]
MISE
chmod +x "$MISE_INSTALL_PATH"
INSTALL''')
    # Stub only the environment checker; real check logic is exercised in CI.
    executable(repo / 'scripts/check.sh', 'printf "check %s\\n" "$*" >> "$LOG"')
    env = os.environ.copy()
    for key in ('MAKEFLAGS','MFLAGS','MAKEOVERRIDES','ZDOTDIR','VIRTUAL_ENV','MISE_VERSION','DOTFILES_CI_BREW_HOME'):
        env.pop(key, None)
    env.update(HOME=str(home), XDG_CONFIG_HOME=str(home / '.config'),
               XDG_STATE_HOME=str(home / '.local/state'),
               PATH=f'{bin_dir}:{os.environ["PATH"]}', CI='true', LOG=str(log))

    def run(target, os_name='Linux', distro='arch', profile='default', fail=False, extra=(), **overrides):
        log.write_text('')
        cmd = ['make','--no-print-directory','-j8',target,
               f'UNAME_S={os_name}',f'DISTRO={distro}',f'PROFILE={profile}',
               f'HOME={home}',f'MISE={mise}',f'PATH={bin_dir}:{home}/.local/bin:/usr/bin:/bin:/usr/sbin:/sbin',*extra]
        result = subprocess.run(cmd, cwd=repo, env=env | overrides, text=True, capture_output=True)
        if (result.returncode == 0) == fail:
            raise AssertionError(f'{cmd}: unexpected result {result.returncode}\n{result.stdout}\n{result.stderr}\n{log.read_text()}')
        return log.read_text().splitlines(), result.stdout + result.stderr

    def ordered(lines, *tokens):
        pos = 0
        for token in tokens:
            while pos < len(lines) and token not in lines[pos]: pos += 1
            assert pos < len(lines), f'Missing {token!r}: {lines}'
            pos += 1

    lines, _ = run('bootstrap', DOTFILES_CI_ISOLATED='1')
    ordered(lines, 'sudo pacman -Syu --needed --noconfirm',
            'paru -S --aur --needed --noconfirm --skipreview -- i3lock-color rofi-greenclip', '--simulate --stow',
            '--simulate --stow', '--stow', 'curl ', 'mise --version', 'mise install',
            'mise run common', 'mise reshim', 'zsh ', 'check arch')
    assert mise.is_file()
    assert ' ghostty ' in lines[0] and ' yazi ' in lines[0] and ' fd ' in lines[0]
    assert any(' --stow ' in x and ' ghostty ' in x and ' yazi ' in x and ' codex ' in x for x in lines)
    assert not any('gyazo' in x or 'google-chrome' in x for x in lines)
    print('[PASS] Arch bootstrap: actual Make recipes are sequential with -j8')
    fcitx_profile = home / '.config/fcitx5/profile'
    assert fcitx_profile.read_bytes() == (repo / 'fcitx5/templates/profile').read_bytes()
    fcitx_profile.write_text('local setting\n')
    lines, _ = run('update')
    assert fcitx_profile.read_text() == 'local setting\n'
    print('[PASS] Arch bootstrap initializes SKK; update preserves local settings')
    ordered(lines, '--simulate --restow', 'sudo pacman', '--simulate --restow', '--restow',
            'curl ', 'mise install', 'mise run common', 'zsh ', 'mise upgrade --no-prune',
            'mise run common', 'mise reshim', 'check arch')
    assert mise.with_name('mise.bak').is_file()
    assert not any(x.startswith('paru ') for x in lines), lines
    print('[PASS] Arch update: preflight, restow, staged mise replacement, upgrade, check')
    lines, _ = run('update', fail=True, FAIL_STOW='1')
    assert len(lines) == 1 and '--simulate --restow' in lines[0]
    print('[PASS] Conflict stops update before package/runtime changes')
    lines, _ = run('bootstrap', fail=True, FAIL_PKG='1')
    assert len(lines) == 1 and lines[0].startswith('sudo pacman')
    print('[PASS] Package failure stops bootstrap before links')
    # Missing required packages must fail before linking if paru fails.
    (home / '.mock-aur/i3lock-color').unlink()
    lines, _ = run('bootstrap', fail=True, FAIL_AUR='1', DOTFILES_CI_ISOLATED='1')
    assert len(lines) == 2 and lines[1].startswith('paru '), lines
    lines, _ = run('install', DOTFILES_CI_ISOLATED='1')
    assert lines[-1].endswith('-- i3lock-color'), lines
    lines, _ = run('upgrade-packages', DOTFILES_CI_ISOLATED='1')
    assert lines[-1].endswith('-- i3lock-color rofi-greenclip'), lines
    lines, _ = run('install-optional', DOTFILES_CI_ISOLATED='1')
    assert lines[-1].endswith('-- gyazo google-chrome'), lines
    lines, _ = run('upgrade-packages', DOTFILES_CI_ISOLATED='1')
    assert lines[-1].endswith('-- i3lock-color rofi-greenclip gyazo google-chrome'), lines
    lines, _ = run('install-optional', os_name='Darwin', distro='unknown', fail=True)
    assert not lines
    print('[PASS] AUR failure, idempotence, explicit optional install, managed upgrades and platform guard')
    lines, _ = run('bootstrap', fail=True, FAIL_MISE='install')
    assert any('mise install' in x for x in lines) and not any('mise run common' in x or 'check arch' in x for x in lines)
    print('[PASS] Runtime install failure stops subsequent tasks and check')
    original = mise.read_bytes()
    lines, _ = run('mise-update', fail=True, FAIL_CURL='1')
    assert mise.read_bytes() == original and not list(mise.parent.glob('.mise-install.*'))
    print('[PASS] Failed mise download preserves executable and cleans staging directory')
    lines, _ = run('bootstrap', os_name='Darwin', distro='unknown')
    ordered(lines, 'brew HOME=', '--simulate --stow', 'mise install', 'check macos')
    # The two brew strings are on the same line; validate flags separately.
    assert 'bundle install' in lines[0] and '--no-upgrade' in lines[0] and 'yabai skhd sketchybar' in '\n'.join(lines)
    assert 'brew "yazi"' in (repo / 'pkg/Brewfile').read_text()
    assert 'i3 polybar' not in '\n'.join(lines)
    assert any(' --stow ' in x and ' ghostty ' in x and ' yazi ' in x and ' codex ' in x for x in lines)
    assert fcitx_profile.read_text() == 'local setting\n'
    run('apply-fcitx5', os_name='Darwin', distro='unknown', fail=True)
    run('status-fcitx5', os_name='Darwin', distro='unknown', fail=True)
    print('[PASS] macOS bootstrap selects Brewfile and macOS Stow groups')
    lines, _ = run('upgrade-packages', os_name='Darwin', distro='unknown')
    assert len(lines) == 1 and 'bundle install' in lines[0] and '--no-upgrade' not in lines[0]
    print('[PASS] macOS explicit package upgrade is distinct from bootstrap/update')
    lines, out = run('show', profile='thinkpad')
    assert 'systemd thinkpad' in out
    _, out = run('show', profile='auto', extra=('HOSTNAME=ThinkPad-E14-Gen3',))
    assert 'systemd thinkpad' in out
    run('show', os_name='Darwin', distro='unknown', profile='thinkpad', fail=True)
    run('show', profile='bad-profile', fail=True)
    print('[PASS] Profile auto-detection, explicit selection and invalid profile rejection')
    lines, _ = run('bootstrap', distro='debian', fail=True)
    assert not lines
    lines, _ = run('bootstrap', fail=True, FAKE_UID='0')
    assert not lines
    lines, _ = run('bootstrap', fail=True, XDG_CONFIG_HOME=str(base/'other-config'))
    assert not lines
    print('[PASS] Unsupported OS, root and mismatched XDG paths fail before mutation')
    lines, _ = run('plan')
    assert len(lines) == 1 and '--simulate --stow' in lines[0] and '--no-folding' in lines[0]
    lines, _ = run('relink')
    assert len(lines) == 2 and '--simulate --restow' in lines[0] and '--simulate' not in lines[1]
    lines, _ = run('unlink')
    assert len(lines) == 2 and '--simulate --delete' in lines[0] and '--simulate' not in lines[1]
    print('[PASS] Standalone plan, relink and unlink guard')
    # Exercise package parser without invoking a package manager.
    manifest = base / 'packages.txt'
    manifest.write_text('git # comment\n\n git\npython\n')
    cmd = ['bash','-c', 'source "$1"; read_package_list "$2"', 'test',str(repo/'scripts/lib/common.sh'),str(manifest)]
    result = subprocess.run(cmd, env=env, text=True, capture_output=True, check=True)
    assert result.stdout == 'git\npython\n'
    manifest.write_text('git\ninvalid package\n')
    result = subprocess.run(cmd, env=env, text=True, capture_output=True)
    assert result.returncode != 0 and 'invalid package name' in result.stderr
    print('[PASS] Package manifest comments, deduplication and invalid names')
    print('All mocked bootstrap contract tests passed.')
