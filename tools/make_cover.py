"""Writes the option cover's rows into tests/test_cover.lua: a few settings rows that between them hold every pair of
values of every setting (Settings/Settings.lua's picks and sliders, Settings/Textures.lua's, Settings/Sorting.lua's, each idea of
Settings/Ideas.lua on or off, and Questie there or not). The first row is the defaults. Greedy and seeded, so the same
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
    """[(name, [default, other values...])]: the picks, the sliders' default / min / max, the ideas, Questie."""
    s = (ROOT / "Settings" / "Settings.lua").read_text(encoding="utf-8")
    more = (ROOT / "Settings" / "Textures.lua").read_text(encoding="utf-8")
    picks = s[s.index("local PICKS = {"):s.index("ns.NUMS = {")] + more[more.index("local PICKS = {"):more.index("local NUMS = {")]
    sort = (ROOT / "Settings" / "Sorting.lua").read_text(encoding="utf-8")
    picks += sort[sort.index("local PICKS = {"):sort.index("local getter")]
    out = []
    for name, body in re.findall(r"^\t(\w+) = \{(.*?)\},?$", picks, re.M | re.S):
        if "list = true" in body:  # an order: no set of values
            continue
        b = re.search(r"\bbool = (true|false)", body)
        if b:
            out.append((name, [b.group(1) == "true", b.group(1) != "true"]))
            continue
        ref = re.search(r"choices = ([\w.]+)", body)
        values = lua_set(s, ref.group(1).replace("ns.", "")) if ref else lua_set(body, "choices")
        default = re.search(r'default = "(\w+)"', body).group(1)
        out.append((name, [default] + sorted(v for v in values if v != default)))
    nums = s[s.index("ns.NUMS = {"):] + more[more.index("local NUMS = {"):]
    for name, lo, hi, default in re.findall(r"\t(\w+) = \{ min = (\d+), max = (\d+), step = \d+, default = (\d+)", nums):
        out.append((name, list(dict.fromkeys(int(v) for v in (default, lo, hi)))))
    ideas = (ROOT / "Settings" / "Ideas.lua").read_text(encoding="utf-8")
    for key in re.findall(r'\{ key = "(\w+)", label = "[^"]*", group = "\w+" \}', ideas):
        out.append(("idea:" + key, [True, False]))
    out.append(("questie", [True, False]))
    return out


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
    """The rows as Lua: each row's settings that differ from the default (ideas: the ones off; noQuestie)."""
    lines = [START + " (%d rows: every pair of values of %d settings); don't edit by hand" % (len(rows), len(fs)),
             "local ROWS = {"]
    for row in rows:
        parts, off = [], []
        for (name, values), k in zip(fs, row):
            if k == 0:
                continue
            if name.startswith("idea:"):
                off.append('"%s"' % name[5:])
            elif name == "questie":
                parts.append("noQuestie = true")
            else:
                parts.append("%s = %s" % (name, lua(values[k])))
        if off:
            parts.append("ideasOff = { " + off[0])
            parts += off[1:]
            parts[-1] += " }"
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
