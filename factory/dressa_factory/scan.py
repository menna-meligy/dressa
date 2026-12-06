"""Stage 1, deterministic and model-free: find problems by running the project's own checks."""
import hashlib, json, re
from .config import run, ROOT


def issue(kind, title, evidence, files=()):
    return {"id": hashlib.sha1((kind + title).encode()).hexdigest()[:8], "kind": kind,
            "title": title, "evidence": evidence[-2500:], "files": list(files)}


def scan(cfg, cwd=ROOT, checks=("analyze", "test", "evals")):
    found = []
    if "analyze" in checks:
        code, out = run(cfg["commands"]["analyze"], cwd)
        if code:
            for m in re.finditer(r"^\s*(error|warning|info) • (.+?) • (lib/\S+?):(\d+):\d+ • (\w+)", out, re.M):
                sev, msg, f, line, rule = m.groups()
                if sev != "info":
                    found.append(issue("analyze", f"{rule} in {f}:{line}", f"{sev}: {msg}", [f]))
            if not found:
                found.append(issue("analyze", "analyzer failed", out))
    if "test" in checks:
        code, out = run(cfg["commands"]["test"], cwd)
        if code:
            for name in sorted(set(re.findall(r"\[E\]\s+(.+)", out)))[:10] or ["unknown failing test"]:
                found.append(issue("test", f"failing test: {name.strip()}", out))
    if "evals" in checks:
        code, out = run(cfg["commands"]["evals"], cwd)
        if code:
            for name in sorted(set(re.findall(r"\[E\]\s+(.+)", out)))[:10] or ["fit eval failed"]:
                found.append(issue("eval", f"fit eval regression: {name.strip()}", out))
    seen, uniq = set(), []
    for i in found:
        if i["id"] not in seen:
            seen.add(i["id"]); uniq.append(i)
    return uniq
