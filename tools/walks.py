"""Many more of a suite's random walks than its tests take, side by side: after a change of what they walk through, or to find
the walk that notices a mistake (its seed then goes in the suite, the mistake under it).

A suite with walks lists them, T.walks = { [kind] = function(seed) }: an error is a walk gone wrong ("seed 5, step 12: what (the
rest)"). tests/test_dockwalk.lua, tests/test_random.lua.

Usage: python tools/walks.py SUITE [COUNT] [--from SEED] [--plant "a text of the add-on" "the text in its place"]
       COUNT seeds of each kind, 300 unless said, from SEED (1); one alone: 1 --from SEED
Prints each way a walk went wrong: how many, their seeds, and the one it took the fewest steps.
Exit code 0 when all went well, 1 when one didn't, 77 when lupa is missing.
"""
import argparse
import re
import sys
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lowprio  # noqa: E402
import runtests  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent


def walk(args):
    """In a worker: what went wrong, or None."""
    suite, planted, kind, seed = args
    lua = runtests.state(ROOT, suite, planted)
    lua.execute("T.tests.walk = function() T.walks[%r](%d) end" % (kind, seed))
    return runtests.run(lua, "walk")


def main():
    ap = argparse.ArgumentParser(description="Many of a suite's random walks.")
    ap.add_argument("suite")
    ap.add_argument("count", nargs="?", type=int, default=300)
    ap.add_argument("--from", dest="first", type=int, default=1, metavar="SEED")
    ap.add_argument("--plant", nargs=2, metavar=("OLD", "NEW"), help="a mistake, as in T.catches")
    a = ap.parse_args()
    lowprio.lower()  # the game first (tools/lowprio.py)
    try:
        import lupa.lua51  # noqa: F401
    except ImportError:
        print('lupa is missing: pip install "lupa>=2"')
        return runtests.NO_LUA
    planted = None
    if a.plant:
        problem, planted = runtests.change(ROOT, *(s.encode().decode("unicode_escape") for s in a.plant))
        if problem:
            print(problem)
            return 1
    kinds = sorted((runtests.state(ROOT, a.suite).globals().T.walks or {}).keys())
    if not kinds:
        print("test_%s.lua has no T.walks" % a.suite)
        return 1
    todo = [(a.suite, planted, kind, a.first + i) for i in range(a.count) for kind in kinds]
    with ProcessPoolExecutor(lowprio.WORKERS, initializer=lowprio.lower) as ex:
        ends = list(ex.map(walk, todo, chunksize=2))
    ways = defaultdict(list)  # (the kind, what): [(the step, the seed, all of it)]
    for (_, _, kind, seed), err in zip(todo, ends):
        if err:
            m = re.match(r"seed \d+, step (\d+): (.*?) \(", err)
            ways[kind, m.group(2) if m else err.split("\n")[0]].append((int(m.group(1)) if m else 0, seed, err))
    print("%d walks, %d went wrong" % (len(todo), sum(map(len, ways.values()))))
    for (kind, what), them in sorted(ways.items(), key=lambda w: -len(w[1])):
        print("  %d %s: %s\n      seeds %s\n      %s" % (len(them), kind, what, ", ".join(
            str(seed) for _, seed, _ in them[:12]) + (" ..." if len(them) > 12 else ""), min(them)[2]))
    return 1 if ways else 0


if __name__ == "__main__":
    sys.exit(main())
