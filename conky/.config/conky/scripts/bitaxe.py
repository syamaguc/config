
#!/usr/bin/env python3

import json
import os
import sys
import time
import hashlib
import urllib.request
from pathlib import Path

HOST = sys.argv[1] if len(sys.argv) > 1 else "bitaxe.local"
URL = f"http://{HOST}/api/system/info"

# Tokyo Night
GREEN = "#9ece6a"
BLUE = "#7aa2f7"
RED = "#f7768e"
YELLOW = "#e0af68"
ORANGE = "#ff9e64"
TEXT = "#c0caf5"
MUTED = "#565f89"
CYAN = "#7dcfff"

CACHE_DIR = Path(
    os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")
) / "conky"

KEY = hashlib.sha256(HOST.encode()).hexdigest()[:12]
CACHE = CACHE_DIR / f"bitaxe-{KEY}.json"

TEMP_WARN = 70
TEMP_CRITICAL = 80
RSSI_WARN = -75
SHARE_TIMEOUT = 300
REJECT_WARN = 2.0


def color(text, value):
    return f"${{color {value}}}{text}${{color}}"


def line(label, value, col=TEXT):
    print(f"{label}${{alignr}}{color(value, col)}")


def number(data, key):
    value = data.get(key)
    if isinstance(value, (int, float)):
        return value
    return None


def fmt(value, pattern, unit=""):
    return "N/A" if value is None else f"{value:{pattern}}{unit}"


def format_uptime(seconds):
    if seconds is None:
        return "N/A"

    days, rem = divmod(int(seconds), 86400)
    hours, rem = divmod(rem, 3600)
    minutes = rem // 60

    return f"{days}d {hours}h {minutes}m"


def get_data():
    with urllib.request.urlopen(URL, timeout=3) as response:
        data = json.load(response)
        if not isinstance(data, dict):
            raise ValueError("Invalid API response")
        return data


def share_status(accepted, uptime, difficulty, hashrate, fallback):
    if accepted is None:
        return "UNKNOWN", MUTED

    now = time.time()

    try:
        previous = json.loads(CACHE.read_text())
    except (OSError, ValueError):
        previous = {}

    last_count = previous.get("accepted", accepted)
    last_uptime = previous.get("uptime")
    last_change = previous.get("last_change", now)
    confirmed = previous.get("confirmed", False)

    restarted = (
        uptime is not None
        and last_uptime is not None
        and uptime < last_uptime
    )

    pool_changed = previous.get("fallback") != fallback

    if not previous or restarted or pool_changed or accepted < last_count:
        last_change = now
        confirmed = False
    elif accepted > last_count:
        last_change = now
        confirmed = True

    CACHE_DIR.mkdir(parents=True, exist_ok=True)

    CACHE.write_text(json.dumps({
        "accepted": accepted,
        "uptime": uptime,
        "fallback": fallback,
        "last_change": last_change,
        "confirmed": confirmed,
    }))

    timeout = SHARE_TIMEOUT

    # Share DifficultyとHashrateに応じて猶予を調整
    if difficulty and hashrate and hashrate > 0:
        expected = difficulty * 2**32 / (hashrate * 1e9)
        timeout = max(timeout, expected * 10)

    if now - last_change >= timeout:
        return "STALE", RED

    if not confirmed:
        return "CHECKING", YELLOW

    return "ACTIVE", GREEN


def main():
    try:
        data = get_data()
    except (OSError, ValueError):
        line(
            color("₿ BITAXE", ORANGE),
            "● OFFLINE",
            RED,
        )
        print(color("Connection lost", RED))
        return

    hashrate = number(data, "hashRate")
    temp = number(data, "temp")
    accepted = number(data, "sharesAccepted")
    rejected = number(data, "sharesRejected")
    uptime = number(data, "uptimeSeconds")
    difficulty = number(data, "poolDifficulty")
    fallback = number(data, "isUsingFallbackStratum")
    rssi = number(data, "wifiRSSI")
    overheat = number(data, "overheat_mode")

    warnings = []

    try:
        activity, _ = share_status(
            accepted,
            uptime,
            difficulty,
            hashrate,
            fallback,
        )
    except OSError:
        activity = "UNKNOWN"

    if hashrate is None:
        warnings.append("Hashrate unknown")
    elif hashrate <= 0:
        warnings.append("No hashrate")

    if overheat or (temp is not None and temp >= TEMP_WARN):
        warnings.append("High temperature")

    if activity == "STALE":
        warnings.append("No new shares")

    if fallback == 1:
        warnings.append("Fallback pool")

    if rssi is not None and rssi <= RSSI_WARN:
        warnings.append("Weak Wi-Fi")

    if accepted is not None and rejected is not None:
        total = accepted + rejected
        if total and rejected / total * 100 >= REJECT_WARN:
            warnings.append("High reject rate")

    if warnings:
        status = "● WARNING"
        status_color = YELLOW
    elif activity == "ACTIVE":
        status = "● ONLINE"
        status_color = GREEN
    else:
        status = "● CHECKING"
        status_color = YELLOW

    line(color("₿ BITAXE", ORANGE), status, status_color)

    temp_color = TEXT

    if temp is not None:
        if temp >= TEMP_CRITICAL:
            temp_color = RED
        elif temp >= TEMP_WARN:
            temp_color = YELLOW

    line(
        color(fmt(hashrate, ".0f", " GH/s"), TEXT),
        fmt(temp, ".0f", "°C"),
        temp_color,
    )

    for warning in warnings:
        print(color("! " + warning, RED))

if __name__ == "__main__":
    main()
