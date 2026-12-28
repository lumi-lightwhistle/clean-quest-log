"""The repo map, made when asked for and never stored: an area's card, the sections of its decisions, and each file's sections and
functions with their lines, so an agent opens only the lines it needs.

Usage: python tools/repomap.py             the areas, the suites and what else can be named
       python tools/repomap.py NAME ...    each NAME: an area (`list`, `"chain pane"`) or a folder (`UI/List`): its card, its decisions
                                           (docs/decisions/) and its files; a file (`ListRows`, a pattern `Map*`), a suite
                                           (`test_list`), the stub or the harness, a decisions file (`xp-bar.md`), or `tools`
       python tools/repomap.py --self-test the names above on this repo

An area too big for one read prints its files a line each: name the ones you need. A file near its limit says how much room it has
left: what goes in there starts with a split. `L123` is the line something starts on; names
with a dot or colon (`ns.RenderPage`) are shared with other files, bare ones are local to theirs; `F:` lists the frame registry's
keys a file assigns; `ns.X (= x)` is a name exported by alias or made by a local function.
It reads the add-on's own conventions: a file's header comment (its first paragraph), its sections (comment lines between two
`-----` lines, up to the first ": " or ". "), the functions declared at the top level or one tab in; a suite's header and its
`T.test("name", ...)` lines; and docs/areas.md: a card is a paragraph that starts with a bold name, its area every folder and file
it names in backticks.
"""
import ast
import re
import sys
import textwrap
from fnmatch import fnmatch
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from prereview import LISTS, MAX_BYTES, MAX_LINES  # noqa: E402  (an add-on file's limits, and those that have none)

TOC = ROOT / "CleanQuestLog.toc"
DECISIONS = ROOT / "docs" / "decisions"
LIMIT = 14000  # bytes: a longer map prints its files a line each
PREFIX = "Clean Quest Log:"
BANNER = re.compile(r"^-{20,}\s*$")
FUNC = [
    re.compile(r"^([\t ]*)function\s+([A-Za-z_][\w.:]*)\s*\("),
    re.compile(r"^([\t ]*)local\s+function\s+([A-Za-z_]\w*)\s*\("),
    re.compile(r"^([\t ]*)local\s+([A-Za-z_]\w*)\s*=\s*function\s*\("),
    re.compile(r"^([\t ]*)([A-Za-z_][\w.:]*)\s*=\s*function\s*\("),
]
ONE_LINER = re.compile(r"\bend\s*[,;)]*\s*(--.*)?$")
_ID = r"[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*"
ALIAS = re.compile(r"^(%s\.[A-Za-z_]\w*(?:\s*,\s*%s)*)\s*=\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*(?:--.*)?$"
                   % (_ID, _ID))
MADE = re.compile(r"^(%s\.[A-Za-z_]\w*)\s*=\s*([A-Za-z_]\w*)\(" % _ID)  # Logic.NAME_CREAM = hex("FFF4D6")
AREAS = ROOT / "docs" / "areas.md"
F_KEY = re.compile(r"(?<![\w.])(?:ns\.)?F\.([A-Za-z_]\w*)\s*=(?!=)")
TEST = re.compile(r"^\s*T\.test\(\s*(\"(?:[^\"\\]|\\.)*\"|[^,]+),")


def toc_files():
    out = []
    for line in TOC.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and line.endswith(".lua"):
            out.append(line.replace("\\", "/"))
    return out


def read_lines(path):
    return path.read_text(encoding="utf-8", errors="replace").splitlines()


def cut(text, limit):
    return text if len(text) <= limit else text[:limit - 3].rsplit(" ", 1)[0] + "..."


def purpose(lines):
    """The first paragraph of the file's opening comment block, on one line."""
    parts = []
    for line in lines:
        if not line.startswith("--"):
            break
        text = line.lstrip("-").strip()
        if not text:
            if parts:
                break
            continue
        parts.append(text)
    text = " ".join(parts)
    if text.startswith(PREFIX):
        text = text[len(PREFIX):].strip()
    return cut(text, 300)


