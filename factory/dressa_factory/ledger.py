"""Append-only run log. Lets you evaluate the factory itself: fix rate, attempts, tokens per fix."""
import json, time
from .config import FACTORY

RUNS = FACTORY / "runs"


def log(event, **kw):
    RUNS.mkdir(exist_ok=True)
    with open(RUNS / "ledger.jsonl", "a") as f:
        f.write(json.dumps({"t": time.strftime("%Y-%m-%dT%H:%M:%S"), "event": event, **kw}) + "\n")


def summary():
    p = RUNS / "ledger.jsonl"
    if not p.exists():
        return "no runs yet"
    ev = [json.loads(l) for l in p.read_text().splitlines()]
    done = [e for e in ev if e["event"] == "issue_done"]
    ok = [e for e in done if e.get("fixed")]
    return f"{len(done)} issues attempted, {len(ok)} fixed on a branch, {len(done) - len(ok)} escalated to a human"
