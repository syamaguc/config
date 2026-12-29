"""Choose CI tiers without skipping the workflow/required check itself."""
import json
import os
from pathlib import Path
import subprocess


def changed_paths(event, base, head, cwd=None):
    """Compare the full PR diff or push range, including removed/renamed paths."""
    if not base or not head:
        return None
    rev = [f"{base}...{head}"] if event == "pull_request" else [base, head]
    try:
        data = subprocess.check_output(
            ["git", "diff", "--no-renames", "--name-only", "-z", *rev, "--"],
            cwd=cwd,
            stderr=subprocess.DEVNULL,
        )
    except subprocess.CalledProcessError:
        # Missing history (e.g. a forced push) must not silently skip checks.
        return None
    return [os.fsdecode(path) for path in data.split(b"\0") if path]


def is_critical(path):
    # Package manifests (including .txt), toolchain, setup/update logic and CI.
    if path in {"Makefile", "fcitx5/manage.py", ".gitmodules"}:
        return True
    if path.rsplit("/", 1)[-1] in {".stow-local-ignore", ".stow-global-ignore"}:
        return True
    if path.startswith(("pkg/", "mise/", ".github/")):
        return True
    return path.startswith("scripts/") and not path.startswith("scripts/tests/")


def classify(event, paths):
    """Return (quick, full); full implies quick."""
    if event in {"schedule", "workflow_dispatch"}:
        return True, True
    if event not in {"pull_request", "push"} or paths is None:
        return True, event != "push"
    code = [p for p in paths if not p.lower().endswith(".md")]
    quick = bool(code)
    # PRs validate critical changes before merge. Do not repeat full CI when
    # the same PR is merged into main; direct pushes get Quick + weekly/manual.
    full = event == "pull_request" and any(is_critical(p) for p in code)
    return quick, full


# Known independent paths can select individual Quick steps. Keep the
# existing full Quick suite for shared inputs and anything not mapped here.
QUICK_PATHS = {
    "automation": {"bin/bin/automation-key", "scripts/tests/automation-key-test.py"},
    "gci": {"bin/bin/gci", "scripts/tests/gci-test.py"},
    "github_usage": {"bin/bin/github-usage", "scripts/tests/github-usage-test.py"},
    "usage": {"bin/bin/codex-usage", "scripts/tests/codex-usage-test.py"},
    "ide": {"bin/bin/ide.sh", "bin/bin/ide-project.py", "bin/bin/ide-ports.py",
            "tmux/.tmux.conf", "zsh/.config/zsh/fzf-theme", "scripts/tests/ide-smoke.sh"},
    "wm": {"bin/bin/wm-switch", "aerospace/.config/aerospace/aerospace.toml",
           "scripts/tests/wm-switch-test.py"},
    "terminal": {"ghostty/.config/ghostty/config.ghostty", "scripts/tests/ghostty-config-test.py",
                 "alacritty/.config/alacritty/alacritty.toml", "alacritty/.config/alacritty/color.toml",
                 "yazi/.config/yazi/yazi.toml", "yazi/.config/yazi/theme.toml"},
    "stow": {"scripts/tests/stow-smoke.sh"},
    "bootstrap": {"scripts/tests/bootstrap-contract.py"},
    "aur": {"scripts/tests/aur-retry-test.sh"},
    "policy": {"scripts/tests/ci-policy-test.py"},
}


def quick_suites(event, paths):
    quick, full = classify(event, paths)
    if not quick:
        return []
    if full or paths is None:
        return ["all"]
    selected = set()
    for path in paths:
        if path.lower().endswith(".md"):
            continue
        matches = {key for key, inputs in QUICK_PATHS.items() if path in inputs}
        if not matches:
            return ["all"]
        selected.update(matches)
    return sorted(selected)


def main():
    event = os.environ["CI_EVENT"]
    paths = None
    if event in {"pull_request", "push"}:
        paths = changed_paths(event, os.getenv("CI_BASE"), os.getenv("CI_HEAD"))
    quick, full = classify(event, paths)
    suites = json.dumps(quick_suites(event, paths))
    with Path(os.environ["GITHUB_OUTPUT"]).open("a") as output:
        output.write(f"suites={suites}\n")
        output.write(f"quick={str(quick).lower()}\nfull={str(full).lower()}\n")
    print(f"CI tiers: quick={quick}, full={full}, suites={suites}; "
          f"changed paths={len(paths) if paths is not None else 'unknown/not needed'}")


if __name__ == "__main__":
    main()
