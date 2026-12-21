"""Where is NAME: where the add-on defines it, the lines that use it, the suites that mention it and the map that lists
its file. Read only; quicker than a search because it reads only the .toc's Lua files and tests/, and groups the hits.

Usage: python tools/where.py NAME [NAME ...]     e.g. ns.RenderPage, Logic.Stack, F.xpf, K.FillRow, fillRow
       python tools/where.py --self-test         the lookups below on stand-in files

A dotted NAME matches its own table (`ns.` may lead it: `F.xpf` is also `ns.F.xpf`), or the field on any table when
that finds no definition; an alias such as `ns.FocusedQuest = focused` counts as a definition. A bare NAME matches the
word. Comment lines are left out.
Tables reached by another name count too, per file: a local alias (`local L = ns.Logic`, then `L.RightText`), an
export (`ns.MapIcons = MC`: `MC.Pick` is `ns.MapIcons.Pick`), and the tests' `T.ns.X` and `T.Load(...).X`. A
dotted NAME's field written as a string (`redraw = "ApplyListGap"`, called as `ns[n.redraw]()`) is listed apart, as
"by name": a call the lookup can't prove.
Exit 1 when a NAME has no definition.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from repomap import toc_files  # noqa: E402  (the .toc's Lua files, in load order)

LOCAL = re.compile(r"^\s*local\s+([A-Za-z_]\w*)\s*=\s*(ns(?:\.[A-Za-z_]\w*)+)\s*$")  # local L = ns.Logic
EXPORT = re.compile(r"^(ns\.[A-Za-z_]\w*)\s*=\s*([A-Za-z_]\w*)\s*$")  # ns.MapIcons = MC (at the top level)


def code(line):
    """The line without its trailing comment (a `--` inside a string is rare enough to ignore), the tests' ways to
    reach the add-on's table written as `ns`."""
    line = line.split("--", 1)[0]
    line = re.sub(r"(?<![\w.:])T\.Load\([^()]*\)", "ns", line)
    return re.sub(r"(?<![\w.:])(?:T\.ns|CleanQuestLog\._internal)\b", "ns", line)


def patterns(name, exact=True):
    """(use, [definition patterns]). A dotted name matches its own table (`ns.` may lead: `F.xpf` is also `ns.F.xpf`)
    when exact, else the field on any table."""
    field = re.split(r"[.:]", name)[-1]
    if field == name:
        f = re.escape(field)
        return (re.compile(r"(?<![\w.:])%s\b" % f),
                [re.compile(r"^\s*(?:local\s+)?function\s+%s\s*\(" % f),
                 re.compile(r"^\s*local\s+(?:\w+\s*,\s*)*%s\b[^=]*=(?!=)" % f)])
    if exact:
        full = r"(?<![\w.:])(?:ns\.)?%s" % re.escape(name).replace(r"\:", r"[.:]")
    else:
        full = r"[\w.]*[.:]%s" % re.escape(field)
    return (re.compile(full + r"\b"),
            [re.compile(r"^\s*function\s+%s\s*\(" % full),
             re.compile(r"^\s*(?:[\w.]+\s*,\s*)*%s\s*(?:,\s*[\w.]+\s*)*=(?!=)" % full)])


class Source:
    """One Lua file: its relative path, lines (as code()), whether it is the add-on's, and its aliases
    {name: table} (a name given two tables in one file is left out)."""

    def __init__(self, rel, text, addon):
        self.rel, self.addon = rel, addon
        self.suite = rel.rsplit("/", 1)[-1][5:-4] if rel.rsplit("/", 1)[-1].startswith("test_") else None
        self.lines = [code(line) for line in text.splitlines()]
        found = {}
        for line in self.lines:
            m = LOCAL.match(line) or (EXPORT.match(line) if addon else None)
            if m:
                name, table = (m.group(1), m.group(2)) if m.re is LOCAL else (m.group(2), m.group(1))
                found.setdefault(name, set()).add(table)
        self.aliases = {k: v.pop() for k, v in found.items() if len(v) == 1 and k != "ns"}
        self.written = [self.plain(line) for line in self.lines]

    def plain(self, line):
        """The line with each aliased table written as its ns table: `L.RightText` -> `ns.Logic.RightText`."""
        for name, table in self.aliases.items():
            line = re.sub(r"(?<![\w.:])%s(?=\s*[.:]\s*[A-Za-z_])" % name, table, line)
        return line


def sources():
    out = [Source(rel, (ROOT / rel).read_text(encoding="utf-8"), True) for rel in toc_files() if (ROOT / rel).exists()]
    return out + [Source(p.relative_to(ROOT).as_posix(), p.read_text(encoding="utf-8"), False)
                  for p in sorted((ROOT / "tests").glob("*.lua"))]


def ns_name(name, srcs, use, define):
    """NAME as its ns table's field (`MC.Pick` -> `ns.MapIcons.Pick`), from the aliases of the files that define it (else
    of every add-on file), when they agree; else None."""
    parts = re.split(r"[.:]", name)
    if len(parts) < 2 or parts[0] == "ns":
        return name if len(parts) > 1 else None
    defining = [s for s in srcs if s.addon and any(d.match(line) for line in s.lines for d in define)]
    tables = {s.aliases[parts[0]] for s in (defining or [s for s in srcs if s.addon]) if parts[0] in s.aliases}
    return ".".join([tables.pop()] + parts[1:]) if len(tables) == 1 else None


