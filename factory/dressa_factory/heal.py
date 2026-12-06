"""Stages 2-7: triage -> plan -> fix (code mode) -> verify -> review -> branch."""
import json, re, shutil
from . import codemode, ledger, verify as V
from .config import ROOT, FACTORY, run

SKILLS = ROOT / ".claude" / "skills"

TRIAGE = {"name": "triage", "description": "Rank issues", "input_schema": {"type": "object", "properties": {
    "order": {"type": "array", "items": {"type": "string"}, "description": "issue ids, most worth fixing first"},
    "skip": {"type": "array", "items": {"type": "string"}, "description": "ids that are noise or duplicates"}}, "required": ["order", "skip"]}}
PLAN = {"name": "plan", "description": "Task spec", "input_schema": {"type": "object", "properties": {
    "files_in_scope": {"type": "array", "items": {"type": "string"}}, "invariant": {"type": "string"},
    "must_pass": {"type": "string"}, "approach": {"type": "string"}}, "required": ["files_in_scope", "invariant", "must_pass", "approach"]}}
VERDICT = {"name": "verdict", "description": "Review verdict", "input_schema": {"type": "object", "properties": {
    "approve": {"type": "boolean"}, "reasons": {"type": "string"}}, "required": ["approve", "reasons"]}}


def skill(name):
    p = SKILLS / name / "SKILL.md"
    return p.read_text() if p.exists() else ""


def worktree(issue_id):
    wt = FACTORY / ".worktrees" / issue_id
    if wt.exists():
        run(["git", "worktree", "remove", "--force", str(wt)], ROOT)
    run(["git", "worktree", "add", "-B", f"factory/{issue_id}", str(wt), "HEAD"], ROOT)
    run(["flutter", "pub", "get", "--offline"], wt)
    return wt


def fix_attempt(llm, cfg, role, issue, spec, wt, feedback):
    """Code-mode loop: the model writes a script, we run it, only its printed output goes back."""
    system = skill("dressa-fix") + "\n\nAPI available inside your script (already imported): ls, read, grep, edit, analyze, test, evals.\nReply with ONE ```python block per turn. When finished reply exactly DONE."
    msgs = [{"role": "user", "content": json.dumps({"issue": issue, "spec": spec, "feedback_from_last_attempt": feedback})}]
    for _ in range(cfg["budget"]["max_turns_per_attempt"]):
        reply = llm.ask(role, system, msgs)
        if reply.strip() == "DONE":
            return
        out = codemode.run(codemode.extract(reply), wt, cfg)
        msgs += [{"role": "assistant", "content": reply}, {"role": "user", "content": "script output:\n" + out}]


def heal(llm, cfg, issues):
    issues = issues[: cfg["budget"]["max_issues_per_run"] * 3]
    if not issues:
        return []
    tri = llm.ask("scout", skill("dressa-triage"), [{"role": "user", "content": json.dumps(issues)}], TRIAGE)
    by_id = {i["id"]: i for i in issues}
    queue = [by_id[i] for i in tri["order"] if i in by_id and i not in tri["skip"]][: cfg["budget"]["max_issues_per_run"]]
    results = []
    for issue in queue:
        spec = llm.ask("planner", skill("dressa-fix"), [{"role": "user", "content": json.dumps(issue)}], PLAN)
        wt, feedback, fixed, why = worktree(issue["id"]), "", False, ""
        ladder = ["worker"] * (cfg["budget"]["max_attempts_per_issue"] - 1) + ["worker_escalation"]
        for n, role in enumerate(ladder, 1):
            run(["git", "checkout", "--", "."], wt)  # every attempt starts clean; feedback carries the lesson
            fix_attempt(llm, cfg, role, issue, spec, wt, feedback)
            problems = V.verify(cfg, wt)
            if problems:
                feedback, why = "\n".join(problems), "verifier: " + problems[0][:200]
                ledger.log("attempt_failed", issue=issue["id"], n=n, role=role, why=why)
                continue
            _, diff = run(["git", "diff", "HEAD"], wt)
            verdict = llm.ask("reviewer", skill("dressa-eval"), [{"role": "user", "content": json.dumps({"issue": issue, "spec": spec, "diff": diff})}], VERDICT)
            if not verdict["approve"]:
                feedback, why = "reviewer rejected: " + verdict["reasons"], "reviewer: " + verdict["reasons"][:200]
                ledger.log("attempt_failed", issue=issue["id"], n=n, role=role, why=why)
                continue
            run(["git", "add", "-A"], wt)
            run(["git", "commit", "-q", "-m", f"factory: fix {issue['title']}\n\nattempt {n}, worker {cfg['models'][role]}, reviewer {cfg['models']['reviewer']}"], wt)
            fixed = True
            break
        report = {"issue": issue, "fixed": fixed, "branch": f"factory/{issue['id']}" if fixed else None, "last_failure": None if fixed else why}
        (ledger.RUNS / "reports").mkdir(parents=True, exist_ok=True)
        (ledger.RUNS / "reports" / f"{issue['id']}.json").write_text(json.dumps(report, indent=2))
        ledger.log("issue_done", issue=issue["id"], fixed=fixed, usage=llm.usage)
        results.append(report)
        run(["git", "worktree", "remove", "--force", str(wt)], ROOT)  # branch survives, folder goes
    return results
