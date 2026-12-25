"""Counts what each of a player's actions costs on the offline stub, and what of it nobody sees: tests/profile.lua replays a
session, then one with Blizzard's map docked (a fresh Lua state), and measures each action.

Usage: python tools/profile.py                  per action: widget calls, the unseen ones, API calls, garbage and stub time
       python tools/profile.py --check          fails when one of an action's counts exceeds tests/perf-budget.json
       python tools/profile.py --write-budget   lowers the budget to today's counts: each action keeps the lower of its
                                                old and new numbers, new actions are added, gone ones
                                                dropped; it never raises one (it says which are over and exits 1)
       python tools/profile.py --write-budget --raise "ACTION" --reason "TEXT"
                                                also raises ACTION to today's counts (repeat --raise for more); the
                                                reason is kept in its "raised" field, which --check ignores
       python tools/profile.py --self-test      the merge on made-up numbers: a raise refused without --raise
       python tools/profile.py --mode sample    the add-on functions with the most self samples (where time goes)
       python tools/profile.py --json           the raw results
       python tools/profile.py --sites TEXT     for actions whose name contains TEXT: calls by the add-on function making them,
                                                then the unseen ones by the part they were made in, too

Widget calls are the C-boundary crossings the add-on makes (methods on frames, textures, font strings): the best
offline proxy for frame time. Unseen: those that change something in a part of the window hidden at that moment and still hidden
once all is at rest, the list drawn behind a quest's page: work for nobody. Not counted: a login, which builds the window ahead on
purpose, and a piece hidden by itself in a part that shows. Counts come from "count" mode, garbage and time from "time" mode (no wrappers, the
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
WHAT = {"widget": "widget", "api": "API", "unseen": "unseen widget"}
SEEN = " (drawn in a part nobody sees: draw it when it shows; who: --sites)"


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
    """{"widget", "api", "unseen"}: an action's counts; a login has no "unseen"."""
    out = {"widget": sum(r["calls"].values()), "api": sum(r["api"].values())}
    return {**out, "unseen": r["unseen"]} if "unseen" in r else out


def table(cnt, tim):
    print("%-58s %8s %6s %6s %8s %7s" % ("action", "widget", "unseen", "API", "KB", "ms"))
    total = {"widget": 0, "unseen": 0, "api": 0}
    for c, t in zip(cnt["results"], tim["results"]):
        n = counts(c)
        for kind in n:
            total[kind] += n[kind]
        flag = "" if c["ok"] else "  ERROR " + str(c.get("err"))
        print("%-58s %8d %6s %6d %8.0f %7.2f%s" % (c["name"][:58], n["widget"], n.get("unseen", ""), n["api"], t["kb"], t["ms"], flag))
    print("%-58s %8d %6d %6d" % ("TOTAL", total["widget"], total["unseen"], total["api"]))


def over(old, new):
    """The counts of an action that pass its budget: [(what, today's, the budget's)]; one the budget doesn't have passes it."""
    return [(k, n, old.get(k)) for k, n in new.items() if n > old.get(k, -3) * SLACK + 2]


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
        for what, got, cap in over(b, counts(r)):
            fails.append("%s: %d %s calls, budget %s%s" % (r["name"], got, WHAT[what], cap, SEEN if what == "unseen" else ""))
    return fails


def merge(old, new, raise_=(), reason=None, when=None):
    """(budget, over): the budget that only tightens. Each action of `new` ({name: its counts}) keeps the lower of its old
    and new numbers, or takes the new ones when it is in `raise_` (with `reason` in its "raised" field); `over` lists the
    actions kept down whose new numbers --check fails (a rise within its slack is only kept down)."""
    out, high = {}, []
    for name, n in new.items():
        o = old.get(name)
        if not o:
            out[name] = dict(n)
            continue
        if name in raise_:
            out[name] = dict(n, raised="%s: %s" % (when or time.strftime("%d %b %Y"), reason))
            continue
        out[name] = {k: min(o.get(k, n[k]), n[k]) for k in n}
        if "raised" in o:
            out[name]["raised"] = o["raised"]
        if over({**n, **o}, n):
            high.append(name)
    return out, high


DARK = """
PROF.session = function()
    local function part() return CreateFrame("Frame", nil, UIParent) end
    local shown, hidden, late = part(), part(), part()
    local mark, icon, under, soon = shown:CreateTexture(), shown:CreateTexture(), hidden:CreateTexture(), late:CreateTexture()
    icon:Hide() hidden:Hide() late:Hide()
    PROF.ns = { F = { pane = hidden } }
    local draw = loadstring("local t = ... t:SetAlpha(1) t:GetAlpha()", "@/x/UI/A.lua")
    PROF.measure("a login", function() draw(under) end, { group = "boot" })
    PROF.measure("an action", function()
        draw(mark) draw(icon) draw(under) draw(under) draw(soon) -- seen; hidden by itself; twice unseen; seen in a moment
        late:Show()
    end)
end
"""


