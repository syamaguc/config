import importlib.util
from pathlib import Path
import tempfile
import sys
import subprocess
import unittest
from unittest.mock import patch

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location("fcitx", ROOT / "fcitx5/manage.py")
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)


# macOS TMPDIR can be under /var -> /private/var. Resolve the trusted
# temporary directory before constructing targets; never resolve target links.
class TestFcitx(unittest.TestCase):
    def test_apply_backup_idempotent_and_dictionary(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d).resolve() / "config"
            root.mkdir()
            (root / "config").write_text("old")
            (root / "user.dict").write_text("private")
            self.assertEqual(len(m.changes(root)), 4)
            self.assertEqual((root / "config").read_text(), "old")
            b = m.apply(root, Path(d).resolve() / "state")
            self.assertEqual((b / "config").read_text(), "old")
            self.assertIn("profile", (b / "absent.txt").read_text())
            self.assertEqual((root / "user.dict").read_text(), "private")
            self.assertEqual(m.changes(root), [])
            self.assertIsNone(m.apply(root, Path(d).resolve() / "state"))

    def test_symlink_refused(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d).resolve() / "config"
            root.mkdir()
            external = Path(d).resolve() / "external"
            external.write_text("keep")
            (root / "profile").symlink_to(external)
            with self.assertRaises(ValueError):
                m.changes(root)
            self.assertEqual(external.read_text(), "keep")

    def test_symlink_parent_refused(self):
        with tempfile.TemporaryDirectory() as d:
            base = Path(d).resolve()
            root = base / 'config'
            root.mkdir()
            external = base / 'external'
            external.mkdir()
            (root / 'conf').symlink_to(external, target_is_directory=True)
            with self.assertRaisesRegex(ValueError, 'Refusing symlink: .*conf'):
                m.changes(root)
            self.assertEqual(list(external.iterdir()), [])

    def test_comment_and_ui_defaults_are_ignored(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d).resolve() / 'config'
            m.apply(root, Path(d).resolve() / 'state')
            ui = root / 'conf/classicui.conf'
            ui.write_text('# Comment\n' + ui.read_text() + 'Theme=default-dark\n')
            profile = root / 'profile'
            profile.write_text(profile.read_text().replace('Name=skk\n', 'Name=skk\nLayout=\n'))
            self.assertEqual(m.changes(root), [])
            self.assertIsNone(m.apply(root, Path(d).resolve() / 'state'))
            self.assertIn('Theme=default-dark', ui.read_text())

    def test_bootstrap_preserves_partial_existing_config(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d).resolve() / 'config'
            root.mkdir()
            (root / 'profile').write_text('existing')
            state = Path(d).resolve() / 'state'
            self.assertIsNone(m.apply(root, state, initial=True))
            self.assertEqual((root / 'profile').read_text(), 'existing')
            self.assertFalse((root / 'config').exists())
            self.assertFalse(state.exists())

    def test_running_daemon_guard(self):
        for rc in (0, 2):
            with patch.object(m.subprocess, 'run', return_value=subprocess.CompletedProcess([], rc)):
                with self.assertRaises(RuntimeError):
                    m.stopped()
        with patch.object(m.subprocess, 'run', return_value=subprocess.CompletedProcess([], 1)):
            m.stopped()

    def test_dictionary_list_and_fresh_init(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d).resolve() / 'config'
            (root / 'conf').mkdir(parents=True)
            dictionary = root / 'conf/skk-dictionary_list'
            dictionary.write_text('custom dictionary')
            m.apply(root, Path(d).resolve() / 'state', initial=True)
            self.assertEqual(dictionary.read_text(), 'custom dictionary')
            self.assertEqual(m.changes(root), [])

    def test_rollback(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d).resolve() / "config"
            root.mkdir()
            (root / "config").write_text("original")
            original = m.atomic_write
            def fail(dst, data):
                if dst.name == "profile":
                    raise OSError("simulated failure")
                return original(dst, data)
            with patch.object(m, "atomic_write", side_effect=fail):
                with self.assertRaises(OSError):
                    m.apply(root, Path(d).resolve() / "state")
            self.assertEqual((root / "config").read_text(), "original")
            self.assertFalse((root / "profile").exists())


if __name__ == "__main__":
    unittest.main()
