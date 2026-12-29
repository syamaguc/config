"""Offline tests for CI tier selection and real Git diff ranges."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "ci"))
from changes import changed_paths, classify, quick_suites  # noqa: E402


class PolicyTests(unittest.TestCase):
    def test_tiers(self):
        cases = [
            ("pull_request", ["README.md", "fcitx5/README.md"], (False, False)),
            ("pull_request", [], (False, False)),
            ("pull_request", ["bin/bin/ide.sh", "README.md"], (True, False)),
            ("pull_request", ["i3/.config/i3/config"], (True, False)),
            ("pull_request", ["nvim/.config/nvim/init.lua"], (True, False)),
            ("pull_request", ["scripts/tests/bootstrap-contract.py"], (True, False)),
            ("pull_request", ["Makefile"], (True, True)),
            ("pull_request", ["pkg/package.aur.txt"], (True, True)),
            ("pull_request", ["mise/.config/mise/config.toml"], (True, True)),
            ("pull_request", ["scripts/stow.sh"], (True, True)),
            ("pull_request", ["scripts/lib/common.sh"], (True, True)),
            ("pull_request", ["scripts/ci/changes.py"], (True, True)),
            ("pull_request", ["fcitx5/manage.py"], (True, True)),
            ("pull_request", ["bin/.stow-local-ignore"], (True, True)),
            ("pull_request", [".github/workflows/bootstrap-test.yml"], (True, True)),
            ("pull_request", None, (True, True)),
            ("push", ["README.md"], (False, False)),
            ("push", ["Makefile"], (True, False)),
            ("push", None, (True, False)),
            ("schedule", [], (True, True)),
            ("workflow_dispatch", [], (True, True)),
        ]
        for event, paths, expected in cases:
            with self.subTest(event=event, paths=paths):
                self.assertEqual(classify(event, paths), expected)

    def test_quick_suites(self):
        for paths, expected in [
            (["AGENTS.md", "codex/.codex/AGENTS.md"], []),
            (["bin/bin/automation-key", "README.md"], ["automation"]),
            (["scripts/tests/automation-key-test.py", "bin/bin/gci"], ["automation", "gci"]),
            (["README.md", "bin/bin/ide.sh"], ["ide"]),
            (["bin/bin/github-usage"], ["github_usage"]),
            (["scripts/tests/github-usage-test.py", "bin/bin/codex-usage"], ["github_usage", "usage"]),
            (["bin/bin/gci", "bin/bin/codex-usage"], ["gci", "usage"]),
            (["ghostty/.config/ghostty/config.ghostty"], ["terminal"]),
            (["alacritty/.config/alacritty/color.toml", "yazi/.config/yazi/theme.toml"], ["terminal"]),
            (["bin/bin/wm-switch"], ["wm"]),
            (["tmux/.tmux.conf", "scripts/tests/ide-smoke.sh"], ["ide"]),
            (["scripts/tests/stow-smoke.sh"], ["stow"]),
            (["bin/bin/gci", "unknown.py"], ["all"]),
            (["bin/bin/ide.sh", "Makefile"], ["all"]),
            (None, ["all"]),
        ]:
            with self.subTest(paths=paths):
                self.assertEqual(quick_suites("pull_request", paths), expected)
        self.assertEqual(quick_suites("workflow_dispatch", []), ["all"])
        self.assertEqual(quick_suites("schedule", []), ["all"])

    def test_git_ranges_and_deletions(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            env = {**os.environ, "GIT_AUTHOR_NAME": "CI", "GIT_AUTHOR_EMAIL": "ci@example.invalid",
                   "GIT_COMMITTER_NAME": "CI", "GIT_COMMITTER_EMAIL": "ci@example.invalid"}

            def git(*args):
                return subprocess.check_output(["git", *args], cwd=root, env=env,
                                               stderr=subprocess.DEVNULL).decode().strip()

            git("init", "-b", "main")
            (root / "pkg").mkdir()
            (root / "pkg" / "packages.txt").write_text("git\n")
            git("add", ".")
            git("commit", "-m", "base")
            base = git("rev-parse", "HEAD")
            git("checkout", "-b", "feature")
            git("mv", "pkg/packages.txt", "packages.txt")
            (root / "README.md").write_text("docs\n")
            git("add", ".")
            git("commit", "-m", "feature")
            head = git("rev-parse", "HEAD")
            git("checkout", "main")
            (root / "main-only.txt").write_text("base branch change\n")
            git("add", ".")
            git("commit", "-m", "advance base")
            main = git("rev-parse", "HEAD")
            pr = changed_paths("pull_request", main, head, cwd=root)
            self.assertEqual(set(pr), {"pkg/packages.txt", "packages.txt", "README.md"})
            self.assertEqual(classify("pull_request", pr), (True, True))
            self.assertEqual(quick_suites("pull_request", pr), ["all"])
            self.assertEqual(set(changed_paths("push", base, main, cwd=root)), {"main-only.txt"})
            self.assertIsNone(changed_paths("pull_request", "missing", head, cwd=root))


if __name__ == "__main__":
    unittest.main()