def dark():
    """tests/profile.lua's own count of what nobody sees, on a few made-up parts: {an action: its "unseen"}, and by whom."""
    from lupa import lua51
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    g = lua.globals()
    g.CQL_ROOT, g.PROF_MODE, g.PROF_SITES = ROOT.as_posix(), "count", True
    for name in ("wow.lua", "harness.lua", "profile.lua"):
        lua.execute('dofile("%s")' % (ROOT / "tests" / name).as_posix())
    lua.execute(DARK)
    out = json.loads(lua.eval("PROF.run()"))["results"]
    return [(r["name"], r["ok"], r.get("unseen"), r.get("unseenSites")) for r in out]


def self_test():
    old = {"a": {"widget": 10, "api": 5, "unseen": 4}, "b": {"widget": 7, "api": 1, "raised": "1 Dec 2026: kept"},
           "d": {"widget": 10, "api": 5}, "e": {"widget": 9, "api": 0, "unseen": 0}, "gone": {"widget": 1, "api": 1}}
    new = {"a": {"widget": 20, "api": 4, "unseen": 1}, "b": {"widget": 6, "api": 1}, "c": {"widget": 3, "api": 3},
           "d": {"widget": 11, "api": 5, "unseen": 2}, "e": {"widget": 9, "api": 0, "unseen": 3}}
    fails = []
    got, high = merge(old, new)
    want = {"a": {"widget": 10, "api": 4, "unseen": 1}, "b": {"widget": 6, "api": 1, "raised": "1 Dec 2026: kept"},
            "c": {"widget": 3, "api": 3}, "d": {"widget": 10, "api": 5, "unseen": 2}, "e": {"widget": 9, "api": 0, "unseen": 0}}
    if got != want:
        fails.append("without --raise: %r, want %r (a raise refused, lowers kept, new added, gone dropped)" % (got, want))
    if high != ["a", "e"]:
        fails.append("over: %r, want ['a', 'e']" % high)
    got, high = merge(old, new, raise_={"a", "e"}, reason="the new pane", when="16 Dec 2026")
    if got["a"] != {"widget": 20, "api": 4, "unseen": 1, "raised": "16 Dec 2026: the new pane"} or high:
        fails.append("with --raise a and e: %r, over %r" % (got["a"], high))
    got = dark()
    want = [("a login", True, None, None), ("an action", True, 2, {"F.pane, /x/UI/A.lua:0": 2})]
    if got != want:
        fails.append("what nobody sees: %r, want %r" % (got, want))
    for f in fails:
        print("FAIL " + f)
    print("profile self-test: %s" % ("FAILED" if fails else "ok"))
    return 1 if fails else 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", default="count", choices=("count", "time", "sample"))
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--write-budget", action="store_true")
    ap.add_argument("--raise", dest="raise_", action="append", default=[], metavar="ACTION")
    ap.add_argument("--reason")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--sites", metavar="TEXT")
    a = ap.parse_args()
    if a.self_test:
        return self_test()
    if a.raise_ and not (a.write_budget and a.reason):
        ap.error("--raise needs --write-budget and --reason")
    if a.check or a.write_budget:
        cnt = run("count")
        if a.write_budget:
            new = {r["name"]: counts(r) for r in cnt["results"]}
            unknown = [n for n in a.raise_ if n not in new]
            if unknown:
                ap.error("no such action: %s" % "; ".join(unknown))
            old = json.loads(BUDGET.read_text(encoding="utf-8")) if BUDGET.exists() else {}
            out, high = merge(old, new, set(a.raise_), a.reason)
            BUDGET.write_text(json.dumps(out, indent=1) + "\n", encoding="utf-8", newline="\n")
            lowered = sum(1 for n in out if n in old and out[n] != old[n] and n not in a.raise_)
            print("wrote %s (%d actions: %d lowered, %d new, %d raised, %d dropped)" % (
                BUDGET.relative_to(ROOT), len(out), lowered, len(set(out) - set(old)), len(a.raise_),
                len(set(old) - set(out))))
            for n in high:
                print("OVER %s: %s (--raise it with a --reason if it is earned)" % (n, ", ".join(
                    "today %d %s, kept at %d" % (new[n][k], WHAT[k], out[n][k]) for k, _, _ in over(out[n], new[n]))))
            return 1 if high else 0
        fails = check(cnt)
        for f in fails:
            print("FAIL " + f)
        print("perf budget: %d actions, %d over" % (len(cnt["results"]), len(fails)))
        return 1 if fails else 0
    if a.sites:
        for r in run("count", sites=True)["results"]:
            if a.sites.lower() in r["name"].lower():
                print("%s: %d widget calls" % (r["name"], counts(r)["widget"]))
                for k, v in sorted(r["sites"].items(), key=lambda kv: -kv[1])[:20]:
                    print("%8d  %s" % (v, k))
                if r.get("unseen"):
                    print("  %d of them unseen:" % r["unseen"])
                    for k, v in sorted(r["unseenSites"].items(), key=lambda kv: -kv[1])[:20]:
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
