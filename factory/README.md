# The Dressa AI factory

A bounded, self-healing loop around the try-on code (`lib/mirror`, `lib/closet`, `lib/engine`).
It **finds** problems with the project's own checks, **fixes** them with different models in an isolated
git worktree, **proves** the fix with deterministic verifiers plus an independent reviewer, and leaves a
**branch for a human to merge**. It never touches `main`.

## What has actually been run

| Part | Status |
|---|---|
| Fit eval harness (80 property tests over golden poses) | Runs, passes on the current code |
| Scanner, verifier layer, code-mode sandbox, worktree handling | Run end to end in `factory/tests/test_pipeline.py` |
| Seeded bug caught by evals, repaired through code mode, accepted by verifiers | Passes (with a **scripted** model) |
| A fix that loosens a test instead of fixing code | Rejected by the verifiers (tested) |
| Real model calls (scout, planner, worker, reviewer) | **Written, never run: no API key was available when this was built** |
| launchd job, file watcher | Written, not loaded / not run |

Run the offline proof: `cd factory && python3 -m unittest tests.test_pipeline -v` (about a minute).

## The workflow, start to end (`workflows/heal.json`)

```
 trigger ──► 1 scan ──► 2 triage ──► 3 plan ──► 4 fix ──► 5 verify ──► 6 review ──► 7 branch
 (local)   no model     scout       planner    worker     no model    reviewer     for human
                        (small)     (strong)   (code mode)            (different)  to merge
                                                  ▲            │ fail        │ reject
                                                  └── structured feedback ◄───┘
                                       attempt 1..2 worker, attempt 3 escalated model, then human
```

**Triggers (all local).** `python3 -m dressa_factory install-triggers` installs a git `pre-commit` hook
(fast, offline, model-free: analyze + fit evals) and writes a launchd job (hourly scan, not loaded until you
run the `launchctl load` line it prints). `python3 -m dressa_factory watch` re-scans after `lib/` or
`test/` changes go quiet for 5 s. Healing with models is **off by default** (`auto_heal: false` in
`factory.json`); `python3 -m dressa_factory heal` runs it on demand.

1. **Scan** (`scan.py`): `flutter analyze`, `flutter test`, the fit evals. Every failure becomes an Issue
   (id, kind, title, evidence, files). Deterministic, so it is cheap and cannot hallucinate a bug.
2. **Triage** (scout model, small and cheap): dedupe, root cause before symptoms, skip out-of-scope.
   Answers through a forced tool call, so the output is schema-validated rather than parsed prose.
3. **Plan** (planner model, strong): a task spec: files in scope, the invariant to restore, the check that
   must pass, the approach. No code.
4. **Fix** (worker model, **code mode**): in `factory/.worktrees/<id>` (a fresh `git worktree` on branch
   `factory/<id>`). The model writes short Python against a 7-function API (`ls read grep edit analyze test
   evals`, `dressa_tools.py`); the script runs in a subprocess and **only what it prints returns** to the
   model. `edit` needs a unique exact match and enforces the writable/forbidden path lists.
5. **Verify** (`verify.py`, no model): diff touches only `lib/` and `test/`; diff under 120 lines; no
   removed assertions (test-weakening guard); analyzer has no errors or warnings; **full test suite passes
   twice** (flake guard); fit evals pass.
6. **Review** (reviewer model, **never the one that wrote the fix**): reads issue, spec and diff against the
   `dressa-eval` rubric (scope creep, weakened checks, special-casing a golden pose) and answers a JSON verdict.
7. **Branch**: commit on `factory/<id>` with the models used in the message, a report in
   `runs/reports/<id>.json`, a line in `runs/ledger.jsonl`. You review and merge.

**Self-healing loop.** A failed verify or rejected review sends the exact failing output back to the worker
as feedback. Each attempt starts from a clean checkout so a bad edit cannot pile up. Attempts 1-2 use the
worker model, attempt 3 the escalation model; then it stops and files an unresolved report for you.
Hard caps: attempts per issue, turns per attempt, issues per run, diff lines, output tokens.

## Models (one place: `factory.json`)

| Role | Default | Why this one |
|---|---|---|
| scout | `claude-haiku-5-5` | many cheap, low-stakes classifications |
| planner | `claude-fable-5-2` | scoping a fix is where reasoning pays |
| worker | `claude-sonnet-5-5` | fast, strong at code, most of the calls |
| worker_escalation | `claude-fable-5-2` | only after two failures |
| reviewer | `claude-fable-5-2` | different from the worker, so errors are less correlated |

Ids are pinned strings, not aliases, so a run is reproducible; swap them in the config, nowhere else.

## Best practices used, and where

**Anthropic**
- *Code mode* (agents compose tools by writing code, not by emitting one tool call per step): `dressa_tools.py`
  + `codemode.py`. Less tool-schema in context, intermediate data stays out of the prompt, and read-edit-check can
  happen in one turn.
- *Orchestrator-worker with an independent evaluator*: planner, worker, reviewer are separate roles and models.
- *Start simple, add loops only with a stop condition*: every loop is capped; the ladder ends at a human.
- *Evals first*: the fit harness exists before any model touches code, and the verifier runs it.
- *Structured output via forced tool use* for triage, plan, verdict.
- *Prompt caching*: the stable system prompt carries `cache_control`, so retries and multi-turn fix loops reuse it.
- *Skills as progressive context*: `.claude/skills/dressa-{triage,fix,eval}/SKILL.md` hold role instructions
  loaded only for the stage that needs them.
- *Human in the loop for irreversible steps*: no auto-merge, no push, healing off by default.

**Hugging Face (smolagents-style)**
- *Code agents*: actions as executable Python rather than JSON tool calls (same idea as code mode above),
  with a restricted import list.
- *Evaluation datasets as versioned data*: `evals/fit_cases.json` holds golden poses as data; add a case
  whenever a real photo mis-fits. Invariants, not pixel values, so tuning does not break them.
- *Model routing by task difficulty*, and everything about a run (models, budgets, paths) in one reviewable config.
- *Reproducibility*: pinned ids, an append-only ledger, runs logged with token usage.

## Limits, stated plainly

- The code-mode fence (AST check, stripped environment, path allowlists, timeout) is **not a security
  boundary**. If you point the factory at models or prompts you do not trust, run it in a container or VM.
- The fit evals cover placement maths only. They do not see rendered pixels or real camera behaviour, and
  the app has never run on a phone. A green factory means "invariants hold", not "it looks right".
- The scanner finds only what your tests and analyzer can see. 27 info-level analyzer lints already exist
  and are deliberately not treated as failures.
- Token costs are logged, not capped by money. Set a spend limit on the API key.
- The live model stages (`llm.py` -> `heal.py`) are untested against the real API. First run:
  `export ANTHROPIC_API_KEY=...; python3 -m dressa_factory heal`, and read the first branch before trusting it.

## Commands

```
cd factory
python3 -m dressa_factory scan               # find issues, no models
python3 -m dressa_factory heal               # scan + fix with models (needs ANTHROPIC_API_KEY)
python3 -m dressa_factory watch              # re-scan on change
python3 -m dressa_factory install-triggers   # pre-commit hook + launchd file (not loaded)
python3 -m dressa_factory status             # fix rate from the ledger
python3 -m unittest tests.test_pipeline -v   # offline proof
```
