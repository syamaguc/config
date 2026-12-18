"""Offline protocol and prediction checks for codex-usage."""
import os
from pathlib import Path
import runpy
import subprocess
import tempfile
import unittest

CMD = Path(__file__).resolve().parents[2] / "bin/bin/codex-usage"
usage = runpy.run_path(str(CMD))


class UsageTest(unittest.TestCase):
    def test_forecast(self):
        forecast = usage["forecast"]
        self.assertIn("足りる", forecast(30, 18000, 9000, [], 10000))
        self.assertIn("不足", forecast(70, 18000, 9000, [], 10000))
        self.assertIn("保留", forecast(3, 18000, 17900, [], 10000))
        self.assertIn("上限に到達", forecast(100, 18000, 100, [], 10000))
        self.assertIn("更新待ち", forecast(99, 18000, -1, [], 10000))
        # Low full-window average, high recent burn.
        self.assertIn("不足", forecast(40, 604800, 259200, [[13600, 5]], 100000))
        self.assertEqual(usage["duration"](90001), "1日 1時間 1分")

    def test_protocol(self):
        with tempfile.TemporaryDirectory() as home:
            fake = Path(home) / "codex"
            fake.write_text("""#!/usr/bin/env python3
import json, sys, datetime, time, os
assert sys.argv[1:] == ["app-server", "--listen", "stdio://"]
def read(name):
    req = json.loads(input())
    assert req['method'] == name
    return req.get('id')
def answer(name, result):
    print(json.dumps(dict(id=read(name), result=result)), flush=True)
answer("initialize", {})
read("initialized")
answer("account/read", dict(account=dict(type="chatgpt", email="private@example.com", planType="plus")))
now = int(time.time())
answer("account/rateLimits/read", dict(rateLimitsByLimitId={"codex":dict(
    primary=dict(usedPercent=25, windowDurationMins=300, resetsAt=now+7200),
    secondary=dict(usedPercent=70, windowDurationMins=10080, resetsAt=now+300000))}))
print(json.dumps(dict(method="notification")))
today = datetime.datetime.fromtimestamp(now, datetime.timezone(datetime.timedelta(hours=9))).date()
if os.getenv("MISSING"):
    print(json.dumps(dict(id=read("account/usage/read"), error=dict(code=-32601))), flush=True)
else:
    answer("account/usage/read", dict(dailyUsageBuckets=[
        dict(startDate=str(today), tokens=12345), dict(startDate=str(today-datetime.timedelta(days=1)), tokens=0)]))
""")
            fake.chmod(0o755)
            env = dict(HOME=home, PATH=home + os.pathsep + os.environ["PATH"])
            result = subprocess.check_output([CMD], text=True, env=env)
            for part in ("使用 25%", "残り 30%", "週間枠", "JST", "今日  12,345",
                         "昨日  0", "一昨日  未取得", "足りる", "不足見込み"):
                self.assertIn(part, result)
            cache, = (Path(home) / ".cache/codex-usage").glob("*.json")
            self.assertNotIn("private@example.com", result + cache.read_text())
            env["MISSING"] = "yes"
            partial = subprocess.check_output([CMD], text=True, env=env)
            self.assertIn("今日  未取得", partial)
            self.assertIn("使用 25%", partial)


if __name__ == "__main__":
    unittest.main()