def maps_for(rel):
    for path in sorted((ROOT / "docs" / "map").glob("*.md")):
        if f"\n## {rel} (" in path.read_text(encoding="utf-8"):
            return path.relative_to(ROOT).as_posix()
    return None


def where(name, srcs=None):
    srcs = srcs if srcs is not None else sources()
    found = scan(name, srcs, True)
    if not found[0] and re.search(r"[.:]", name):
        found = scan(name, srcs, False)
        print(name + "  (no definition on that table: matched the field on any table)")
    else:
        print(name)
    return report(*found)


def scan(name, srcs, exact):
    """(defs, uses, suites, by name): the lines that name NAME as written, or through an alias of its table."""
    use, define = patterns(name, exact)
    full = ns_name(name, srcs, use, define) if exact else None
    other = patterns(full) if full and full != name else None
    field = re.split(r"[.:]", name)[-1]
    string = re.compile(r"[\"']%s[\"']" % re.escape(field)) if field != name else None
    u2, d2 = other or (use, define)  # matched in the line with its aliases written out
    defs, uses, suites, named = [], {}, {}, {}
    for s in srcs:
        for i, (body, alias) in enumerate(zip(s.lines, s.written), 1):
            defined = any(d.match(body) for d in define) or any(d.match(alias) for d in d2)
            if defined and s.addon:
                defs.append((s.rel, i))
            elif defined or use.search(body) or u2.search(alias):
                if s.suite:
                    suites[s.suite] = suites.get(s.suite, 0) + 1
                else:
                    uses.setdefault(s.rel, []).append(i)
            elif string and string.search(body):
                named.setdefault(s.rel, []).append(i)
    return defs, uses, suites, named


def report(defs, uses, suites, named):
    for rel, i in defs:
        text = (ROOT / rel).read_text(encoding="utf-8").splitlines()[i - 1].strip() if (ROOT / rel).exists() else ""
        print(f"  defined  {rel}:{i}  {text[:110]}")
    if not defs:
        print("  defined  nowhere in the add-on's Lua")
    total = sum(len(v) for v in uses.values())
    print(f"  used     {total} line(s)" + (":" if total else ""))
    for rel, lines in uses.items():
        print(f"           {rel}: " + ", ".join(map(str, lines)))
    if named:
        print(f"  by name  {sum(len(v) for v in named.values())} line(s), its name in a string (check each):")
        for rel, lines in named.items():
            print(f"           {rel}: " + ", ".join(map(str, lines)))
    if suites:
        print("  suites   " + ", ".join(f"{s} ({n})" for s, n in sorted(suites.items())))
    for rel in dict.fromkeys(r for r, _ in defs):
        found = maps_for(rel)
        if found:
            print(f"  map      {found}")
    return bool(defs)


# ---------------------------------------------------------------------------------------------------- self-test
FILES = {
    "A.lua": "local Logic = ns.Logic\nfunction Logic.RightText(q)\nend\nfunction Logic.Stack(b)\nend\n"
             "function ns.Stack(f)\nend\n",
    "B.lua": "local MC = {}\nns.MapIcons = MC\nfunction MC.Pick(c)\nend\n"
             "ns.NUMS = { gap = { redraw = \"ApplyListGap\" } }\nfunction ns.ApplyListGap()\nend\n"
             "local MD = {}\nns.MapDim = MD\nfunction MD.Sync(id)\nend\n",
    "C.lua": "ns.MapIcons.Pick(kind)\nlocal S = {}\nfunction S.Sync()\nend\nS.Sync()\n",
    "tests/test_list.lua": "local L = ns.Logic\nT.eq(L.RightText({}), \"\")\n",
    "tests/test_stack.lua": "local tops = T.ns.Logic.Stack(s)\nlocal C = T.Load().Logic.Stack\n",
    "tests/test_errors.lua": "local ns = T.Load()\nns.Stack(frame)\n",
}
CASES = [  # name, (defining files, using files, suites, by-name files)
    ("Logic.RightText", ({"A.lua"}, set(), {"list"}, set())),
    ("Logic.Stack", ({"A.lua"}, set(), {"stack"}, set())),
    ("ns.Stack", ({"A.lua"}, set(), {"errors"}, set())),
    ("MC.Pick", ({"B.lua"}, {"C.lua"}, set(), set())),
    ("ns.MapIcons.Pick", ({"B.lua"}, {"C.lua"}, set(), set())),
    ("ns.ApplyListGap", ({"B.lua"}, set(), set(), {"B.lua"})),
    ("ns.MapDim.Sync", ({"B.lua"}, set(), set(), set())),
]


def self_test():
    srcs = [Source(rel, text, not rel.startswith("tests/")) for rel, text in FILES.items()]
    problems = []
    for name, want in CASES:
        found = scan(name, srcs, True)
        if not found[0]:
            found = scan(name, srcs, False)
        defs, uses, suites, named = found
        got = ({r for r, _ in defs}, set(uses), set(suites), set(named))
        if got != want:
            problems.append("%s: defined, used, suites, by name %s, want %s" % (name, got, want))
    for line in problems:
        print("FAIL " + line)
    print("where self-test: %s" % ("%d problem(s)" % len(problems) if problems else "%d lookups ok" % len(CASES)))
    return 1 if problems else 0


def main():
    names = sys.argv[1:]
    if not names or names[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    if names == ["--self-test"]:
        return self_test()
    srcs = sources()
    ok = True
    for i, name in enumerate(names):
        if i:
            print()
        ok = where(name, srcs) and ok
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
