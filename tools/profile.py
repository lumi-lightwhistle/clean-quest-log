"""Profiles the add-on on the offline stub: tests/profile.lua replays a 41-action session, then an 8-action one with
Blizzard's map docked (a fresh Lua state), and measures each action.

Usage: python tools/profile.py                  widget calls, API calls, garbage and stub time per action
       python tools/profile.py --check          fails when an action's widget or API calls exceed tests/perf-budget.json
       python tools/profile.py --write-budget   writes today's counts as the budget (after a milestone earns it)
       python tools/profile.py --mode sample    the add-on functions with the most self samples (where time goes)
       python tools/profile.py --json           the raw results
       python tools/profile.py --sites TEXT     for actions whose name contains TEXT: calls by the add-on function making them

Widget calls are the C-boundary crossings the add-on makes (methods on frames, textures, font strings): the best
offline proxy for frame time. Counts come from "count" mode, garbage and time from "time" mode (no wrappers, the
collector stopped). The stub isn't the game: compare runs with each other, not with in-game numbers.
"""
import argparse
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUDGET = ROOT / "tests" / "perf-budget.json"
SLACK = 1.05  # a budget is exceeded only above 105% (+2 calls)


def session(mode, big, root, sites, docked):
    from lupa import lua51
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    g = lua.globals()
    g.CQL_ROOT = root.as_posix()
    g.PROF_MODE = mode
    g.PROF_BIG = big
    g.PROF_SITES = sites
    g.PROF_MAP = docked
    g.hrclock = time.perf_counter
    for name in ("wow.lua", "harness.lua", "profile.lua"):
        lua.execute('dofile("%s")' % (root / "tests" / name).as_posix())
    return json.loads(lua.eval("PROF.run()"))


def run(mode, big=0, root=ROOT, sites=False):
    """The standard session, then (except in sample mode or with --big) the docked-map one appended."""
    out = session(mode, big, root, sites, False)
    if mode != "sample" and not big:
        out["results"] += session(mode, big, root, sites, True)["results"]
    return out


def counts(r):
    return sum(r["calls"].values()), sum(r["api"].values())


def table(cnt, tim):
    print("%-58s %8s %6s %8s %7s" % ("action", "widget", "API", "KB", "ms"))
    tw = ta = 0
    for c, t in zip(cnt["results"], tim["results"]):
        w, a = counts(c)
        tw, ta = tw + w, ta + a
        flag = "" if c["ok"] else "  ERROR " + str(c.get("err"))
        print("%-58s %8d %6d %8.0f %7.2f%s" % (c["name"][:58], w, a, t["kb"], t["ms"], flag))
    print("%-58s %8d %6d" % ("TOTAL", tw, ta))


def check(cnt):
    budget = json.loads(BUDGET.read_text(encoding="utf-8"))
    fails = []
    for r in cnt["results"]:
        if not r["ok"]:
            fails.append("%s: the action failed: %s" % (r["name"], r.get("err")))
            continue
        b = budget.get(r["name"])
        if not b:
            fails.append("%s: no budget (run --write-budget)" % r["name"])
            continue
        for label, got, cap in zip(("widget", "API"), counts(r), (b["widget"], b["api"])):
            if got > cap * SLACK + 2:
                fails.append("%s: %d %s calls, budget %d" % (r["name"], got, label, cap))
    return fails


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", default="count", choices=("count", "time", "sample"))
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--write-budget", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--sites", metavar="TEXT")
    a = ap.parse_args()
    if a.check or a.write_budget:
        cnt = run("count")
        if a.write_budget:
            out = {r["name"]: dict(zip(("widget", "api"), counts(r))) for r in cnt["results"]}
            BUDGET.write_text(json.dumps(out, indent=1) + "\n", encoding="utf-8", newline="\n")
            print("wrote %s (%d actions)" % (BUDGET.relative_to(ROOT), len(out)))
            return 0
        fails = check(cnt)
        for f in fails:
            print("FAIL " + f)
        print("perf budget: %d actions, %d over" % (len(cnt["results"]), len(fails)))
        return 1 if fails else 0
    if a.sites:
        for r in run("count", sites=True)["results"]:
            if a.sites.lower() in r["name"].lower():
                print("%s: %d widget calls" % (r["name"], counts(r)[0]))
                for k, v in sorted(r["sites"].items(), key=lambda kv: -kv[1])[:20]:
                    print("%8d  %s" % (v, k))
        return 0
    if a.mode == "sample":
        out = run("sample")
        if a.json:
            json.dump(out, sys.stdout, indent=1)
            return 0
        top = sorted(out["self"].items(), key=lambda kv: -kv[1])[:30]
        for k, v in top:
            print("%6d  self  %s  (inclusive %d)" % (v, k.replace(ROOT.as_posix() + "/", ""), out["incl"].get(k, 0)))
        return 0
    cnt, tim = run("count"), run("time")
    if a.json:
        json.dump({"count": cnt, "time": tim}, sys.stdout, indent=1)
    else:
        table(cnt, tim)
    return 0


if __name__ == "__main__":
    sys.exit(main())