def section_name(text):
    """A banner's name: its text up to the first ": " or ". " outside brackets, so the map stays short."""
    level = 0
    for i, ch in enumerate(text):
        if ch == "(":
            level += 1
        elif ch == ")":
            level = max(0, level - 1)
        elif level == 0 and i > 2 and text[i:i + 2] in (": ", ". "):
            return cut(text[:i], 100)
    return cut(text, 100)


def depth(indent):
    return indent.count("\t") + indent.count(" ") // 4


def scan(lines):
    """[(section name, start line, [entries])]; an entry is 'Name L12' or 'Name L12 (inner: a L14, b L20)'.
    Declarations before the first banner go in a section called '(top)'."""
    sections = [["(top)", 1, []]]
    makers = {m.group(2) for m in map(FUNC[1].match, lines) if m and not m.group(1)}  # the file's local functions
    current = None  # [name, line, inner names] of the open top-level function
    i = 0
    while i < len(lines):
        line = lines[i]
        if BANNER.match(line) and i + 2 < len(lines) and lines[i + 1].startswith("-- "):
            j = i + 1
            title = []
            while j < len(lines) and lines[j].startswith("-- ") and not BANNER.match(lines[j]):
                title.append(lines[j][3:].strip())
                j += 1
            if j < len(lines) and BANNER.match(lines[j]):
                sections.append([section_name(" ".join(title)), i + 2, []])
                current = None
                i = j + 1
                continue
        if re.match(r"^end\b", line):
            current = None
        alias = ALIAS.match(line)
        if alias:
            names = [x.strip() for x in alias.group(1).split(",")]
            values = [x.strip() for x in alias.group(2).split(",")]
            if len(names) == len(values) and not set(values) & {"true", "false", "nil"}:
                for name, value in zip(names, values):
                    if not name.endswith("__index"):
                        sections[-1][2].append([f"{name} (= {value})", i + 1, []])
            i += 1
            continue
        made = MADE.match(line)
        if made and made.group(2) in makers:
            sections[-1][2].append([f"{made.group(1)} (= {made.group(2)}())", i + 1, []])
            i += 1
            continue
        for pattern in FUNC:
            match = pattern.match(line)
            if not match:
                continue
            level, name = depth(match.group(1)), match.group(2)
            if level == 0:
                entry = [name, i + 1, []]
                sections[-1][2].append(entry)
                current = None if ONE_LINER.search(line) else entry
            elif level == 1:
                if current is not None:
                    current[2].append(f"{name} L{i + 1}")
                else:
                    sections[-1][2].append([name, i + 1, []])
            break
        i += 1
    out = []
    for title, start, entries in sections:
        if title == "(top)" and not entries:
            continue
        names = []
        for name, line, inner in entries:
            names.append(f"{name} L{line}" + (f" (inner: {', '.join(inner)})" if inner else ""))
        out.append((title, start, names))
    return out


def wrap(line):
    """A map line as lines of at most 160 characters, continuations indented; a name and its line number stay together."""
    lines = textwrap.wrap(re.sub(r" (?=L\d)", "\u00a0", line), 160, subsequent_indent="  ", break_long_words=False,
                          break_on_hyphens=False)
    return [ln.replace("\u00a0", " ") for ln in lines] or [""]


def size(lines):
    """An add-on file's length, and the room it has left when that is little: a split comes before the change, not squeezing after it."""
    left, small = MAX_LINES - len(lines), MAX_BYTES - sum(len(ln.encode("utf-8")) + 1 for ln in lines)
    if left > MAX_LINES // 8 and small > MAX_BYTES // 8:
        return f"{len(lines)} lines"
    room = f"{left} lines left" if left / MAX_LINES <= small / MAX_BYTES else f"{small} bytes left"
    return f"{len(lines)} lines, {room if min(left, small) > 0 else 'full'}: split it by job before adding to it"


