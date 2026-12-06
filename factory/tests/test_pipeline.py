"""Offline end-to-end proof of the plumbing with a ScriptedModel (no API key, no network).
Seeds a real bug into a throwaway worktree, lets the scripted 'worker' repair it through code mode,
and checks that the deterministic verifiers accept it, and also that they REJECT a cheating fix."""
import json, subprocess, sys, pathlib, unittest
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from dressa_factory import config, heal, scan, codemode, verify
from dressa_factory.llm import ScriptedModel

CFG = config.load()
ROOT = config.ROOT
BUG_OLD = "width: shoulderW * 1.7,"
BUG_NEW = "width: shoulderW * 9.0,"


def sh(*c, cwd=ROOT):
    return subprocess.run(c, cwd=cwd, capture_output=True, text=True)


class Pipeline(unittest.TestCase):
    def test_codemode_fence(self):
        for bad in ("import os", "open('x')", "x = ().__class__", "from subprocess import run"):
            self.assertIn("REJECTED", codemode.run(bad, ROOT, CFG))

    def test_heal_end_to_end(self):
        # seed the bug in a scratch worktree that heal() will branch from HEAD of; commit it on a temp branch
        sh("git", "branch", "-D", "factory-selftest")
        wt = config.FACTORY / ".worktrees" / "seed"
        sh("git", "worktree", "remove", "--force", str(wt))
        sh("git", "worktree", "add", "-B", "factory-selftest", str(wt), "HEAD")
        p = wt / "lib/mirror/placement.dart"
        s = p.read_text(); assert BUG_OLD in s
        p.write_text(s.replace(BUG_OLD, BUG_NEW, 1))
        sh("git", "-c", "user.email=t@t", "-c", "user.name=t", "commit", "-qam", "seed bug", cwd=wt)
        sh("flutter", "pub", "get", "--offline", cwd=wt)
        issues = scan.scan(CFG, cwd=wt, checks=("evals",))
        self.assertTrue(issues, "seeded bug must be caught by the fit evals")

        fix = f"```python\nprint(edit('lib/mirror/placement.dart', {BUG_NEW!r}, {BUG_OLD!r}))\nprint(evals())\n```"
        cheat = "```python\nprint(edit('test/factory/fit_eval_test.dart', 'lessThan(shoulderW * 3.0)', 'lessThan(shoulderW * 30.0)'))\n```"
        llm = ScriptedModel({
            "worker": [fix, "DONE"], "worker_escalation": [],
        })
        # exercise fix_attempt + verify directly on the seeded worktree
        heal.fix_attempt(llm, CFG, "worker", issues[0], {"approach": "x"}, wt, "")
        self.assertEqual(verify.verify(CFG, wt), [], "scripted fix should pass all verifiers")
        sh("git", "checkout", "--", ".", cwd=wt)
        # a cheating attempt (loosen the test instead of fixing code) must be rejected
        llm2 = ScriptedModel({"worker": [cheat, "DONE"]})
        heal.fix_attempt(llm2, CFG, "worker", issues[0], {"approach": "x"}, wt, "")
        problems = verify.verify(CFG, wt)
        self.assertTrue(problems, "weakening a test must not be accepted")
        sh("git", "worktree", "remove", "--force", str(wt)); sh("git", "branch", "-D", "factory-selftest")


if __name__ == "__main__":
    unittest.main()
