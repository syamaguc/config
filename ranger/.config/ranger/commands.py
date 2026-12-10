"""Small, cross-platform additions to ranger's standard commands."""
import os
import platform
import shutil
import subprocess
from ranger.api.commands import Command


def _native_open(path, reveal=False):
    if platform.system() == "Darwin":
        return ["/usr/bin/open", "-R", path] if reveal else ["/usr/bin/open", path]
    if shutil.which("xdg-open") and (os.getenv("DISPLAY") or os.getenv("WAYLAND_DISPLAY")):
        return ["xdg-open", os.path.dirname(path) if reveal else path]
    return None


class open_native(Command):
    """:open_native -- open the focused file with the OS default application."""
    def execute(self):
        if not self.fm.thisfile:
            return
        argv = _native_open(self.fm.thisfile.path)
        if not argv:
            self.fm.notify("No desktop opener available", bad=True)
            return
        subprocess.Popen(argv, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


class reveal_native(Command):
    """:reveal_native -- reveal in Finder or open the parent directory on Linux."""
    def execute(self):
        if not self.fm.thisfile:
            return
        argv = _native_open(self.fm.thisfile.path, reveal=True)
        if not argv:
            self.fm.notify("No desktop opener available", bad=True)
            return
        subprocess.Popen(argv, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


class dirsize(Command):
    """:dirsize [sorted] -- summarize immediate children (GNU/BSD du)."""
    def execute(self):
        # No user-controlled shell expression is passed through.
        command = "du -h -d 1 ." if self.arg(1) != "sorted" else "du -k -d 1 . | sort -nr"
        self.fm.execute_console("shell -p " + command)


class my_edit(Command):
    """:my_edit [file] -- retained from the old configuration."""
    def execute(self):
        target = self.rest(1) if self.arg(1) else getattr(self.fm.thisfile, "path", "")
        if not target or not os.path.exists(os.path.expanduser(target)):
            self.fm.notify("File not found", bad=True)
            return
        self.fm.edit_file(os.path.expanduser(target))

    def tab(self, tabnum):
        return self._tab_directory_content()
