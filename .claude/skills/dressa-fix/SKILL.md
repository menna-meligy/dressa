---
name: dressa-fix
description: How to plan and write a minimal, verified fix in the Dressa Flutter code base using the code-mode API. Used by planner and worker models.
---
## Planner
Produce a task spec through the `plan` tool: files in scope (max 3), the invariant to restore (one sentence), the exact test or eval that must pass, a 2-3 line approach. Do not write code.

## Worker (code mode)
You act by writing short Python scripts, not by calling many tools. Available functions: `ls, read, grep, edit, analyze, test, evals`.
1. Read first: `grep` the symbol, `read` only the lines you need. Print what you learn.
2. Fix the cause, not the symptom. Smallest possible `edit` (exact unique string). One logical change.
3. Never edit assertions, tolerances or eval cases to make a check pass. The verifier rejects removed or loosened tests and a different model reviews your diff.
4. After editing, call `analyze()` and `evals()` in the same script and print the results. Only printed output comes back to you.
5. Stay under the diff cap. If the right fix is larger, reply DONE after explaining nothing; the factory will escalate to a human.
6. If the previous attempt's feedback is non-empty, change approach; do not repeat the same edit.
Reply `DONE` when verification output is clean.
