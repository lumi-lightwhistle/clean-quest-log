"""Which lines of the add-on would no test miss? Each line is taken out in turn, each condition made always true and always false, and the
tests that run it run again: what none of them notices is listed. By hand, for the lines a change touches, once it has its tests.

Usage: python tools/unmissed.py                         the add-on's lines changed since the last commit
       python tools/unmissed.py FILE[:FIRST-LAST] ...   a file (UI/Map/MapDock.lua), or these lines of it
       python tools/unmissed.py --self-test             on a made-up add-on

A line listed is a question, not a mistake. It is one of these:
- a rule without its test: write the test, its mistake under it (docs/testing.md);
- code nothing needs: take it out;
- a guard for what the stand-in game never does, or work only the eye or the clock would miss: leave it.
So it fails nothing, and no test is written only to quieten it.

Every test of every suite runs once first, to see which functions of these files it calls: only those can miss a line of them.
"""
import argparse
import re
import subprocess
import sys
import tempfile
import time
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_lua  # noqa: E402
import lowprio  # noqa: E402
import runtests  # noqa: E402
from prereview import blank_comments  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
HEAD = re.compile(r"\bfunction\b[^()\n\"]*\([^()]*\)")
CONDITION = re.compile(r"^(\s*(?:else)?if )(.*)( then\b.*)$")


def functions(text, path):
    """[(first line, last line, its own lines of code)] of a file's functions; the file itself is from 0."""
    parts = []
    check_lua.Reader(runtests.dump(text, path)[0]).function([], parts)
    return parts


def marked(text, path):
    """The file's bytecode with each function noting its call, by its first line, in the global CALLED."""
    out, end = [], 0
    for m in HEAD.finditer(blank_comments(text)):
        out += [text[end:m.end()], ' CALLED["%s:%d"]=true;' % (path, text.count("\n", 0, m.start()) + 1)]
        end = m.end()
    code, err = runtests.dump("".join(out) + text[end:], path)
    if not code:
        raise SystemExit("%s can't be marked: %s" % (path, err))
    return code


def changes(text, path, wanted=None):
    """[(line, what is done to it, the file's bytecode then)]: those that leave it Lua. wanted: these lines alone."""
    lines, out = text.split("\n"), []
    for i, line in enumerate(lines):
        if not line.strip() or line.lstrip().startswith("--") or (wanted is not None and i + 1 not in wanted):
            continue
        m = CONDITION.match(line)
        tries = [("always true", m[1] + "true" + m[3]), ("always false", m[1] + "false" + m[3])] if m else [("taken out", "")]
        for what, new in tries:
            code, _ = runtests.dump("\n".join([*lines[:i], new, *lines[i + 1:]]), path)
            if code:
                out.append((i + 1, what, code))
    return out


def called(job):
    """In a worker: a test as the add-on is: (its error, the functions of these files it calls, how long it takes)."""
    root, suite, test, files = job
    lua = runtests.state(root, suite, files)
    lua.execute("CALLED = {}")
    t = time.perf_counter()
    err = runtests.run(lua, test)
    return err, list(lua.globals().CALLED.keys()), time.perf_counter() - t


def noticed(job):
    """In a worker: the first of these tests that fails with the file so changed, or None."""
    root, path, code, tests = job
    return next((t for t, ends in tests if runtests.run(runtests.state(root, t[0], {path: code}, ends), t[1])), None)


def unmissed(root, files):
    """({file: [(line, what)]} of the changes no test notices, how many changes, how many tests). files: {file: its lines, or None}"""
    paths = {rel: "%s/%s" % (root.as_posix(), rel) for rel in files}
    texts = {rel: runtests.addon(root)[0][p] for rel, p in paths.items()}
    tries = {rel: changes(texts[rel], paths[rel], wanted) for rel, wanted in files.items()}
    if not any(tries.values()):
        return {}, 0, 0
    suites = sorted(p.stem[5:] for p in (root / "tests").glob("test_*.lua"))
    with ProcessPoolExecutor(lowprio.WORKERS, initializer=lowprio.lower) as ex:
        tests = [(s, t) for s, names in zip(suites, ex.map(names_of, [(root, s) for s in suites])) for t in names]
        marks = {p: marked(texts[rel], p) for rel, p in paths.items()}
        runs = list(ex.map(called, [(root, s, t, marks) for s, t in tests], chunksize=4))
        broken = ["%s / %s" % t for t, (err, _, _) in zip(tests, runs) if err]
        if broken:
            raise SystemExit("these fail as the add-on is (python tools/runtests.py): " + "; ".join(broken[:5]))
        took, by, near = {t: s for t, (_, _, s) in zip(tests, runs)}, defaultdict(set), defaultdict(float)
        for t, (_, keys, _) in zip(tests, runs):
            for key in keys:
                by[key].add(t)
        todo, left, n = [], defaultdict(list), 0
        for rel, them_all in tries.items():
            parts = functions(texts[rel], paths[rel])
            of = {first: by["%s:%d" % (paths[rel], first)] for first, _, _ in parts if first}
            for first, them in of.items():  # a test that calls what few others do is this file's own: tried first
                for t in them:
                    near[t] = max(near[t], 1 / len(them))
            for line, what, code in them_all:
                n += 1
                inside = [first for first, _, own in parts if line in own]  # the functions with code there; 0: run as the file loads
                who = set(tests) if 0 in inside or not inside else of[max(inside)]
                if who:
                    todo.append((rel, line, what, code, who))
                else:
                    left[rel].append((line, "no test runs it"))
        size, hits = 6, defaultdict(int)  # hits: how many changes each test, and each suite, has noticed
        while todo:  # a few of its tests for each change, then more for those still unnoticed: the ones that noticed the most so far first
            jobs, rest = [], []
            for rel, line, what, code, who in todo:
                now = sorted(who, key=lambda t: (-hits[t], -near[t], -hits[t[0]], took[t]))[:size]
                timed = [(t, 5 + 10 * took[t]) for t in now]  # one sent round and round is stopped then: noticed
                jobs += [(len(rest), (root, paths[rel], code, timed[a:a + 12])) for a in range(0, len(now), 12)]
                rest.append((rel, line, what, code, who - set(now)))
            found = set()
            for (k, _), t in zip(jobs, ex.map(noticed, [j for _, j in jobs])):
                if t:
                    found.add(k)
                    hits[t] += 1
                    hits[t[0]] += 1
            todo, size = [c for k, c in enumerate(rest) if k not in found and c[4]], size * 4
            for k, (rel, line, what, _, who) in enumerate(rest):
                if k not in found and not who:
                    left[rel].append((line, what))
    return {rel: sorted(set(hits)) for rel, hits in left.items()}, n, len(tests)


