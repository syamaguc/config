"""Exercise the real Git index and editor without credentials or network."""
import os
from pathlib import Path
import subprocess as sp
import tempfile
import unittest

GCI = Path(__file__).resolve().parents[2] / "bin/bin/gci"
TITLE = "feat(test): add a sample"


class TestGci(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.repo = self.root / "repo"
        self.repo.mkdir()
        self.env = dict(HOME=tmp.name, PATH=tmp.name + os.pathsep + os.environ["PATH"],
                        GIT_CONFIG_NOSYSTEM="1", GIT_EDITOR=str(self.root / "editor"))
        self.script("editor", """#!/bin/sh
echo opened >> "$HOME/opened"
cp "$1" "$HOME/draft"
if ! grep -q '^feat(test)' "$1"; then echo manual > "$1"; fi
""")
        self.script("codex", """#!/bin/sh
echo "$1" >> "$HOME/calls"
if [ "$1" = login ]; then cat "$HOME/status" >&2; exit; fi
pwd > "$HOME/location"
printf '%s\n' "$@" > "$HOME/args"
cat > "$HOME/input"
if [ -f "$HOME/change" ]; then git -C "$HOME/repo" add other; fi
while [ "$#" -gt 1 ]; do
    if [ "$1" = --output-last-message ]; then cp "$HOME/output" "$2"; exit; fi
    shift
done
exit 1
""")
        self.write("status", "Logged in using ChatGPT\n")
        self.write("output", TITLE)
        self.git("init", "-q")
        self.git("config", "user.name", "Test")
        self.git("config", "user.email", "test@example.org")

    def script(self, name, body):
        self.write(name, body)
        (self.root / name).chmod(0o755)

    def write(self, name, body):
        (self.root / name).write_text(body)

    def git(self, *args):
        return sp.check_output(["git", *args], cwd=self.repo, env=self.env, text=True).strip()

    def stage(self, name="sample", value="staged"):
        (self.repo / name).write_text(value)
        self.git("add", "--", name)

    def gci(self, *args, ok=True, cwd=None):
        result = sp.run([str(GCI), *args], env=self.env, cwd=cwd or self.repo,
                        capture_output=True, text=True)
        self.assertEqual(result.returncode, 0 if ok else 1, result.stderr)
        return result.stdout.strip()

    def test_preview(self):
        self.gci(ok=False)
        self.assertFalse((self.root / "calls").exists())
        self.stage("sample file")
        self.write("repo/sample file", "unstaged")
        self.stage("uv.lock", "unwanted")
        self.stage("a.ipynb", "private notebook")
        self.stage("binary", "binary\0blob")
        sub = self.repo / "dir"
        sub.mkdir()
        self.assertEqual(self.gci("-p", cwd=sub), TITLE)
        data = (self.root / "input").read_text()
        self.assertIn("+staged", data)
        for item in ("unstaged", "unwanted", "private notebook", "binary"):
            self.assertNotIn(item, data)
        self.assertFalse((self.root / "opened").exists())
        self.assertNotEqual((self.root / "location").read_text().strip(), str(self.repo))
        args = (self.root / "args").read_text()
        for flag in ("read-only", "gpt-6-luna", 'forced_login_method="chatgpt"',
                     "--ignore-user-config", "--ephemeral", 'model_reasoning_effort="low"'):
            self.assertIn(flag, args)

    def test_editor(self):
        self.stage()
        self.gci()
        self.assertIn(TITLE, (self.root / "draft").read_text())
        self.assertEqual(self.git("log", "-1", "--format=%s"), TITLE)
        self.assertEqual((self.root / "calls").read_text(), "login\nexec\n")

    def test_auth(self):
        self.stage()
        for var in ("OPENAI_API_KEY", "CODEX_API_KEY", "CODEX_ACCESS_TOKEN"):
            self.env[var] = "fake"
            self.gci("-p", ok=False)
            del self.env[var]
        self.assertFalse((self.root / "calls").exists())
        for status in ("API key configured", "unknown"):
            self.write("status", status)
            self.gci("-p", ok=False)
        self.assertEqual((self.root / "calls").read_text(), "login\nlogin\n")
        self.assertFalse((self.root / "opened").exists())

    def test_manual(self):
        self.stage()
        (self.root / "output").unlink()
        self.gci()
        self.assertEqual(self.git("log", "-1", "--format=%s"), "manual")
        self.assertEqual((self.root / "calls").read_text(), "login\nexec\n")

    def test_private_and_large(self):
        for name, content in ((".env.local", "data"), ("id_rsa", "key"),
                              ("code", "token = 'xxxxxxxxxxxxxxxx'"), ("big", "a" * 25000)):
            self.stage(name, content)
            self.gci("-p", ok=False)
            self.git("rm", "-q", "-f", name)
        self.assertFalse((self.root / "calls").exists())

    def test_invalid_output(self):
        self.stage()
        for output in ("chore", "feat: " + "x" * 73, "fix: bad\x1b[31mtext"):
            self.write("output", output)
            self.gci("-p", ok=False)
        self.assertFalse((self.root / "opened").exists())

    def test_index_change(self):
        self.stage()
        self.write("change", "")
        self.write("repo/other", "new")
        self.gci(ok=False)
        self.assertFalse((self.root / "opened").exists())


if __name__ == "__main__":
    unittest.main()
