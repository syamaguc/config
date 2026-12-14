#!/usr/bin/env python3
"""Offline tests for release validation and local replacement/rollback."""
import hashlib
import importlib.util
from pathlib import Path
import tempfile
import json
import plistlib
import sys
from unittest.mock import patch
import unittest

sys.dont_write_bytecode = True
root = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('installer', root / 'scripts/alacritty-install.py')
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)


class InstallerTests(unittest.TestCase):
    def test_release(self):
        url = m.RELEASE + 'v0.17.0/Alacritty-v0.17.0.dmg'
        data = dict(tag_name='v0.17.0', draft=False, prerelease=False,
                    assets=[dict(name='Alacritty-v0.17.0.dmg', browser_download_url=url, digest='sha256:'+'a'*64)])
        self.assertEqual(m.release_asset(data), ((0,17,0),url,'a'*64))
        self.assertGreater(m.version('0.17.10'), m.version('0.17.2'))
        for key, value in [('digest', None), ('browser_download_url', 'https://example.com/app.dmg')]:
            with patch.dict(data['assets'][0], {key:value}):
                with self.assertRaises(ValueError): m.release_asset(data)
        with patch.dict(data, prerelease=True):
            with self.assertRaises(ValueError): m.release_asset(data)

    def test_checksum(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / 'test.dmg'
            path.write_bytes(b'test')
            m.verify(path, hashlib.sha256(b'test').hexdigest())
            with self.assertRaises(ValueError): m.verify(path, 'a'*64)

    def test_replace_and_rollback(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            app = root / 'Alacritty.app'
            stage = root / 'stage'
            app.mkdir(); stage.mkdir()
            (app / 'old').touch(); (stage / 'new').touch()
            link = root / 'bin/alacritty'
            with patch.object(m, 'link_cli', side_effect=OSError('mock failure')):
                with self.assertRaises(OSError): m.replace_app(stage, app, link)
            self.assertTrue((app/'old').exists())
            self.assertTrue((stage/'new').exists())
            backup = m.replace_app(stage, app, link)
            self.assertTrue((backup/'old').exists())
            self.assertTrue((app/'new').exists())
            self.assertEqual(link.readlink(), m.executable(app))
            m.link_cli(link, m.executable(app))

    def test_bundle_identity(self):
        with tempfile.TemporaryDirectory() as temp:
            app = Path(temp) / 'Alacritty.app'
            exe = m.executable(app)
            exe.parent.mkdir(parents=True)
            exe.touch(); exe.chmod(0o755)
            info = app / 'Contents/Info.plist'
            data = dict(CFBundleIdentifier='org.alacritty', CFBundleExecutable='alacritty', CFBundleShortVersionString='0.17.0')
            info.write_bytes(plistlib.dumps(data))
            self.assertEqual(m.app_version(app), (0,17,0))
            data['CFBundleIdentifier'] = 'other.app'
            info.write_bytes(plistlib.dumps(data))
            with self.assertRaises(ValueError): m.app_version(app)

    def test_install_noop_and_no_downgrade(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            app = root/'Alacritty.app'
            app.mkdir()
            def metadata(url, target):
                self.assertEqual(url, m.API)
                target.write_text(json.dumps(dict(tag_name='v0.17.0', draft=False, prerelease=False,
                    assets=[dict(name='Alacritty-v0.17.0.dmg', browser_download_url=m.RELEASE+'v0.17.0/Alacritty-v0.17.0.dmg', digest='sha256:'+'a'*64)])))
            with patch.object(m.platform, 'system', return_value='Darwin'), patch.object(m.platform, 'machine', return_value='arm64'), patch.object(m.os, 'getuid', return_value=1000), patch.dict(m.os.environ, {'CI':'false'}), patch.object(m.Path, 'home', return_value=root), patch.object(m, 'ensure_not_brew_managed'), patch.object(m, 'choose_app', return_value=app), patch.object(m, 'app_version', return_value=(0,18,0)), patch.object(m, 'download', side_effect=metadata) as download, patch.object(m, 'link_cli') as link, patch.object(m, 'ensure_stopped') as stopped:
                with patch.object(sys, 'argv', ['installer','install']): m.main()
                download.assert_not_called()
                with patch.object(sys, 'argv', ['installer','upgrade']): m.main()
                download.assert_called_once()
                stopped.assert_not_called()
                self.assertEqual(link.call_count, 2)
                self.assertFalse((root/'.alacritty-dotfiles.lock').exists())

    def test_collision(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            link = path / 'alacritty'
            link.write_text('keep')
            with self.assertRaises(ValueError): m.link_cli(link, path/'target')
            self.assertEqual(link.read_text(), 'keep')
            home = path/'home'; system = path/'system'
            (home/'Applications/Alacritty.app').mkdir(parents=True)
            (system/'Alacritty.app').mkdir(parents=True)
            with self.assertRaises(ValueError): m.choose_app(home, system)

if __name__ == '__main__':
    unittest.main()
