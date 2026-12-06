import argparse, json, sys
from . import config, ledger, scan as S, heal as H, triggers as T
from .llm import Claude, NoKey


def main():
    ap = argparse.ArgumentParser(prog="dressa_factory")
    ap.add_argument("cmd", choices=["scan", "heal", "precommit", "watch", "install-triggers", "status"])
    ap.add_argument("--heal-if-enabled", action="store_true")
    a = ap.parse_args()
    cfg = config.load()

    if a.cmd == "status":
        print(ledger.summary()); return 0
    if a.cmd == "install-triggers":
        print(T.install(cfg)); return 0
    if a.cmd == "precommit":  # fast, offline, model-free: never blocks on an API
        issues = S.scan(cfg, checks=tuple(cfg["triggers"]["pre_commit"]))
        for i in issues: print("✗", i["title"])
        return 1 if issues else 0

    def cycle(do_heal):
        issues = S.scan(cfg)
        ledger.log("scan", issues=len(issues))
        print(f"scan: {len(issues)} issue(s)")
        for i in issues: print(" -", i["kind"], i["title"])
        if issues and do_heal:
            try:
                for r in H.heal(Claude(cfg), cfg, issues):
                    print(" fixed on", r["branch"] if r["fixed"] else "NOT fixed: " + str(r["last_failure"]))
            except NoKey as e:
                print("heal skipped:", e)
        return issues

    enabled = cfg["triggers"]["auto_heal"]
    if a.cmd == "scan":
        return 1 if cycle(a.heal_if_enabled and enabled) else 0
    if a.cmd == "heal":
        cycle(True); return 0
    if a.cmd == "watch":
        print("watching lib/ and test/ ... (ctrl-c to stop)")
        T.watch(cfg, lambda: cycle(enabled))

if __name__ == "__main__":
    sys.exit(main())
