"""Runs the offline tests: every test of every suite (tests/test_*.lua) in a fresh Lua 5.1 state from lupa.

Usage: python tools/runtests.py [suite ...] [-v] [-j N] [--root DIR]

Quiet by default: one line per suite, the total, and every failure with its error. -v also lists each passing test
by name. --quiet is still accepted (it is the default now; tools/break_check.py passes it).

Each test gets its own Lua state: tests/wow.lua (the stand-in WoW API), tests/harness.lua, the suite file, then the
test function. -j N runs N suites at a time in worker processes (default: up to 12, one per CPU); -j 1 runs them in
this process. Exit code 0 when everything passes, 1 when a test fails, 77 when lupa is missing.
"""
import argparse
import io
import os
import sys
from concurrent.futures import ProcessPoolExecutor
from contextlib import redirect_stdout
from pathlib import Path

NO_LUA = 77


# The add-on's files compiled once per process (string.dump) and loaded from bytecode in every test's fresh state:
# compiling all of them is about half the CPU of a run. The chunk names stay "@path", so errors keep file:line.
# OVERRIDES maps a file's path (as the harness spells it) to source text used in its place: tools/break_check.py
# plants its breaks this way, in memory.
OVERRIDES = {}
_BC = {}
_PATCH = """
local cache, orig = CQL_BC, loadfile
loadfile = function(p) local b = cache[p] if b then return loadstring(b, '@' .. p) end return orig(p) end
"""


def _bytecode(root):
    if not _BC:
        from lupa import lua51
        c = lua51.LuaRuntime(unpack_returned_tuples=True, encoding=None)
        dump = c.eval("function(p) return string.dump(assert(loadfile(p))) end")
        dumps = c.eval("function(s, p) return string.dump(assert(loadstring(s, '@' .. p))) end")
        toc = (root / "CleanQuestLog.toc").read_text(encoding="utf-8")
        for ln in toc.splitlines():
            f = ln.strip().replace("\\", "/")
            if f.endswith(".lua") and not f.startswith("#"):
                p = root.as_posix() + "/" + f
                src = OVERRIDES.get(p)
                _BC[p] = dumps(src.encode("utf-8"), p.encode("utf-8")) if src is not None else dump(p.encode("utf-8"))
    return _BC


def base(root):
    """A fresh Lua state with the stub, the harness and the bytecode loader, no suite yet."""
    from lupa import lua51
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    g = lua.globals()
    g.CQL_ROOT = root.as_posix()
    for name in ("wow.lua", "harness.lua"):
        lua.execute((root / "tests" / name).read_text(encoding="utf-8"))
    g.CQL_BC = lua.table_from(_bytecode(root))
    lua.execute(_PATCH)
    return lua


def state(root, suite):
    lua = base(root)
    lua.execute((root / "tests" / ("test_%s.lua" % suite)).read_text(encoding="utf-8"))
    return lua


def run_suite(root, suite, verbose=False):
    names = list(state(root, suite).globals().T.order.values())
    failed = []
    for name in names:
        lua = state(root, suite)
        ok, err = lua.eval("function(name) local ok, err = pcall(T.tests[name]) if ok then ok, err = pcall(T.AfterTest) end "
                       "return ok, tostring(err) end")(name)
        if not ok:
            failed.append((name, err))
            print("  FAIL %s / %s\n       %s" % (suite, name, err))
        elif verbose:
            print("  ok   %s / %s" % (suite, name))
    return len(names), failed


def _worker(args):
    root, suite, verbose = args
    buf = io.StringIO()
    with redirect_stdout(buf):
        n, f = run_suite(Path(root), suite, verbose)
    return suite, n, f, buf.getvalue()


# The slowest suites start first, so the run ends with short ones (measured 15 Dec 2026).
SLOW = ("cover", "details", "chainpanel", "abandon", "chainrows", "options", "select", "golden", "random", "chainpage")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("suites", nargs="*")
    ap.add_argument("--root", default=str(Path(__file__).resolve().parent.parent))
    ap.add_argument("-v", "--verbose", action="store_true", help="also list every passing test by name")
    ap.add_argument("--quiet", action="store_true", help="the default; kept for older callers")
    ap.add_argument("-j", "--jobs", type=int, default=min(12, os.cpu_count() or 1), help="suites run at once")
    a = ap.parse_args()
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import lowprio
    lowprio.lower()  # the game first (tools/lowprio.py)
    try:
        import lupa.lua51  # noqa: F401
    except ImportError:
        print('lupa is missing: pip install "lupa>=2"')
        return NO_LUA
    root = Path(a.root)
    suites = a.suites or sorted(p.stem[5:] for p in (root / "tests").glob("test_*.lua"))
    total, fails = 0, []
    verbose = a.verbose and not a.quiet
    if a.jobs > 1 and len(suites) > 1:
        order = sorted(suites, key=lambda s: SLOW.index(s) if s in SLOW else len(SLOW))
        with ProcessPoolExecutor(max_workers=a.jobs) as ex:
            results = {s: r for s, *r in ex.map(_worker, [(str(root), s, verbose) for s in order])}
        for suite in suites:
            n, f, out = results[suite]
            sys.stdout.write(out)
            total += n
            fails += f
            print("%-10s %d tests, %d failed" % (suite, n, len(f)))
    else:
        for suite in suites:
            n, f = run_suite(root, suite, verbose)
            total += n
            fails += f
            print("%-10s %d tests, %d failed" % (suite, n, len(f)))
    print("TOTAL %d tests, %d failed" % (total, len(fails)))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
