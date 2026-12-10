"""Runs the offline tests: every test of every suite (tests/test_*.lua) in a fresh Lua 5.1 state from lupa.

Usage: python tools/runtests.py [suite ...] [-v] [--root DIR]

Quiet by default: one line per suite, the total, and every failure with its error. -v also lists each passing test
by name. --quiet is still accepted (it is the default now; tools/break_check.py passes it).

Each test gets its own Lua state: tests/wow.lua (the stand-in WoW API), tests/harness.lua, the suite file, then the
test function. Exit code 0 when everything passes, 1 when a test fails, 77 when lupa is missing.
"""
import argparse
import sys
from pathlib import Path

NO_LUA = 77


def state(root, suite):
    from lupa import lua51
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    g = lua.globals()
    g.CQL_ROOT = root.as_posix()
    for name in ("wow.lua", "harness.lua"):
        lua.execute((root / "tests" / name).read_text(encoding="utf-8"))
    lua.execute((root / "tests" / ("test_%s.lua" % suite)).read_text(encoding="utf-8"))
    return lua


def run_suite(root, suite, verbose=False):
    names = list(state(root, suite).globals().T.order.values())
    failed = []
    for name in names:
        lua = state(root, suite)
        ok, err = lua.eval("function(name) local ok, err = pcall(T.tests[name]) return ok, tostring(err) end")(name)
        if not ok:
            failed.append((name, err))
            print("  FAIL %s / %s\n       %s" % (suite, name, err))
        elif verbose:
            print("  ok   %s / %s" % (suite, name))
    return len(names), failed


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("suites", nargs="*")
    ap.add_argument("--root", default=str(Path(__file__).resolve().parent.parent))
    ap.add_argument("-v", "--verbose", action="store_true", help="also list every passing test by name")
    ap.add_argument("--quiet", action="store_true", help="the default; kept for older callers")
    a = ap.parse_args()
    try:
        import lupa.lua51  # noqa: F401
    except ImportError:
        print('lupa is missing: pip install "lupa>=2"')
        return NO_LUA
    root = Path(a.root)
    suites = a.suites or sorted(p.stem[5:] for p in (root / "tests").glob("test_*.lua"))
    total, fails = 0, []
    for suite in suites:
        n, f = run_suite(root, suite, a.verbose and not a.quiet)
        total += n
        fails += f
        print("%-10s %d tests, %d failed" % (suite, n, len(f)))
    print("TOTAL %d tests, %d failed" % (total, len(fails)))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
