"""The ONLY API model-written code may use ('code mode'). Instead of exposing many tool schemas to the
model, we give it this small typed Python surface and let it compose calls in one script; just what the
script prints returns to its context. Every path is checked against the writable/forbidden lists."""
import json, os, pathlib, re, subprocess

ROOT = pathlib.Path(os.environ["DRESSA_ROOT"]).resolve()
CFG = json.loads(os.environ["DRESSA_CFG"])
_OUT = 3000


def _p(path, write=False):
    p = (ROOT / path).resolve()
    rel = p.relative_to(ROOT).as_posix()  # raises if it escapes the worktree
    if any(rel == f.rstrip("/") or rel.startswith(f) for f in CFG["paths"]["forbidden"]):
        raise PermissionError(f"{rel} is forbidden")
    if write and not any(rel.startswith(w) for w in CFG["paths"]["writable"]):
        raise PermissionError(f"{rel} is not writable (allowed: {CFG['paths']['writable']})")
    return p


def ls(path="lib"):
    return sorted(x.name + ("/" if x.is_dir() else "") for x in _p(path).iterdir())


def read(path, start=1, end=200):
    lines = _p(path).read_text().splitlines()
    return "\n".join(f"{i}: {l}" for i, l in enumerate(lines[start - 1:end], start))


def grep(pattern, folder="lib"):
    rx, hits = re.compile(pattern), []
    for f in sorted(_p(folder).rglob("*.dart")):
        for i, l in enumerate(f.read_text().splitlines(), 1):
            if rx.search(l):
                hits.append(f"{f.relative_to(ROOT)}:{i}: {l.strip()}")
    return "\n".join(hits[:40]) or "(no matches)"


def edit(path, old, new):
    """Exact, unique string replacement. Fails loudly instead of guessing."""
    p = _p(path, write=True)
    s = p.read_text()
    if s.count(old) != 1:
        raise ValueError(f"old text must occur exactly once, found {s.count(old)}")
    p.write_text(s.replace(old, new))
    return "edited " + path


def _run(cmd):
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=900)
    return r.returncode, (r.stdout + r.stderr)


def analyze():
    code, out = _run(CFG["commands"]["analyze"])
    return ("OK, no issues" if code == 0 else out[-_OUT:])


def test(file=None):
    code, out = _run(CFG["commands"]["test"] + ([file] if file else []))
    return ("PASS" if code == 0 else "FAIL\n" + out[-_OUT:])


def evals():
    code, out = _run(CFG["commands"]["evals"])
    return ("PASS" if code == 0 else "FAIL\n" + out[-_OUT:])
