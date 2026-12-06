"""Local triggers. Nothing runs in the cloud and nothing runs unless you install it."""
import os, pathlib, plistlib, stat, sys, time
from .config import ROOT, FACTORY, load, run

HOOK = """#!/bin/sh
# installed by `python3 -m dressa_factory install-triggers`
cd "$(git rev-parse --show-toplevel)/factory"
exec python3 -m dressa_factory precommit
"""


def install(cfg):
    hook = ROOT / ".git" / "hooks" / "pre-commit"
    hook.write_text(HOOK); hook.chmod(hook.stat().st_mode | stat.S_IEXEC)
    plist = {"Label": "dev.dressa.factory.scan", "ProgramArguments": [sys.executable, "-m", "dressa_factory", "scan", "--heal-if-enabled"],
             "WorkingDirectory": str(FACTORY), "EnvironmentVariables": {"PATH": os.environ["PATH"]},
             "StartInterval": cfg["triggers"]["scan_interval_minutes"] * 60,
             "StandardOutPath": str(FACTORY / "runs" / "launchd.log"), "StandardErrorPath": str(FACTORY / "runs" / "launchd.log")}
    out = FACTORY / "dev.dressa.factory.scan.plist"
    out.write_bytes(plistlib.dumps(plist))
    return (f"git pre-commit hook installed: {hook}\n"
            f"launchd job written (NOT loaded): {out}\n"
            f"load it with: launchctl load {out}   |   remove: launchctl unload {out}")


def watch(cfg, on_change):
    """Polling watcher (no dependency): when lib/ or test/ changes, wait for quiet, then run on_change."""
    def snap():
        return {str(p): p.stat().st_mtime for d in ("lib", "test") for p in (ROOT / d).rglob("*.dart")}
    last, dirty_at = snap(), None
    while True:
        time.sleep(1)
        cur = snap()
        if cur != last:
            last, dirty_at = cur, time.time()
        elif dirty_at and time.time() - dirty_at >= cfg["triggers"]["watch_debounce_seconds"]:
            dirty_at = None
            on_change()
