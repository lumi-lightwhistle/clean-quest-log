"""The golden files: each state's frame tree (tests/golden/<state>.txt, built by tests/test_golden.lua: the first state
whole, each other as what differs from it), the dispatch trace (dispatch.trace, built by tests/test_dispatch.lua) and what
each area says it is made of (parts.txt, built by tests/test_parts.lua). Those three suites compare every byte on every run.

Usage: python tools/golden.py [name ...]            print what differs between the files and today's code
       python tools/golden.py --update [name ...]   rewrite the files from today's code: only for a deliberate new
                                                    baseline (say so in docs/STATUS.md), never to make a step pass.
                                                    `git diff tests/golden` then says what the change did, part by part
No names = all of them: the states, then "dispatch" and "parts". A change to a part every state has shows once, in the first state.
Exit 0 when everything matches (or was written), 1 otherwise, 77 when lupa is missing.
"""
import argparse
import difflib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GOLDEN = ROOT / "tests" / "golden"
NO_LUA = 77
MAX_DIFF = 60  # diff lines printed per file
RECORDS = {"dispatch": ("dispatch.trace", "test_dispatch.lua", b"DISPATCH.Trace"),  # besides the states: file, suite, what writes it
           "parts": ("parts.txt", "test_parts.lua", b"PARTS.Record")}


def runtime(suite):
    """A fresh Lua 5.1 state with the stub, the harness and one suite loaded; strings stay bytes."""
    from lupa import lua51
    lua = lua51.LuaRuntime(unpack_returned_tuples=True, encoding=None)
    lua.globals().CQL_ROOT = ROOT.as_posix().encode("utf-8")
    for name in ("wow.lua", "harness.lua", suite):
        lua.execute((ROOT / "tests" / name).read_bytes())
    return lua


def record(name, first=None):
    """A state's file as today's code writes it, given the first state's text (none: it is the first)."""
    return runtime("test_golden.lua").eval(b"GOLDEN.Record")(name.encode("utf-8"), first)


def diff(path, old, new):
    a = old.decode("utf-8", "replace").splitlines()
    b = new.decode("utf-8", "replace").splitlines()
    out = list(difflib.unified_diff(a, b, "kept/" + path.name, "now/" + path.name, n=1, lineterm=""))
    if len(out) > MAX_DIFF:
        out[MAX_DIFF:] = ["... %d more diff lines" % (len(out) - MAX_DIFF)]
    return out


def main():
    ap = argparse.ArgumentParser(description="Compare or rewrite the golden frame trees, the dispatch trace and the areas' parts.")
    ap.add_argument("names", nargs="*")
    ap.add_argument("--update", action="store_true", help="rewrite the files from today's code")
    a = ap.parse_args()
    try:
        import lupa.lua51  # noqa: F401
    except ImportError:
        print('lupa is missing: pip install "lupa>=2"')
        return NO_LUA
    states = [n.decode("utf-8") for n in runtime("test_golden.lua").eval(b"GOLDEN.order").values()]
    every = states + list(RECORDS)
    unknown = [n for n in a.names if n not in every]
    if unknown:
        print("unknown: %s (there are %s)" % (", ".join(unknown), ", ".join(every)))
        return 1
    first, bad = record(states[0]), 0
    for name in a.names or every:
        file, suite, call = RECORDS.get(name, (name + ".txt", None, None))
        path = GOLDEN / file
        data = runtime(suite).eval(call)() if suite else first if name == states[0] else record(name, first)
        old = path.read_bytes() if path.exists() else None
        if a.update:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        said = "same" if old == data else "written" if a.update else "MISSING" if old is None else "DIFFERS"
        print("%-18s %s" % (name, said))
        if said in ("MISSING", "DIFFERS"):
            bad += 1
            print("\n".join("  " + line for line in diff(path, old or b"", data)))
    if not a.update:
        print("golden: %s" % ("%d of %d differ" % (bad, len(a.names or every)) if bad else "all same"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
