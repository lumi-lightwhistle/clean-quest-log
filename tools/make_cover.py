"""Writes the option cover's rows into tests/test_cover.lua: a few settings rows that between them hold every pair of
values of every setting (the picks and sliders Settings/'s files add, and Questie there or not). The first row is the defaults. Greedy and seeded, so the same
settings give the same rows.

Usage: python tools/make_cover.py           rewrite the rows (after a setting or a value is added or removed)
       python tools/make_cover.py --check   exit 1 if the rows in the test are not the ones this would write
"""
import random
import re
import sys
from itertools import combinations
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TEST = ROOT / "tests" / "test_cover.lua"
START, END = "-- rows: written by tools/make_cover.py", "-- end of rows"
SEED, TRIES = 20261215, 40


def lua_set(text, name):
    """The keys of a `name = { a = true, b = true }` set in text."""
    m = re.search(r"\b%s = \{([^}]*)\}" % re.escape(name), text)
    return re.findall(r"(\w+) = true", m.group(1))


def factors():
    """[(name, [default, other values...])]: the picks, the sliders' default / min / max, Questie there or not."""
    files = ("Settings", "Textures", "Sorting", "ListSize")
    text = "\n".join((ROOT / "Settings" / (n + ".lua")).read_text(encoding="utf-8") for n in files)
    picks, nums = [], []
    row = r"\b(\w+) = \{ (?:(choices) = (?:\{([^}]*)\}|([\w.]+)), default = \"(\w+)\"|(bool) = (true|false))"
    for name, _, keys, ref, default, switch, on in re.findall(row, text):
        if switch:
            picks.append((name, [on == "true", on != "true"]))
            continue
        values = re.findall(r"(\w+) = true", keys) if keys else lua_set(text, ref.replace("ns.", ""))
        picks.append((name, [default] + sorted(v for v in values if v != default)))
    for pattern in (r"\b(\w+) = \{ min = (-?\d+), max = (-?\d+), step = \d+, default = (-?\d+)",
                    r"\b(\w+) = size\((-?\d+), (-?\d+), (-?\d+)\)"):
        for name, lo, hi, default in re.findall(pattern, text):
            nums.append((name, list(dict.fromkeys(int(v) for v in (default, lo, hi)))))
    return picks + nums + [("questie", [True, False])]


def cover(fs):
    """Rows (value indexes per factor) holding every pair of values of every two factors; row 1 the defaults."""
    left = {(i, a, j, b) for i, j in combinations(range(len(fs)), 2)
            for a in range(len(fs[i][1])) for b in range(len(fs[j][1]))}

    def gain(row, i, a):
        return sum((min(i, j), a if i < j else row[j], max(i, j), row[j] if i < j else a) in left
                   for j in range(len(fs)) if j != i and row[j] is not None)

    rows = [[0] * len(fs)]
    while True:
        for i, j in combinations(range(len(fs)), 2):
            left.discard((i, rows[-1][i], j, rows[-1][j]))
        if not left:
            return rows
        rng, best, most = random.Random(SEED + len(rows)), None, -1
        for _ in range(TRIES):
            i, a, j, b = min(left) if best is None else rng.choice(sorted(left))
            row = [None] * len(fs)
            row[i], row[j] = a, b
            order = [k for k in range(len(fs)) if row[k] is None]
            rng.shuffle(order)
            for k in order:
                row[k] = max(range(len(fs[k][1])), key=lambda v: (gain(row, k, v), -v))
            n = sum((i2, row[i2], j2, row[j2]) in left for i2, j2 in combinations(range(len(fs)), 2))
            if n > most:
                best, most = row, n
        rows.append(best)


def lua(v):
    return ("true" if v else "false") if isinstance(v, bool) else str(v) if isinstance(v, int) else '"%s"' % v


def wrap(parts, width=116):
    """parts joined with ", " into lines of at most width characters (a tab counts 4): the first opens the row."""
    lines, text = [], "\t{ "
    for k, p in enumerate(parts):
        p += "," if k < len(parts) - 1 else " },"
        if len(text.expandtabs(4)) + len(p) > width and text.strip() not in ("{", ""):
            lines.append(text.rstrip())
            text = "\t\t"
        text += p + " "
    lines.append(text.rstrip())
    return lines


def block(fs, rows):
    """The rows as Lua: each row's settings that differ from the default (noQuestie: without it)."""
    lines = [START + " (%d rows: every pair of values of %d settings); don't edit by hand" % (len(rows), len(fs)),
             "local ROWS = {"]
    for row in rows:
        parts = []
        for (name, values), k in zip(fs, row):
            if k == 0:
                continue
            if name == "questie":
                parts.append("noQuestie = true")
            else:
                parts.append("%s = %s" % (name, lua(values[k])))
        lines += wrap(parts) if parts else ["\t{},"]
    lines.append("}")
    lines.append(END)
    return "\n".join(lines)


def main():
    fs = factors()
    text = TEST.read_text(encoding="utf-8")
    if START not in text or END not in text:
        print("tests/test_cover.lua has no rows block (%s ... %s)" % (START, END))
        return 1
    a, b = text.index(START), text.index(END) + len(END)
    new = text[:a] + block(fs, cover(fs)) + text[b:]
    if "--check" in sys.argv:
        if new != text:
            print("tests/test_cover.lua's rows are stale: run python tools/make_cover.py")
            return 1
        return 0
    if new != text:
        TEST.write_bytes(new.encode("utf-8"))
    print("%d settings, %d rows" % (len(fs), new[a:].count("\n\t{")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
