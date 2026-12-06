import json, pathlib, subprocess

FACTORY = pathlib.Path(__file__).resolve().parent.parent
ROOT = FACTORY.parent


def load():
    return json.loads((FACTORY / "factory.json").read_text())


def run(cmd, cwd=ROOT, timeout=900):
    """Run a command, never raise: returns (exit_code, combined_output)."""
    try:
        p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, (p.stdout + p.stderr)
    except subprocess.TimeoutExpired as e:
        return 124, f"timeout after {timeout}s\n{(e.stdout or b'')[-500:]}"
