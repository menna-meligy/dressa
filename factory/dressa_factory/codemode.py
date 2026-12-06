"""Runs model-written Python against dressa_tools in a subprocess.
Guards (honest scope: a lint-level fence, NOT a security boundary; run the factory in a container
or VM if the model is not trusted): AST check rejects os/subprocess/socket/shutil/ctypes imports and
open/exec/eval/__import__; API key and other secrets are stripped from the environment; hard timeout;
output truncated so a noisy script cannot flood the model's context."""
import ast, json, os, pathlib, re, subprocess, sys, tempfile

BAD_IMPORT = {"os", "subprocess", "socket", "shutil", "ctypes", "urllib", "http", "requests", "sys", "importlib", "pathlib"}
BAD_CALL = {"open", "exec", "eval", "__import__", "compile"}
HERE = pathlib.Path(__file__).resolve().parent
MAX_OUT = 4000


def extract(reply):
    m = re.search(r"```(?:python)?\n(.*?)```", reply, re.S)
    return (m.group(1) if m else reply).strip()


def check(src):
    tree = ast.parse(src)
    for n in ast.walk(tree):
        mods = [a.name.split(".")[0] for a in n.names] if isinstance(n, ast.Import) else \
               [(n.module or "").split(".")[0]] if isinstance(n, ast.ImportFrom) else []
        for m in mods:
            if m in BAD_IMPORT or (m == "dressa_tools" and False):
                raise ValueError(f"import of '{m}' is not allowed in code mode")
        if isinstance(n, ast.Call) and isinstance(n.func, ast.Name) and n.func.id in BAD_CALL:
            raise ValueError(f"call to {n.func.id}() is not allowed in code mode")
        if isinstance(n, ast.Attribute) and n.attr.startswith("__"):
            raise ValueError("dunder attribute access is not allowed in code mode")


def run(src, worktree, cfg, timeout=1500):
    try:
        check(src)
    except (ValueError, SyntaxError) as e:
        return f"REJECTED before running: {e}"
    header = f"import sys; sys.path.insert(0, {str(HERE)!r})\nfrom dressa_tools import *\n"
    env = {k: v for k, v in os.environ.items() if k in ("PATH", "HOME", "LANG", "FLUTTER_ROOT", "PUB_CACHE")}
    env.update(DRESSA_ROOT=str(worktree), DRESSA_CFG=json.dumps(cfg))
    with tempfile.NamedTemporaryFile("w", suffix=".py", delete=False) as f:
        f.write(header + src)
    try:
        p = subprocess.run([sys.executable, "-s", f.name], cwd=worktree, env=env, capture_output=True, text=True, timeout=timeout)
        out = p.stdout + (("\nSTDERR:\n" + p.stderr[-1500:]) if p.returncode else "")
    except subprocess.TimeoutExpired:
        out = "TIMEOUT"
    finally:
        os.unlink(f.name)
    return out[-MAX_OUT:] or "(script printed nothing; use print() to see results)"
