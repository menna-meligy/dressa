"""Stage 5, deterministic verifier layer. A fix is accepted only if ALL of these hold.
These checks never ask a model for an opinion."""
import re
from .config import run


def diff_stats(worktree):
    _, names = run(["git", "diff", "--name-only", "HEAD"], worktree)
    _, num = run(["git", "diff", "--numstat", "HEAD"], worktree)
    lines = sum(int(a) + int(b) for a, b, _ in (l.split("\t") for l in num.splitlines()) if a.isdigit() and b.isdigit())
    return names.split(), lines


def deleted_tests(worktree):
    """Weakening a test is the classic way an agent 'fixes' a failure. Block removed expect()/test( lines."""
    _, d = run(["git", "diff", "-U0", "HEAD", "--", "test/"], worktree)
    return [l for l in d.splitlines() if re.match(r"^-\s*(expect\(|test\(|testWidgets\()", l)]


def verify(cfg, worktree):
    problems = []
    files, lines = diff_stats(worktree)
    if not files:
        return ["no change was made"]
    for f in files:
        if not any(f.startswith(w) for w in cfg["paths"]["writable"]):
            problems.append(f"touched non-writable path {f}")
    if lines > cfg["budget"]["max_diff_lines"]:
        problems.append(f"diff is {lines} lines, cap is {cfg['budget']['max_diff_lines']}")
    if (rm := deleted_tests(worktree)):
        problems.append("removed or rewrote assertions (test weakening): " + "; ".join(rm[:3]))
    code, out = run(cfg["commands"]["analyze"], worktree)
    if code:
        problems.append("analyze not clean:\n" + out[-800:])
    for attempt in (1, 2):  # run twice: a fix that only passes sometimes is not a fix
        code, out = run(cfg["commands"]["test"], worktree)
        if code:
            problems.append(f"tests failed (run {attempt}):\n" + out[-1200:])
            break
    code, out = run(cfg["commands"]["evals"], worktree)
    if code:
        problems.append("fit evals regressed:\n" + out[-800:])
    return problems
