"""Runs the offline tests (tests/test_*.lua) and plants their deliberate mistakes, each in a fresh Lua 5.1 state from lupa: the
stand-in WoW API (tests/wow.lua), tests/harness.lua, the suite, then one test.

A mistake is a line under the test that must notice it: T.catches("a text of the add-on", "the text in its place"). The text,
found exactly once in the add-on's Lua, is changed in memory and that one test runs again: it must fail, on more than a
"fixture" check, and the add-on must still load. Every suite has at least one, so each has been seen to fail.

Usage: python tools/runtests.py [suite ...] [-v] [-j N] [--root DIR] | --self-test

Prints every failure and one total (a line per suite too when suites are named); -v also lists each passing test and what each
mistake tripped. Exit code 0 when everything passes, 1 when something fails, 77 when lupa is missing.
"""
import argparse
import re
import sys
import tempfile
import time
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lowprio  # noqa: E402

NO_LUA = 77
ENDS = 30  # seconds of its own work, not of waiting for a busy processor, then it is stopped: a test, or a mistake's endless loop
ENDLESS = "still running after"
LOADFILE = """
local files, orig, spent = CQL_BC, loadfile, CQL_SPENT
local ends = spent() + %d
loadfile = function(p) local b = files[p] if b then return loadstring(b, '@' .. p) end return orig(p) end
debug.sethook(function() if spent() > ends then error('%s %d s', 0) end end, '', 1e7)
"""
RUN = """function(name)
    local ok, err = pcall(T.tests[name])
    if ok then ok, err = pcall(T.AfterTest) end
    return not ok and tostring(err) or nil
end"""
# With a mistake planted, the add-on still loads and logs in (else any test fails, and proves nothing).
LOADS = """function()
    T.MockLog()
    T.FakeQuestie()
    local ok, err = pcall(T.Load, { cdb = { selected = 6184, drawerWant = true } })
    return not (ok and T.ns.frame) and tostring(err) or nil
end"""
OWN = re.compile(r"tests/\w+\.lua:\d+: (fixture)?")  # the error of a test's own check, or of a fixture's
_ADDON = {}  # root: ({path: its text}, {path: its bytecode}) of the .toc's Lua files
_TESTS = {}  # (root, name): the bytecode of tests/<name>


def dump(text, path):
    """A file compiled, or (None, why not). The chunk's name stays "@path", so errors keep file:line."""
    from lupa import lua51
    lua = lua51.LuaRuntime(unpack_returned_tuples=True, encoding=None)
    f = lua.eval("function(s, p) local f, err = loadstring(s, '@' .. p) return f and string.dump(f), err end")
    code, err = f(text.encode("utf-8"), path.encode("utf-8"))
    return code, err and err.decode("utf-8", "replace")


def addon(root):
    """The add-on's texts and bytecode, read and compiled once per process: compiling is half the CPU of a run."""
    if root not in _ADDON:
        lines = (root / "CleanQuestLog.toc").read_text(encoding="utf-8").splitlines()
        names = [ln.strip().replace("\\", "/") for ln in lines if ln.strip().endswith(".lua") and not ln.startswith("#")]
        texts = {"%s/%s" % (root.as_posix(), n): (root / n).read_bytes().decode("utf-8") for n in names}
        _ADDON[root] = texts, {p: dump(t, p)[0] for p, t in texts.items()}
    return _ADDON[root]


def load(lua, root, name):
    """Runs tests/<name> in the state: read and compiled once per process, and its errors name it and the line."""
    if (root, name) not in _TESTS:
        code, err = dump((root / "tests" / name).read_text(encoding="utf-8"), "tests/" + name)
        if not code:
            raise SystemExit(err)
        _TESTS[root, name] = code
    lua.eval("function(code) loadstring(code)() end")(_TESTS[root, name])


def base(root, planted=None, ends=ENDS):
    """A fresh Lua state with the stub and the harness, no suite yet; planted: {path: bytecode} in the add-on's place."""
    from lupa import lua51
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    g = lua.globals()
    g.CQL_ROOT = root.as_posix()
    for name in ("wow.lua", "harness.lua"):
        load(lua, root, name)
    g.CQL_BC = lua.table_from({**addon(root)[1], **(planted or {})})
    g.CQL_SPENT = time.process_time  # os.clock is the wall's on Windows
    lua.execute(LOADFILE % (ends, ENDLESS, ends))
    return lua


