"""The golden files (docs/history/RESTRUCTURE-PLAN.md 5.1): each state's frame tree (tests/golden/<state>.txt, built by
tests/test_golden.lua) and the dispatch trace (tests/golden/dispatch.trace, built by tests/test_dispatch.lua). Every
restructure step must leave them byte for byte; the golden and dispatch suites check that on every test run.

Usage: python tools/golden.py [name ...]            compare today's code with the files and print each difference
       python tools/golden.py --update [name ...]   rewrite the files from today's code: only for a deliberate new
                                                    baseline (say so in docs/STATUS.md), never to make a step pass
       python tools/golden.py --remap [name ...]    compare by object, not by line: objects are matched across the
                                                    two dumps (creation numbers shift when one is added or removed),
                                                    then only objects removed, added or changed are listed. For a
                                                    named rebaseline: its list may hold nothing but the named objects
       python tools/golden.py --list                the names: the 10 states, then "dispatch"
       python tools/golden.py --stored [REV [REV2]] the stored frame trees by object, as --remap lists them, against
                                                    REV (default HEAD), or REV against REV2: to review a baseline
                                                    after --update (or a past commit's); git only, no Lua. A file
                                                    whose bytes differ with no object changed says so
No names = all of them. Exit 0 when everything matches (or was written), 1 otherwise, 77 when lupa is missing; --stored
exits 0 once it has listed them (the golden suite still compares every byte).
"""
import argparse
import difflib
import re
import subprocess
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


REF = re.compile(rb"#(\d+)")


def objects(data):
    """{number: line without its number} and the numbers in order, for a frame-tree dump."""
    out, order = {}, []
    for line in data.splitlines():
        m = re.match(rb"(\d+) (.*)", line)
        if m:
            out[int(m.group(1))] = m.group(2)
            order.append(int(m.group(1)))
    return out, order


def remap(old, new):
    """(removed, added, changed): lines of objects matched by their line with references reduced to the target's kind,
    aligned in order; a matched pair whose references don't map onto each other counts as changed."""
    a, ao = objects(old)
    b, bo = objects(new)

    def shape(objs, n):
        return REF.sub(lambda m: b"#" + objs.get(int(m.group(1)), b"?").split(b" ", 1)[0], objs[n])

    sm = difflib.SequenceMatcher(None, [shape(a, n) for n in ao], [shape(b, n) for n in bo], autojunk=False)
    pairs, removed, added = {}, [], []
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        if op == "equal":
            pairs.update(zip(ao[i1:i2], bo[j1:j2]))
        else:
            removed += [(n, a[n]) for n in ao[i1:i2]]
            added += [(n, b[n]) for n in bo[j1:j2]]
    back = set(pairs.values())
    changed = []
    for x, y in pairs.items():
        # a reference to an object that was itself removed or added is reported there, not here
        mine = REF.sub(lambda m: b"#%d" % pairs[int(m.group(1))] if int(m.group(1)) in pairs else b"#?", a[x])
        theirs = REF.sub(lambda m: m.group(0) if int(m.group(1)) in back else b"#?", b[y])
        if mine != theirs:
            changed.append((x, y, a[x], b[y]))
    return removed, added, changed


def show_remap(name, old, new):
    removed, added, changed = remap(old, new)
    print("%-18s %d removed, %d added, %d changed" % (name, len(removed), len(added), len(changed)))
    for n, line in removed[:MAX_DIFF]:
        print("  - %d %s" % (n, line.decode("utf-8", "replace")))
    for n, line in added[:MAX_DIFF]:
        print("  + %d %s" % (n, line.decode("utf-8", "replace")))
    for x, y, l1, l2 in changed[:MAX_DIFF]:
        print("  ~ %d->%d %s\n           %s" % (x, y, l1.decode("utf-8", "replace"), l2.decode("utf-8", "replace")))
    return bool(removed or added or changed)


def git(*args):
    return subprocess.run(["git", "--no-pager", *args], cwd=ROOT, capture_output=True, check=True).stdout


def stored(revs):
    """--stored: each stored frame tree that differs between REV and the working tree (or REV2), by object."""
    base, tip = (revs + ["HEAD"])[0], (revs[1:] or [None])[0]
    scope = "tests/golden/*.txt"
    out = git("diff", "--no-renames", "--name-status", "-z", base, *([tip] if tip else []), "--", scope).split(b"\0")
    files = [(st.decode(), path.decode("utf-8")) for st, path in zip(out[::2], out[1::2]) if path]
    if not tip:  # a new state not yet added to git
        files += [("A", p) for p in git("ls-files", "-z", "--others", "--exclude-standard", "--", scope).decode(
            "utf-8").split("\0") if p]
    for status, path in files:
        old = b"" if status == "A" else git("show", "%s:%s" % (base, path))
        new = b"" if status == "D" else git("show", "%s:%s" % (tip, path)) if tip else (ROOT / path).read_bytes()
        if not show_remap(Path(path).stem, old, new) and old != new:
            print("  its bytes differ with no object changed: python tools/golden.py %s shows the lines" % Path(path).stem)
    print("golden --stored: %d of the stored frame trees differ from %s" % (len(files), base) + (" in %s" % tip if tip
                                                                                                 else ""))
    return 0


def main():
    ap = argparse.ArgumentParser(description="Compare or rewrite the golden frame trees and the dispatch trace.")
    ap.add_argument("names", nargs="*")
    ap.add_argument("--update", action="store_true", help="rewrite the files from today's code")
    ap.add_argument("--list", action="store_true", help="list the names")
    ap.add_argument("--remap", action="store_true", help="compare by matched object instead of by line")
    ap.add_argument("--stored", nargs="*", metavar="REV", help="the stored files by object against REV (git, no Lua)")
    a = ap.parse_args()
    if a.stored is not None:
        return stored(a.stored[:2])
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
    bad, seen = 0, {}  # seen: a diff's changed lines -> the first state that showed them (printed once)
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
        if a.remap and name != "dispatch":
            bad += show_remap(name, old, data)
            continue
        if old == data:
            print("%-18s same" % name)
            continue
        bad += 1
        lines = diff(path, old, data)
        key = tuple(ln for ln in lines if ln[:1] in "+-" and not ln.startswith(("+++", "---")))
        if key in seen:
            print("%-18s DIFFERS from %s: the same changed lines as %s" % (name, rel, seen[key]))
            continue
        seen[key] = name
        print("%-18s DIFFERS from %s" % (name, rel))
        for line in lines:
            print("  " + line)
    if not a.update:
        print("golden: %s" % ("%d of %d differ" % (bad, len(a.names or every)) if bad else "all same"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
