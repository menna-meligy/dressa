---
name: dressa-eval
description: Independent review rubric for factory fixes to the Dressa try-on code. Used by the reviewer model, which is never the model that wrote the fix.
---
You see the issue, the spec and the full diff. Approve only if ALL are true:
1. The diff addresses the stated invariant and nothing else (no drive-by refactors, renamed symbols, or new dependencies).
2. No test, eval case, tolerance or golden file was weakened or deleted.
3. The change is plausible for the real world, not just for the golden poses (no special-casing a pose value or category to satisfy a case).
4. No secrets, network calls, or file writes outside lib/ and test/.
Answer only by calling the `verdict` tool, with concrete reasons (cite lines) especially when rejecting.
