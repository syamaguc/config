"""Offline tests. Never use the developer's gh credentials."""

import io
import runpy
import unittest
from contextlib import redirect_stdout
from datetime import datetime, timezone
from pathlib import Path
from unittest.mock import Mock, patch

cli = runpy.run_path(str(Path(__file__).resolve().parents[2] / "bin/bin/github-usage"))
now = datetime(2026, 4, 16, tzinfo=timezone.utc)
private = {"me/a": True, "me/b": True, "me/c": False}


def row(qty=1000, amount=6, name="a", product="Actions", sku="Actions Linux", unit="minutes"):
    return {
        "quantity": qty,
        "grossAmount": amount,
        "netAmount": 0,
        "repositoryName": name,
        "product": product,
        "sku": sku,
        "unitType": unit,
    }


def render(items, local=(), plan="free", date=now):
    with redirect_stdout(io.StringIO()) as out:
        cli["report"](date, "me", plan, items, private, [], local, 10)
    return out.getvalue()


class Tests(unittest.TestCase):
    def test_forecast(self):
        text = render(
            [row(), row(200, 2, "me/B", sku="actions_windows"), row(5000, 30, "c")], ["A", "me/a"]
        )
        self.assertIn("残り約 666 分", text)
        self.assertIn("月末予測   $16.00", text)
        self.assertIn("今から移行後   $10.00", text)
        self.assertIn("5,000.0 分", text)
        self.assertNotIn("me/c", text)
        self.assertLess(text.index("me/a   "), text.index("me/b   "))
        with self.assertRaises(ValueError):
            render([row()], ["c"])

    def test_unknown(self):
        self.assertIn("判定保留", render([row(name="deleted")]))
        self.assertNotIn("枠内見込み", render([row(sku="actions_linux_16_core")]))
        self.assertNotIn("残り約", render([row()], plan=""))
        self.assertNotIn("枠内見込み", render([]))
        self.assertIn("残り約 2,000 分", render([row()], plan="pro"))

    def test_products(self):
        text = render(
            [
                row(q, 0, "", p, s, u)
                for q, p, s, u in [
                    (720, "Packages", "git_lfs_storage", "GB-hours"),
                    (2, "Git LFS", "Git LFS bandwidth", "Gigabytes"),
                    (1, "Packages", "Packages data transfer", "GB"),
                    (10, "Codespaces", "codespaces_compute_d2", "hours"),
                    (2, "Codespaces", "4-core", "hours"),
                    (1, "Actions", "Actions Storage", "GB-months"),
                    (1, "Packages", "Packages Storage", "GB-months"),
                    (5, "Copilot", "AI Credits", "credits"),
                ]
            ]
        )
        for expected in [
            "1.000 GiB月",
            "2.000 GiB",
            "1.000 GB",
            "28.000 core-h",
            "2.000 GB月",
            "5.0000 credits",
        ]:
            self.assertIn(expected, text)
        self.assertNotIn("枠内見込み", text)
        self.assertIn(
            "月末予測   $14.00", render([row(), row(10, 1, "", "sandbox", "sandbox_linux", "seconds")])
        )

    def test_reset(self):
        date = datetime(2027, 1, 1, 8, 59, tzinfo=cli["JST"])
        self.assertIn("2026-12 UTC", render([row()], date=date))
        self.assertIn("24時間", render([row()], date=date.replace(hour=9)))

    @patch("subprocess.run")
    def test_fetch(self, run):
        run.side_effect = [
            Mock(returncode=0, stdout=v)
            for v in ['{"login":"me"}', '{"usageItems":[]}', "me/a\ttrue\nme/c\tfalse\n"]
        ]
        self.assertEqual(cli["fetch"](now), ("me", "", [], {"me/a": True, "me/c": False}, []))
        self.assertIn("users/me/settings/billing/usage?year=2026&month=4", run.call_args_list[1].args[0])
        self.assertIn("--paginate", run.call_args.args[0])
        for call in run.call_args_list:
            self.assertIn("GET", call.args[0])

    @patch("subprocess.run")
    def test_denied(self, run):
        run.return_value = Mock(returncode=1, stderr="HTTP 403 secret")
        with self.assertRaisesRegex(RuntimeError, "HTTP 403") as ctx:
            cli["api"]("users/me/settings/billing/usage")
        self.assertNotIn("secret", str(ctx.exception))

    @patch("subprocess.run")
    def test_diagnostics(self, run):
        run.side_effect = [
            Mock(returncode=1, stderr="HTTP 403"),
            Mock(returncode=0, stdout="1048576\n2097152\n"),
            Mock(
                returncode=0, stdout='{"resources":{"core":{"reset":0,"limit":5000,"remaining":4000}}}'
            ),
        ]
        with redirect_stdout(io.StringIO()) as out:
            cli["diagnostics"]("me", "a")
        for expected in ["取得不可", "3.0 MiB", "4,000 / 5,000"]:
            self.assertIn(expected, out.getvalue())


if __name__ == "__main__":
    unittest.main()
