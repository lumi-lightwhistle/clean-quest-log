"""The golden files (RESTRUCTURE-PLAN.md 5.1): the frame tree of 12 states (tests/golden/<state>.txt, built by
tests/test_golden.lua) and the dispatch trace (tests/golden/dispatch.trace, built by tests/test_dispatch.lua). Every
restructure step must leave them byte for byte; the golden and dispatch suites check that on every test run.

Usage: python tools/golden.py [name ...]            compare today's code with the files and print each difference
       python tools/golden.py --update [name ...]   rewrite the files from today's code: only for a deliberate new
                                                    baseline (say so in docs/STATUS.md), never to make a step pass
       python tools/golden.py --list                the names: the 12 states, then "dispatch"
No names = all of them. Exit 0 when everything matches (or was written), 1 otherwise, 77 when lupa is missing.
"""
import argparse
import difflib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOLDEN = ROOT / "tests" / "golden"
NO_LUA = 77
MAX_DIFF = 60  # diff lines printed per file


def runtime(root, suite):
    """A fresh Lua 5.1 state with the stub, the harness and one suite loaded; strings stay bytes."""
    from lupa import lua51
    lua = lua51.LuaRuntime(unpack_returned_tuples=True, encoding=None)
    lua.globals().CQL_ROOT = root.as_posix().encode("utf-8")
    for name in ("wow.lua", "harness.lua", suite):
        lua.execute((root / "tests" / name).read_bytes())
    return lua


def states(root):
    lua = runtime(root, "test_golden.lua")
    return [n.decode("utf-8") for n in lua.eval(b"GOLDEN.order").values()]


def build(root, name):
    """(file path, bytes) for one name."""
    if name == "dispatch":
        lua = runtime(root, "test_dispatch.lua")
        return GOLDEN / "dispatch.trace", lua.eval(b"function() return DISPATCH.Trace() end")()
    lua = runtime(root, "test_golden.lua")
    dump = lua.eval(b"function(n) return (GOLDEN.Build(n)) end")(name.encode("utf-8"))
    return GOLDEN / (name + ".txt"), dump


def diff(path, old, new):
    a = old.decode("utf-8", "replace").splitlines()
    b = new.decode("utf-8", "replace").splitlines()
    out = list(difflib.unified_diff(a, b, "kept/" + path.name, "now/" + path.name, n=1, lineterm=""))
    shown = out[:MAX_DIFF]
    if len(out) > MAX_DIFF:
        shown.append("... %d more diff lines" % (len(out) - MAX_DIFF))
    return shown


def main():
    ap = argparse.ArgumentParser(description="Compare or rewrite the golden frame trees and the dispatch trace.")
    ap.add_argument("names", nargs="*")
    ap.add_argument("--update", action="store_true", help="rewrite the files from today's code")
    ap.add_argument("--list", action="store_true", help="list the names")
    a = ap.parse_args()
    try:
        import lupa.lua51  # noqa: F401
    except ImportError:
        print('lupa is missing: pip install "lupa>=2"')
        return NO_LUA
    every = states(ROOT) + ["dispatch"]
    if a.list:
        print("\n".join(every))
        return 0
    unknown = [n for n in a.names if n not in every]
    if unknown:
        print("unknown: %s (python tools/golden.py --list)" % ", ".join(unknown))
        return 1
    bad = 0
    for name in a.names or every:
        path, data = build(ROOT, name)
        rel = path.relative_to(ROOT).as_posix()
        if a.update:
            path.parent.mkdir(parents=True, exist_ok=True)
            old = path.read_bytes() if path.exists() else None
            path.write_bytes(data)
            print("%-18s %s (%d lines)" % (name, "unchanged" if old == data else "written", data.count(b"\n")))
            continue
        if not path.exists():
            print("%-18s MISSING %s (python tools/golden.py --update %s)" % (name, rel, name))
            bad += 1
            continue
        old = path.read_bytes()
        if old == data:
            print("%-18s same" % name)
            continue
        bad += 1
        print("%-18s DIFFERS from %s" % (name, rel))
        for line in diff(path, old, data):
            print("  " + line)
    if not a.update:
        print("golden: %s" % ("%d of %d differ" % (bad, len(a.names or every)) if bad else "all same"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