def names_of(job):
    return runtests.listing(*job)[0]


def changed():
    """{file: the lines changed since the last commit} of the .toc's files; a new file whole."""
    def git(*args):
        return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, check=True).stdout.decode("utf-8", "replace")
    out, at = {}, None
    for line in git("diff", "-U0", "HEAD", "--", "*.lua").splitlines():
        if line.startswith("+++ "):
            at = line[6:]
        m = re.match(r"@@ -\S+ \+(\d+)(?:,(\d+))? @@", line)
        if m:
            out.setdefault(at, set()).update(range(int(m[1]), int(m[1]) + int(m[2] or 1)))
    out.update({rel: None for rel in git("ls-files", "-o", "--exclude-standard", "--", "*.lua").splitlines()})
    return out


def report(files, n, tests, took):
    out = []
    for rel, hits in files.items():
        text = (ROOT / rel).read_text(encoding="utf-8").split("\n")
        out.append(rel)
        whats = defaultdict(list)
        for line, what in hits:
            whats[line].append(what)
        for line, them in sorted(whats.items()):
            out.append("  L%d %s: %s" % (line, ", ".join(dict.fromkeys(them)), text[line - 1].strip()[:110]))
    many = sum(len({line for line, _ in hits}) for hits in files.values())
    if not n:
        return ["no line of code among them"]
    return out + ["%d changes tried with %d tests in %.0f s: %s" % (n, tests, took, "%d lines no test would miss. A rule without a test, code nothing "
                                                                     "needs, or a guard to leave: see --help" % many if many else "each is noticed")]


SAMPLE = {"CleanQuestLog.toc": "A.lua\n", "tests/wow.lua": "", "tests/harness.lua": """
T = { tests = {}, order = {}, mistakes = {}, AfterTest = function() end }
function T.test(name, fn) T.tests[name] = fn T.order[#T.order + 1] = name end
function T.Load() loadfile(CQL_ROOT .. "/A.lua")() end
""", "tests/test_a.lua": """
T.test("a sum", function() T.Load() assert(add(1, 2) == 3) end)
T.test("no more than ten", function() T.Load() assert(add(9, 9) == TEN) end)
""", "A.lua": """TEN = 10
function add(a, b)
    local sum = a + b
    if sum > TEN then
        sum = TEN
    end
    local spare = 1
    return sum
end

function never(a)
    if a then return a end
end
"""}


def self_test():
    with tempfile.TemporaryDirectory() as tmp:
        root, problems = Path(tmp).resolve(), []
        for name, text in SAMPLE.items():
            (root / name).parent.mkdir(exist_ok=True)
            (root / name).write_text(text, encoding="utf-8", newline="\n")
        got, n, tests = unmissed(root, {"A.lua": None})
        want = {"A.lua": [(7, "taken out"), (12, "no test runs it")]}
        if (got, n, tests) != (want, 9, 2):
            problems.append("%r with %d changes and %d tests, not %r with 9 and 2" % (got, n, tests, want))
        got = unmissed(root, {"A.lua": {4, 7}})[0:2]
        if got != ({"A.lua": [(7, "taken out")]}, 3):
            problems.append("lines 4 and 7 alone: %r" % (got,))
        got = unmissed(root, {"A.lua": {9}})
        if got != ({}, 0, 0):
            problems.append("an `end` alone, nothing to try: %r" % (got,))
    for p in problems:
        print("FAIL " + p)
    print("unmissed self-test: %s" % ("FAILED" if problems else "ok"))
    return 1 if problems else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("files", nargs="*", metavar="FILE[:FIRST-LAST]")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    lowprio.lower()  # the game first (tools/lowprio.py)
    try:
        import lupa.lua51  # noqa: F401
    except ImportError:
        print('lupa is missing: pip install "lupa>=2"')
        return runtests.NO_LUA
    if a.self_test:
        return self_test()
    files = {}
    for name in a.files:
        rel, _, span = name.replace("\\", "/").partition(":")
        first, _, last = span.partition("-")
        files.setdefault(rel, set()).update(range(int(first), int(last or first) + 1) if span else range(1, 10000))
    known = {p[len(ROOT.as_posix()) + 1:] for p in runtests.addon(ROOT)[0]}
    if set(files) - known:
        ap.error("not a file of the add-on: " + ", ".join(sorted(set(files) - known)))
    files = files or {rel: lines for rel, lines in changed().items() if rel in known}
    t = time.time()
    left, n, tests = unmissed(ROOT, files)
    print("\n".join(report(left, n, tests, time.time() - t)))
    return 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