def state(root, suite, planted=None, ends=ENDS):
    lua = base(root, planted, ends)
    load(lua, root, "test_%s.lua" % suite)
    return lua


def run(lua, test):
    """The test's error, or None. Its text may hold half a letter (a name cut in the middle)."""
    try:
        return lua.eval(RUN)(test)
    except UnicodeDecodeError as e:
        return e.object.decode("utf-8", "replace")


def listing(root, suite):
    """The suite's tests, and its mistakes: (the test's name, old, new, line)."""
    T = state(root, suite).globals().T
    return list(T.order.values()), [tuple(m.values()) for m in T.mistakes.values()]


def nearest(texts, old):
    """Where the add-on has the line most like a text it no longer holds: the most of its words, rare ones first."""
    words, best = set(re.findall(r"\w+", old)), (0, "")
    everything = "\n".join(texts.values())
    worth = {w: 1 / (1 + everything.count(w)) for w in words}
    for path, text in texts.items():
        for i, line in enumerate(text.split("\n"), 1):
            score = sum(worth[w] for w in words & set(re.findall(r"\w+", line)))
            if score > best[0]:
                best = score, "%s:%d %s" % ("/".join(path.split("/")[-3:]), i, line.strip())
    return best[1]


def change(root, old, new):
    """(problem or None, {path: bytecode}): the add-on's one place that says old, saying new."""
    texts, _ = addon(root)
    files = [p for p, t in texts.items() if old in t]
    n = sum(texts[p].count(old) for p in files)
    if n != 1:
        near = "" if n else "; nearest: " + nearest(texts, old)
        return "%r is in the add-on's Lua %d times, not once%s" % (old, n, near), None
    code, err = dump(texts[files[0]].replace(old, new), files[0])
    if not code:
        return "with %r it is no longer Lua: %s" % (new, err), None
    return None, {files[0]: code}


def plant(root, test, suite, old, new, ends=ENDS):
    """(problem or None, what noticed it): the mistake planted and its test run."""
    problem, planted = change(root, old, new)
    if problem:
        return problem, ""
    err = run(state(root, suite, planted, ends), test)
    if err is None:
        return "%r for %r: the test doesn't notice" % (new, old), ""
    if err.startswith(ENDLESS):
        return "%r for %r: it never ends; take a mistake that does" % (new, old), ""
    own = OWN.match(err)
    if own and own[1]:
        return "%r for %r: only a fixture check notices: %s" % (new, old, err), ""
    if not own:  # not one of the test's own checks: is it the test, or the whole add-on?
        broken = base(root, planted).eval(LOADS)()
        if broken:
            return "%r for %r: the add-on doesn't load any more, which proves nothing: %s" % (new, old, broken), ""
    return None, err.split("\n")[0]


def job(args):
    """In a worker: a suite's listing (and why it doesn't load, or None), one test (its error or None), or one mistake."""
    kind, root, suite, *rest = args
    if kind == "list":
        from lupa import lua51
        try:
            return (*listing(root, suite), None)
        except (lua51.LuaError, OSError) as e:
            return [], [], str(e)
    if kind == "test":
        return run(state(root, suite), *rest)
    return plant(root, rest[0], suite, *rest[1:3])


SAMPLE = {"CleanQuestLog.toc": "A.lua\n", "tests/wow.lua": "", "A.lua": """local _, ns = ...
function ns.Start() return {} end
function ns.Add(a, b) return a + b end
function ns.Count(n) local i = 0 while i < n do i = i + 1 end return i end
""", "tests/harness.lua": """
T = { tests = {}, order = {}, mistakes = {}, AfterTest = function() end, MockLog = function() end, FakeQuestie = function() end }
function T.test(name, fn) T.tests[name] = fn T.order[#T.order + 1] = name end
function T.catches(old, new) T.mistakes[#T.mistakes + 1] = { T.order[#T.order], old, new, 1 } end
function T.eq(got, want, what) if got ~= want then error(what .. ": expected " .. want .. ", got " .. got, 2) end end
function T.Load() T.ns = {} loadfile(CQL_ROOT .. "/A.lua")("", T.ns) T.ns.frame = T.ns.Start() return T.ns end
""", "tests/test_a.lua": """T.test("a sum", function()
local ns = T.Load()
T.eq(ns.Count(3), 3, "fixture: counted")
T.eq(ns.Add(1, 2), 3, "added")
end)
T.catches("a + b", "a - b") T.catches("a + b", "b + a") T.catches("local i = 0", "local i = 4")
T.catches("i = i + 1 end", "end") T.catches("return {}", "error('no')") T.catches("a * b", "0")
T.test("wrong", function() T.eq(1, 2, "one") end)
"""}


