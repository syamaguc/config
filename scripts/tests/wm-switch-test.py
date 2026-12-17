#!/usr/bin/env python3
"""Offline WM login/transition regression; no real launchctl or desktop."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import sys
import tomllib
import plistlib

ROOT = Path(__file__).resolve().parents[2]
MOCK = r'''#!/usr/bin/env python3
import os, sys, json
from pathlib import Path
name = Path(sys.argv[0]).name
a = sys.argv[1:]
p = Path(os.environ['MOCK_STATE'])
s = json.loads(p.read_text())
apps, jobs = s['apps'], s['jobs']
base = Path(os.environ['HOME']) / 'Library/LaunchAgents'
def save(): p.write_text(json.dumps(s))
def start(app):
    if app not in apps: apps.append(app)
def stop(app):
    if app in apps: apps.remove(app)
def unreg(job):
    if job in jobs: jobs.remove(job)
    if 'yabai' in job: stop('yabai')
    if 'skhd' in job: stop('skhd')
if name == 'uname': print('Darwin')
elif name == 'pgrep': sys.exit(0 if a[-1] in apps else 1)
elif name == 'launchctl':
    job = a[-1].split('/')[-1].removesuffix('.plist')
    if a[0] == 'print': sys.exit(0 if job in jobs else 1)
    elif a[0] == 'bootout': unreg(job)
    elif a[0] == 'bootstrap':
        if job not in jobs: jobs.append(job)
        start('AeroSpace')
    elif a[0] != 'enable': sys.exit(2)
elif name in ('yabai', 'skhd'):
    job = {'yabai':'com.asmvik.yabai', 'skhd':'com.koekeishiya.skhd'}[name]
    if a == ['--stop-service']: unreg(job)
    elif a == ['--start-service']:
        if 'AeroSpace' in apps: sys.exit(5)
        start(name)
        if job not in jobs: jobs.append(job)
        base.mkdir(parents=True, exist_ok=True)
        (base / (job + '.plist')).touch()
    elif a == ['-m','query','--spaces']: sys.exit(0 if name in apps else 1)
    else: sys.exit(2)
elif name == 'brew':
    if a[:2] != ['services','stop']: sys.exit(2)
    job = 'homebrew.mxcl.' + a[-1]
    unreg(job)
    (base / (job + '.plist')).unlink(missing_ok=True)
elif name == 'open':
    if any(x in apps for x in ('yabai','skhd')): sys.exit(5)
    start('AeroSpace')
elif name == 'osascript': stop('AeroSpace')
elif name == 'aerospace':
    if 'AeroSpace' not in apps: sys.exit(1)
    if a == ['config','--config-path']: print(os.environ['MOCK_CONFIG'])
    elif a == ['list-workspaces','--focused']: print('1')
    elif a != ['reload-config']: sys.exit(2)
elif name in ('plutil','sketchybar','sleep'): pass
else: sys.exit(2)
save()
'''


@unittest.skipUnless(sys.platform.startswith('linux'), 'mock PATH is isolated on Linux CI')
class SwitchTests(unittest.TestCase):
    def setUp(self):
        import json
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        p = Path(self.tmp.name)
        self.home = p / 'home'
        self.agents = self.home / 'Library/LaunchAgents'
        self.agents.mkdir(parents=True)
        self.config = self.home / '.config/aerospace/aerospace.toml'
        self.config.parent.mkdir(parents=True)
        self.config.write_text('start-at-login = false\n')
        self.state = p / 'state.json'
        self.state.write_text(json.dumps({'apps': ['AeroSpace'], 'jobs': []}))
        bindir = p / 'bin'
        bindir.mkdir()
        mock = bindir / 'mock'
        mock.write_text(MOCK)
        mock.chmod(0o755)
        for name in ('uname','pgrep','launchctl','yabai','skhd','brew','open','osascript','aerospace','plutil','sketchybar','sleep'):
            (bindir / name).symlink_to(mock)
        self.env = dict(os.environ, HOME=str(self.home), XDG_CONFIG_HOME=str(self.home/'.config'), XDG_STATE_HOME=str(self.home/'.local/state'), MOCK_STATE=str(self.state), MOCK_CONFIG=str(self.config), PATH=f'{bindir}:{os.environ["PATH"]}')

    def switch(self, target, success=True):
        r = subprocess.run(['bash', str(ROOT/'bin/bin/wm-switch'), target], env=self.env, capture_output=True, text=True)
        self.assertEqual(r.returncode == 0, success, r.stdout + r.stderr)
        return r.stdout

    def snapshot(self):
        import json
        return json.loads(self.state.read_text())

    def test_roundtrip_and_login_registration(self):
        self.switch('aerospace')
        agent = self.agents / 'local.dotfiles.aerospace.plist'
        self.assertTrue(agent.exists())
        plist = plistlib.loads(agent.read_bytes())
        self.assertTrue(plist['RunAtLoad'])
        self.assertEqual(plist['ProgramArguments'], ['/usr/bin/open','-a','AeroSpace'])
        self.assertEqual(self.snapshot()['apps'], ['AeroSpace'])
        self.switch('yabai')
        self.assertFalse(agent.exists())
        self.assertEqual(set(self.snapshot()['apps']), {'yabai','skhd'})
        self.assertEqual(set(self.snapshot()['jobs']), {'com.asmvik.yabai','com.koekeishiya.skhd'})
        self.switch('yabai')
        self.switch('aerospace')
        self.assertEqual(self.snapshot()['apps'], ['AeroSpace'])
        self.assertEqual(self.snapshot()['jobs'], ['local.dotfiles.aerospace'])
        self.assertEqual([p.name for p in self.agents.glob('*.plist')], [agent.name])
        self.assertIn('local.dotfiles.aerospace', self.switch('status'))
        self.assertEqual(self.config.read_text(), 'start-at-login = false\n')

    def test_refuse_native_autostart(self):
        self.config.write_text('start-at-login = true\n')
        before = self.snapshot()
        self.switch('yabai', success=False)
        self.assertEqual(self.snapshot(), before)
        self.switch('aerospace', success=False)
        self.assertEqual(self.snapshot(), before)

    def test_homebrew_legacy_services(self):
        import json
        self.state.write_text(json.dumps({'apps':['yabai','skhd'], 'jobs':['homebrew.mxcl.yabai','homebrew.mxcl.skhd']}))
        for name in ('yabai','skhd'):
            (self.agents / f'homebrew.mxcl.{name}.plist').touch()
        self.switch('aerospace')
        self.assertEqual(self.snapshot()['apps'], ['AeroSpace'])
        self.assertEqual(self.snapshot()['jobs'], ['local.dotfiles.aerospace'])


class ConfigTests(unittest.TestCase):
    def test_bindings_and_floating_rules(self):
        with (ROOT/'aerospace/.config/aerospace/aerospace.toml').open('rb') as f:
            config = tomllib.load(f)
        self.assertFalse(config['start-at-login'])
        keys = config['mode']['main']['binding']
        self.assertEqual(keys['cmd-shift-p'], 'exec-and-forget open -a Gyazo')
        self.assertEqual(keys['cmd-r'], 'mode resize')
        self.assertEqual(keys['cmd-esc'], 'fullscreen --no-outer-gaps')
        self.assertEqual(config['mode']['layout']['binding']['t'][0], 'layout h_accordion')
        for n in range(1,10):
            self.assertEqual(keys[f'cmd-{n}'], f'workspace {n}')
            self.assertEqual(keys[f'cmd-shift-{n}'], f'move-node-to-workspace --focus-follows-window {n}')
        rules = {r['if']['app-id']:r['run'] for r in config['on-window-detected']}
        self.assertEqual(rules['com.apple.finder'], 'layout floating')
        self.assertEqual(rules['org.deskflow.deskflow'], ['layout floating','move-node-to-workspace 9'])


if __name__ == '__main__':
    unittest.main(verbosity=2)