def describe(rel, lines, keys=None):
    out = [f"## {rel} ({size(lines) if rel in toc_files() and rel not in LISTS else f'{len(lines)} lines'})"]
    text = purpose(lines)
    if text:
        out += wrap(text)
    if keys:
        out += wrap("F: " + ", ".join(keys))
    for title, start, names in scan(lines):
        out += wrap(f"- **{title}** L{start}" + (": " + ", ".join(names) if names else ""))
    out.append("")
    return out


def f_keys(files):
    """{file: [keys]} for every F key assigned in the add-on, in .toc order."""
    owners = {}
    for rel in files:
        path = ROOT / rel
        if not path.exists():
            continue
        keys = []
        for key in F_KEY.findall(path.read_text(encoding="utf-8", errors="replace")):
            if key not in keys:
                keys.append(key)
        if keys:
            owners[rel] = keys
    return owners


def suite(path):
    lines = read_lines(path)
    tests = []
    for number, line in enumerate(lines, 1):
        match = TEST.match(line)
        if match:
            name = match.group(1).strip()
            if name.startswith('"'):
                name = name[1:-1].replace('\\"', '"')
            else:
                name = f"[built] {name}"
            tests += wrap(f"- L{number} {name}")
    out = [f"### tests/{path.name} ({len(lines)} lines, {len(tests)} tests)"]
    text = purpose(lines)
    if text:
        out += wrap(text)
    return out + tests + [""]


def cards():
    """[(name, its text on one line, [the folders and files it names], [its decisions files])] of docs/areas.md."""
    out = []
    for para in AREAS.read_text(encoding="utf-8").split("\n\n"):
        m = re.match(r"\*\*([^*]+)\*\*", para)
        if m:
            text = " ".join(line.strip() for line in para.strip().splitlines())
            places = [p for p in re.findall(r"`([\w./*]+)`", text) if "/" in p[1:]]
            out.append((m.group(1), text, places, re.findall(r"`([\w-]+\.md)`", text)))
    return out


def in_area(rel, places):
    """Is a .toc file one of an area's: named by it, or in a folder it names (its own files, not a deeper area's)?"""
    folder = rel.rsplit("/", 1)[0] + "/" if "/" in rel else ""
    return any(p == rel or p == folder or "*" in p and fnmatch(rel, p) for p in places)


def sections(path):
    """[(first line, last line, title)] of a decisions file."""
    lines = read_lines(path)
    starts = [i for i, line in enumerate(lines, 1) if line.startswith("## ")] + [len(lines) + 1]
    return [(a, b - 1, lines[a - 1][3:]) for a, b in zip(starts, starts[1:])]


def decided(name):
    """A decisions file's sections, a line each."""
    path = DECISIONS / name
    if not path.exists():
        return [f"- {name}: missing"]
    return [f"docs/decisions/{name}: " + read_lines(path)[0].lstrip("# ")] + [
        f"- L{a}-{b} {cut(title, 140)}" for a, b, title in sections(path)]


def files_map(rels):
    """The files' sections and functions, or, past LIMIT bytes, a line for each file."""
    full = []
    keys = f_keys(rels)
    for rel in rels:
        full += describe(rel, read_lines(ROOT / rel), keys.get(rel))
    if len(rels) == 1 or len("\n".join(full)) <= LIMIT:
        return full
    out = ["Too long for one read: name the files you need (`python tools/repomap.py ListRows Row*`) for their functions."]
    for rel in rels:
        lines = read_lines(ROOT / rel)
        out += wrap(f"- {rel} ({size(lines)}): {cut(purpose(lines), 150)}")
    return out


def tools():
    """Each tool by the first paragraph it says of itself."""
    out = ["The tools: `python tools/NAME.py`, from the repo; how to run one and what else it does: the head of its file."]
    for path in sorted((ROOT / "tools").glob("*.py")):
        text = ast.get_docstring(ast.parse(path.read_text(encoding="utf-8"))) or ""
        out += wrap(f"- **{path.stem}** " + cut(" ".join(text.split("\n\n")[0].split()), 420))
    return out


