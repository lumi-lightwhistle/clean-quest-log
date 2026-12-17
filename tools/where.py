"""Where is NAME: where the add-on defines it, the lines that use it, the suites that mention it and the map that lists
its file. Read only; quicker than a search because it reads only the .toc's Lua files and tests/, and groups the hits.

Usage: python tools/where.py NAME [NAME ...]     e.g. ns.RenderPage, Logic.Stack, F.xpf, K.FillRow, fillRow

A dotted NAME matches its own table (`ns.` may lead it: `F.xpf` is also `ns.F.xpf`), or the field on any table when
that finds no definition; an alias such as `ns.FocusedQuest = focused` counts as a definition. A bare NAME matches the
word. Comment lines are left out.
Exit 1 when a NAME has no definition.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from repomap import toc_files  # noqa: E402  (the .toc's Lua files, in load order)


def code(line):
    """The line without its trailing comment (a `--` inside a string is rare enough to ignore)."""
    return line.split("--", 1)[0]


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


def files():
    lua = [ROOT / rel for rel in toc_files()]
    tests = sorted((ROOT / "tests").glob("*.lua"))
    return [p for p in lua if p.exists()], tests


def maps_for(rel):
    for path in sorted((ROOT / "docs" / "map").glob("*.md")):
        if f"\n## {rel} (" in path.read_text(encoding="utf-8"):
            return path.relative_to(ROOT).as_posix()
    return None


def where(name):
    found = scan(name, *patterns(name))
    if not found[0] and re.search(r"[.:]", name):
        found = scan(name, *patterns(name, exact=False))
        print(name + "  (no definition on that table: matched the field on any table)")
    else:
        print(name)
    return report(*found)


def scan(name, use, define):
    addon, tests = files()
    defs, uses, suites = [], {}, {}
    for path in addon + tests:
        rel = path.relative_to(ROOT).as_posix()
        for i, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            body = code(line)
            if not use.search(body) and not any(d.match(body) for d in define):
                continue
            if any(d.match(body) for d in define) and path in addon:
                defs.append((rel, i, line.strip()))
            elif path.name.startswith("test_"):
                suite = path.stem[5:]
                suites[suite] = suites.get(suite, 0) + 1
            else:
                uses.setdefault(rel, []).append(i)
    return defs, uses, suites


def report(defs, uses, suites):
    for rel, i, text in defs:
        print(f"  defined  {rel}:{i}  {text[:110]}")
    if not defs:
        print("  defined  nowhere in the add-on's Lua")
    total = sum(len(v) for v in uses.values())
    print(f"  used     {total} line(s)" + (":" if total else ""))
    for rel, lines in uses.items():
        print(f"           {rel}: " + ", ".join(map(str, lines)))
    if suites:
        print("  suites   " + ", ".join(f"{s} ({n})" for s, n in sorted(suites.items())))
    for rel in dict.fromkeys(r for r, _, _ in defs):
        found = maps_for(rel)
        if found:
            print(f"  map      {found}")
    return bool(defs)


def main():
    names = sys.argv[1:]
    if not names or names[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    ok = True
    for i, name in enumerate(names):
        if i:
            print()
        ok = where(name) and ok
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
