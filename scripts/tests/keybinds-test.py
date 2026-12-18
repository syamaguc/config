#!/usr/bin/env python3
"""Offline keybinding regression tests; no real desktop or user settings."""
import contextlib
import io
import json
from pathlib import Path
import runpy
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
kb = runpy.run_path(str(ROOT / 'bin/bin/keybinds'))


def rule(src, target, modifiers=('control',), output=('right_command',)):
    return {
        'type': 'basic',
        'from': {'key_code': src, 'modifiers': {'mandatory': list(modifiers), 'optional': ['caps_lock']}},
        'to': [{'key_code': target, 'modifiers': list(output)}],
        'conditions': [{'type': 'frontmost_application_if', 'bundle_identifiers': [r'^org\.mozilla\.firefox$']}],
    }


def profile(selected, *rules):
    return {'selected': selected, 'complex_modifications': {'rules': [{'manipulators': list(rules)}]}}


class FirefoxTests(unittest.TestCase):
    def load(self, *profiles):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'karabiner.json'
            path.write_text(json.dumps({'profiles': list(profiles)}))
            with contextlib.redirect_stderr(io.StringIO()):
                return kb['read_firefox_remaps'](path)

    def test_selected_profile_and_precedence(self):
        actual = self.load(profile(False, rule('c', 'v')), profile(True, rule('c', 'c'), rule('c', 'v')))
        self.assertEqual(actual, {'Ctrl+C': 'Cmd+C'})

    def test_sidebar_and_zoom(self):
        actual = self.load(profile(True, rule('h', 'h', output=('right_command', 'shift')), rule('equal_sign', 'equal_sign')))
        rows = dict((k, a) for k, _, a, _ in kb['firefox_rows'](kb['firefox_defaults'](True), actual, 'fixture'))
        self.assertEqual(rows['Ctrl+H'], 'History sidebar')
        self.assertEqual(rows['Ctrl+='], 'Zoom in')
        self.assertNotIn('Cmd+=', rows)

    def test_unsupported_rules(self):
        extra = rule('a', 'a')
        extra['conditions'].append({'type': 'variable_if', 'name': 'x', 'value': 1})
        optional = rule('b', 'b')
        optional['from']['modifiers']['optional'] = ['any']
        wrong_app = rule('c', 'c')
        wrong_app['conditions'][0]['bundle_identifiers'] = ['Safari']
        self.assertEqual(self.load(profile(True, extra, optional, wrong_app)), {})

    def test_malformed_rule_does_not_discard_valid_rules(self):
        bad = rule('c', 'c')
        bad['conditions'][0]['bundle_identifiers'] = ['[']
        self.assertEqual(self.load(profile(True, bad, rule('v', 'v'))), {'Ctrl+V': 'Cmd+V'})

    def test_no_selected_profile(self):
        self.assertEqual(self.load(profile(False, rule('c', 'c'))), {})

    def test_reference_fallback_and_linux(self):
        for mac, expected in [(True, 'Cmd+C'), (False, 'Ctrl+C')]:
            rows = dict((k, a) for k, _, a, _ in kb['firefox_rows'](kb['firefox_defaults'](mac), {}, 'fixture'))
            self.assertEqual(rows[expected], 'Copy')
            self.assertEqual(rows['Ctrl+Tab'], 'Next/recent tab')

    def test_unknown_target_is_not_invented(self):
        rows = dict((k, a) for k, _, a, _ in kb['firefox_rows'](kb['firefox_defaults'](True), {'Ctrl+G': 'Cmd+G'}, 'fixture'))
        self.assertIn('action unverified', rows['Ctrl+G'])

    def test_quiet_keeps_diagnostics(self):
        g = kb['info'].__globals__
        with contextlib.redirect_stderr(io.StringIO()) as output:
            g['QUIET'] = True
            try:
                kb['info']('hidden')
                kb['note']('visible')
            finally:
                g['QUIET'] = False
        self.assertEqual(output.getvalue(), 'keybinds: visible\n')


class GhosttyTests(unittest.TestCase):
    def test_shared_config_bindings(self):
        from unittest.mock import patch
        path = ROOT / 'ghostty/.config/ghostty/config.ghostty'
        g = kb['ghostty'].__globals__
        with patch.dict(g, {'find': lambda *paths: path, 'rows': [], 'QUIET': True}):
            kb['ghostty']()
            bindings = {key: action for app, key, _, action, _ in g['rows'] if app == 'ghostty'}
            self.assertEqual(bindings['ctrl+shift+c'], 'copy_to_clipboard')
            self.assertEqual(bindings['ctrl+equal'], 'increase_font_size:1')
            self.assertEqual(bindings['ctrl+shift+b'], 'navigate_search:previous')


if __name__ == '__main__':
    unittest.main(verbosity=2)