def index():
    out = ["The areas (docs/areas.md); `python tools/repomap.py NAME` prints one, a folder, a file, a suite or a decisions file:"]
    for name, text, places, _ in cards():
        out += wrap("- " + cut(text.replace("**", ""), 150))
    suites = sorted(p.stem for p in (ROOT / "tests").glob("test_*.lua"))
    return out + [""] + wrap("The suites (tests/): " + ", ".join(suites)) + wrap(
        "The decisions (docs/decisions/): " + ", ".join(p.name for p in sorted(DECISIONS.glob("*.md")))) + ["", "And `tools`."]


def show(name):
    """What NAME is, as lines; [] when it is nothing."""
    files, want = toc_files(), name.strip().rstrip("/").lower()
    if want == "tools":
        return tools()
    out = []
    for title, text, places, decisions in cards():
        folders = [p.rstrip("/").lower() for p in places if p.endswith("/")]
        if want in (title.lower(), title.lower().split(" (")[0]) or want in folders[:1]:
            out += wrap(text) + [""]
            for d in decisions:
                out += decided(d)
            out += [""] + files_map([rel for rel in files if in_area(rel, places)])
    if out:
        return out
    rels = [rel for rel in files if fnmatch(rel.lower(), want) or fnmatch(rel.lower().rsplit("/", 1)[-1][:-4], want)
            or rel.lower().startswith(want + "/")]
    if rels:
        return files_map(rels)
    for path in sorted((ROOT / "tests").glob("*.lua")):
        if fnmatch(path.stem.lower(), want) or path.name.lower() == want:
            rel = path.relative_to(ROOT).as_posix()
            out += suite(path) if path.stem.startswith("test_") else describe(rel, read_lines(path))
    for path in sorted(DECISIONS.glob("*.md")):
        if path.name.lower() == want or want == "decisions":
            out += decided(path.name)
    return out


def self_test():
    """Every .toc file is in some card's area, every folder, file and suite a card names is there, and each kind of name finds
    what it should."""
    held = {rel for rel in toc_files() for _, _, places, _ in cards() if in_area(rel, places)}
    problems = ["docs/areas.md: no card's area holds " + rel for rel in toc_files() if rel not in held]
    for title, text, places, _ in cards():
        suites = re.search(r"Suites? ([^.]+)\.", text)
        for place in places + ["tests/test_%s.lua" % s for s in (suites.group(1).split(", ") if suites else [])]:
            if not any(ROOT.glob(place.rstrip("/"))):
                problems.append(f"docs/areas.md: {title}'s card names {place}, which isn't there")
    for name, want in (("list", "UI/List/ListPane.lua ("), ("ui/list", "docs/decisions/list.md: "), ("popup", "ns.Abandon"),
                       ("ListPane", "ns.RenderList L"), ("MapDock*", "UI/Map/MapDockWatch.lua"), ("harness", "T.Load L"),
                       ("test_list", "### tests/test_list.lua"), ("xp-bar.md", "\n- L"), ("tools", "\n- **runtests** "),
                       ("no such thing", "")):
        text = "\n".join(show(name))
        if want not in text or bool(want) != bool(text):
            problems.append(f"{name!r} prints {want and 'no ' + repr(want) or 'something'}")
    split = ": split it by job before adding to it"
    for lines, want in ((["x"] * 300, "300 lines"), (["x"] * 351, "351 lines, 49 lines left" + split), (["x"] * 400, "400 lines, full" + split),
                        (["x" * 99] * 150, "150 lines, 1384 bytes left" + split)):
        if size(lines) != want:
            problems.append(f"{len(lines)} lines of {len(lines[0])}: {size(lines)!r}, not {want!r}")
    for line in problems:
        print("FAIL " + line)
    print("repomap self-test: %s" % (f"{len(problems)} problem(s)" if problems else "ok"))
    return 1 if problems else 0


def main():
    names = sys.argv[1:]
    if names == ["--self-test"]:
        return self_test()
    if names and names[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    missing = 0
    for i, name in enumerate(names):
        lines = show(name)
        missing += not lines
        print("\n".join(([""] if i else []) + (lines or [f"{name}: no area, folder, file, suite or decisions file"])))
    if not names or missing:
        print("\n".join(index()))
    return 1 if missing else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