def self_test():
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp).resolve()
        for name, text in SAMPLE.items():
            (root / name).parent.mkdir(exist_ok=True)
            (root / name).write_text(text, encoding="utf-8", newline="\n")
        names, mistakes = listing(root, "a")
        got = [run(state(root, "a"), name) or "ok" for name in names]
        for name, old, new, _ in mistakes:
            problem, noticed = plant(root, name, "a", old, new, ends=1)
            got.append(problem or noticed)
    want = ["ok", "tests/test_a.lua:8: one: expected 2, got 1", "tests/test_a.lua:4: added: expected 3, got -1", "the test doesn't notice",
            "only a fixture check notices", "it never ends", "the add-on doesn't load any more", "0 times, not once"]
    bad = ["%r, not %r" % (g, w) for g, w in zip(got, want) if w not in g]
    if len(got) != len(want):
        bad.append("%d outcomes, not %d" % (len(got), len(want)))
    print("\n".join(["FAIL " + b for b in bad] + ["runtests self-test: %s" % ("FAILED" if bad else "ok")]))
    return 1 if bad else 0


def main():
    ap = argparse.ArgumentParser(description="The offline tests, and the mistakes they must notice.")
    ap.add_argument("suites", nargs="*")
    ap.add_argument("--root", default=str(Path(__file__).resolve().parent.parent))
    ap.add_argument("-v", "--verbose", action="store_true", help="also list each passing test and what each mistake tripped")
    ap.add_argument("-j", "--jobs", type=int, default=lowprio.WORKERS, help="worker processes")
    ap.add_argument("--self-test", action="store_true", help="on a made-up add-on")
    a = ap.parse_args()
    lowprio.lower()  # the game first (tools/lowprio.py)
    try:
        import lupa.lua51  # noqa: F401
    except ImportError:
        print('lupa is missing: pip install "lupa>=2"')
        return NO_LUA
    if a.self_test:
        return self_test()
    root = Path(a.root).resolve()
    suites = a.suites or sorted(p.stem[5:] for p in (root / "tests").glob("test_*.lua"))
    with ProcessPoolExecutor(a.jobs, initializer=lowprio.lower) as ex:
        lists = list(ex.map(job, [("list", root, s) for s in suites]))
        tests = [("test", root, s, n) for s, (names, _, _) in zip(suites, lists) for n in names]
        mistakes = [("mistake", root, s, *m) for s, (_, ms, _) in zip(suites, lists) for m in ms]
        both = list(ex.map(job, tests + mistakes))
    failed, missed, tally = 0, 0, {s: [0, 0, 0, 0] for s in suites}
    for (_, _, suite, name), err in zip(tests, both):
        tally[suite][0] += 1
        if err is not None:
            failed, tally[suite][1] = failed + 1, tally[suite][1] + 1
            print("  FAIL %s / %s\n       %s" % (suite, name, err))
        elif a.verbose:
            print("  ok   %s / %s" % (suite, name))
    for (_, _, suite, name, _, _, line), (problem, note) in zip(mistakes, both[len(tests):]):
        tally[suite][2] += 1
        if problem:
            missed, tally[suite][3] = missed + 1, tally[suite][3] + 1
            print("  FAIL %s / the mistake on tests/test_%s.lua:%d (%s)\n       %s" % (suite, suite, line, name, problem))
        elif a.verbose:
            print("  ok   %s / line %d noticed: %s" % (suite, line, note))
    for s, (_, _, err) in zip(suites, lists):
        if err:
            failed += 1
            print("  FAIL %s doesn't load: %s" % (s, err))
        elif not tally[s][2]:
            missed += 1
            print("  FAIL %s / no T.catches under any test: nothing shows this suite can fail" % s)
        if a.suites:
            print("%-10s %d tests, %d failed; %d mistakes, %d missed" % (s, *tally[s]))
    print("TOTAL %d tests, %d failed; %d mistakes, %d missed" % (len(tests), failed, len(mistakes), missed))
    return 1 if failed or missed else 0


if __name__ == "__main__":
    sys.exit(main())
