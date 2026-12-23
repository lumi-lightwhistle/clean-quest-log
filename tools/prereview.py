"""One command before a change is handed over (docs/history/RESTRUCTURE-PLAN.md section 4): every offline check and the lints. It
prints only what fails, and one summary line.

Usage: python tools/prereview.py          check_lua, check_toc, make_art --check, runtests, the perf budget
                                          (tools/profile.py --check), the repo map (rewritten when stale), the tools'
                                          self-tests (check_lua, check_toc, shotdiff, locals, profile,
                                          release, zipcheck, space) and the lints
       python tools/prereview.py --full   the same, then tools/break_check.py (every suite shown failing once; it
                                          rewrites tests/break-log.txt)
       python tools/prereview.py --read-only [--full]   writes nothing: a stale map fails instead of being rewritten
                                          and the break check keeps no log (when other sessions share the checkout)

Exit 0 when nothing fails, 1 otherwise. Needs lupa, numpy and pillow (pip install lupa numpy pillow).

The lints read the Lua as text with comments blanked, so each is a heuristic that names a file and a line; a
reviewer still reads the change. Every lint's hits are errors.
  header     every add-on and test Lua file starts with a comment
  banners    every add-on Lua file has a section banner (a comment between two `-----` lines; the map uses them)
  size       add-on files over 400 lines
  owners     each ns.S field, ns.db / ns.cdb and ns.M is written only in its owner folder, and ns.S / ns.F are
             created only in Core/State.lua (docs/history/RESTRUCTURE-PLAN.md section 3, the owner table); the pick
             only by ns.SetPick; Data/ calls no ns.Render* (ns.DataChanged instead)
  fkeys      each F key is assigned in one file
  defs       each ns.X is defined (a function, or a top-level assignment) in one file
  names      no ns.* / Logic.* name of the frozen list is lost (except those the user had removed, in
             tools/names-removed.txt). The files list one name per line (`ns.Name` or `Logic.Name`; the rest of
             the line and `#` comments are ignored). New names need no list (the user dropped that ledger, 15 Dec
             2026). Skipped until R2 writes the frozen list to tools/names-frozen.txt
  listrules  Logic.ToggleZone / Logic.ToggleAll are called only from UI/List (they write cdb.closed and S.qShut
             through their arguments, which a text lint can't see)
  kits       ns.PageKit / ns.DrawerKit / ns.ListKit are used only inside their own folder
  tokens     no u(<number>) or literal colour (a colour call with a number other than 0 or 1, a |c colour code)
             outside the allowlist (Core/Layout.lua and the colour file); a line whose comment says "alpha"
             documents its alpha
  breaks     every break text in tools/break_check.py is found exactly once in the add-on's Lua
  testnames  every ns name and F key the tests use is still defined
  docs       the docs an agent reads stay small: AGENTS.md <= 5 KB, docs/STATUS.md <= 3 KB, docs/areas.md <= 9.5 KB,
             docs/testing.md <= 10 KB, each docs/map/*.md and docs/decisions/*.md <= 12 KB; lines <= 200 characters
             in them and REPOMAP.md; the cards' maps and decisions files exist; the decisions index (docs/decisions.md)
             names every file of docs/decisions/; every suite has its row in docs/testing.md
  The leftover lints (a replaced thing goes in the same change; each allowlist entry has its reason, and a stale one
  fails):
  art        every TGA in Media/ is named (a string) by add-on Lua, every tools/art-src/ file by tools/make_art.py
             (make_art --check covers the textures' bytes and files it doesn't make); exceptions in ART_ALLOW
  savedkeys  every key Settings/Settings.lua stores (db / cdb, PICKS, NUMS) is read besides its writing lines, directly
             or through its getter, and every idea through ns.Idea("key"); exceptions in SAVED_ALLOW
  unused     every ns function is used by add-on code besides its definition (a call, an alias, its name as a string);
             test hooks and the like in UNUSED_ALLOW. A frozen name goes only with the user's OK
"""
import argparse
import ast
import bisect
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
NOT_ADDON = {"tools", "tests", "docs", ".git", ".github", ".claude"}
MAX_LINES = 400
MAX_BYTES = 16384
BANNER = re.compile(r"^-{20,}\s*$")
LONG_OPEN = re.compile(r"\[(=*)\[")

# Owners (docs/history/RESTRUCTURE-PLAN.md section 3): a path prefix matches today's file (UI/List.lua) and the area folder
# (UI/List/...).
STATE = "Core/State.lua"
SETTINGS = ("Settings/",)
PICK = "UI/Drawer/Pane/DrawerSlide.lua"  # the pick and its place: ns.SetPick only (CO5)
UI_CALLS = re.compile(r"(?<![\w.])ns\.(Render\w*|DrawerIsOpen)\b")  # the UI's draws and its drawer's state, called or passed
S_OWNERS = {"sel": ("UI/List",), "q": ("UI/List",), "qRaw": ("UI/List",), "qShut": ("UI/List",),
            "listPos": ("UI/List",), "pick": (PICK,), "want": ("UI/Drawer",),
            "drawerOff": ("UI/Drawer",), "pageOff": ("UI/Page",), "goalsOpen": ("UI/Page",), "flt": ("UI/List",),
            "obj": (PICK,), "mapZ": (PICK,), "home": (PICK,), "mapShut": ("UI/Drawer",),
            "tabOff": ("UI/Drawer",), "chainView": ("UI/Drawer",), "mmTab": ("UI/Frame/MapChain",),
            "swapOpen": ("UI/Frame/Swap",)}
CDB_OWNERS = {"closed": ("UI/List", "Settings/")}
M_OWNERS = ("Data/Snapshot",)
KITS = {"PageKit": "UI/Page/", "DrawerKit": "UI/Drawer/", "ListKit": "UI/List/"}
# Where sizes and colours live (R3 moved ns.C from UI/Art.lua to Core/Colors.lua).
TOKEN_ALLOW = ("Core/Layout.lua", "Core/Layout/", "Core/Colors.lua", "Core/ColorsRewards.lua",
               "Core/ColorsList.lua")
COLOUR_CALLS = ("SetColorTexture", "SetTextColor", "SetVertexColor", "SetShadowColor", "CreateColor",
                "SetBackdropColor", "SetBackdropBorderColor", "SetStatusBarColor")


# ---------------------------------------------------------------------------------------------------- files
class Source:
    """One Lua file: its text, the text with comments blanked, and line numbers for offsets."""

    def __init__(self, path):
        self.path = path
        self.rel = path.relative_to(ROOT).as_posix()
        self.text = path.read_text(encoding="utf-8", errors="replace")
        self.code = blank_comments(self.text)
        self.lines = self.text.splitlines()
        self.starts = [0] + [m.end() for m in re.finditer("\n", self.text)]

    def line(self, offset):
        return bisect.bisect_right(self.starts, offset)


def blank_comments(text):
    """The text with every Lua comment replaced by spaces (newlines kept, so offsets and lines hold); strings stay."""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c == "-" and text.startswith("--", i):
            m = LONG_OPEN.match(text, i + 2)
            if m:
                end = text.find("]" + m.group(1) + "]", m.end())
                j = n if end < 0 else end + len(m.group(1)) + 2
            else:
                j = text.find("\n", i)
                j = n if j < 0 else j
            out.append(re.sub(r"[^\n]", " ", text[i:j]))
            i = j
        elif c in "'\"":
            j = i + 1
            while j < n and text[j] != c and text[j] != "\n":
                j += 2 if text[j] == "\\" else 1
            j = min(j + 1, n)
            out.append(text[i:j])
            i = j
        elif c == "[" and LONG_OPEN.match(text, i):
            m = LONG_OPEN.match(text, i)
            end = text.find("]" + m.group(1) + "]", m.end())
            j = n if end < 0 else end + len(m.group(1)) + 2
            out.append(text[i:j])
            i = j
        else:
            j = i + 1
            while j < n and text[j] not in "-'\"[":
                j += 1
            out.append(text[i:j])
            i = j
    return "".join(out)


def addon_sources():
    files = []
    for d in sorted(ROOT.iterdir()):
        if d.is_dir() and d.name not in NOT_ADDON:
            files += d.rglob("*.lua")
    return [Source(p) for p in sorted(files)]


def test_sources():
    return [Source(p) for p in sorted((ROOT / "tests").glob("*.lua"))]


def has_banner(lines):
    for i in range(len(lines) - 2):
        if BANNER.match(lines[i]) and lines[i + 1].startswith("-- "):
            j = i + 1
            while j < len(lines) and lines[j].startswith("-- ") and not BANNER.match(lines[j]):
                j += 1
            if j < len(lines) and BANNER.match(lines[j]):
                return True
    return False


def owned(rel, prefixes):
    return any(rel.startswith(p) for p in prefixes)


# ---------------------------------------------------------------------------------------------------- lints
def lint_header(addon, tests):
    return [(s.rel, 1, "no header comment on the first line") for s in addon + tests
            if not s.text.lstrip("﻿").startswith("--")]


def lint_banners(addon):
    return [(s.rel, 1, "no section banner") for s in addon if not has_banner(s.lines)]


def lint_size(addon):
    out = [(s.rel, len(s.lines), "%d lines (over %d)" % (len(s.lines), MAX_LINES))
           for s in addon if len(s.lines) > MAX_LINES]
    for s in addon:  # C5: no file is a long read again
        n = len(s.text.encode("utf-8"))
        if n > MAX_BYTES:
            out.append((s.rel, 1, "%d bytes (over %d)" % (n, MAX_BYTES)))
    return out


def aliases(code, table):
    """Names bound to ns.<table> anywhere in the file: `local S = ns.S`, `local M, S = ns.M, ns.S`, `local S = ns.S or
    {}`, a later `S = ns.S`. (A function's parameter given ns.S is not seen.)"""
    out = set()
    for m in re.finditer(r"\blocal\s+([A-Za-z_][\w \t,]*?)[ \t]*=[ \t]*([\w. \t,]+?)[ \t]*(?:\n|;|--|$)", code):
        names = [n.strip() for n in m.group(1).split(",")]
        values = [v.strip() for v in m.group(2).split(",")]
        out |= {n for n, v in zip(names, values) if v == "ns." + table}
    one = (r"(?<![\w.])(?:local[ \t]+)?([A-Za-z_]\w*)[ \t]*=[ \t]*ns\." + re.escape(table)
           + r"(?=[ \t]*(?:\n|$|;|--|or\b|end\b))")  # ns.X alone, or before "or": not `x = ns.M and ...`
    for m in re.finditer(one, code):  # one name (a list's last name is the local form's, above)
        if m.group(1) != "local" and not code[:m.start(1)].rstrip(" \t").endswith(","):
            out.add(m.group(1))
    return out


# An assignment's targets: one or more lvalues (a.b, a[k].c), comma-separated, before a lone "=".
LVALUE = r"[A-Za-z_][\w.]*(?:\[[^\]\n]*\][\w.]*)*"
ASSIGN = re.compile(r"(?<![\w.\]])(" + LVALUE + r"(?:[ \t]*,[ \t]*" + LVALUE + r")*)[ \t]*=(?!=)")
STATEMENT_KEY = re.compile(r"(?<![\w.])(?:then|do|else|end|repeat)$")  # several targets only at a statement's start


def field_writes(src, bases):
    """(offset, field) for each assignment to <base>.field, <base>.field.x, <base>.field[k] or <base>["field"], as the
    only target or one of several (`S.pick, S.obj = ...`), and for each rawset(<base>, "field", ...)."""
    alt = "|".join(re.escape(b) for b in sorted(bases))
    target = re.compile(r"(?:" + alt + r")(?:\.([A-Za-z_]\w*)|\[[ \t]*[\"']([A-Za-z_]\w*)[\"'][ \t]*\])")
    out = []
    for m in ASSIGN.finditer(src.code):
        at, parts = m.start(1), m.group(1).split(",")
        before = src.code[:at].rstrip(" \t")
        if len(parts) > 1 and not (before == "" or before[-1] in "\n;)" or STATEMENT_KEY.search(before)):
            at, parts = at + len(",".join(parts[:-1])) + 1, parts[-1:]  # a table constructor's key = value, ...
        for part in parts:
            lead = len(part) - len(part.lstrip())
            t = target.match(part.strip())
            if t:
                out.append((at + lead, t.group(1) or t.group(2)))
            at += len(part) + 1
    rawset = re.compile(r"(?<![\w.])rawset[ \t]*\([ \t]*(?:" + alt + r")[ \t]*,[ \t]*[\"']([A-Za-z_]\w*)[\"']")
    return out + [(m.start(), m.group(1)) for m in rawset.finditer(src.code)]


def table_writes(src, name):
    return [m.start() for m in re.finditer(r"(?<![\w.])" + re.escape(name) + r"\s*=(?!=)", src.code)]


def lint_owners(addon):
    hits = []
    for s in addon:
        for name in ("ns.S", "ns.F"):
            if s.rel != STATE:
                hits += [(s.rel, s.line(o), "creates %s (owner: %s)" % (name, STATE)) for o in table_writes(s, name)]
        for o, field in field_writes(s, {"ns.S"} | aliases(s.code, "S")):
            owner = S_OWNERS.get(field)
            if owner is None:
                hits.append((s.rel, s.line(o), "writes S.%s, which has no owner in the owner table" % field))
            elif not owned(s.rel, owner):
                hits.append((s.rel, s.line(o), "writes S.%s (owner: %s)" % (field, owner[0])))
        for name, table, owners in (("db", "CleanQuestLogDB", {}), ("cdb", "CleanQuestLogCharDB", CDB_OWNERS)):
            if not owned(s.rel, SETTINGS):
                for whole in ("ns." + name, table):
                    hits += [(s.rel, s.line(o), "sets %s (owner: Settings/)" % whole) for o in table_writes(s, whole)]
            for o, field in field_writes(s, {"ns." + name, table} | aliases(s.code, name)):
                owner = owners.get(field, SETTINGS)
                if not owned(s.rel, owner):
                    hits.append((s.rel, s.line(o), "writes %s.%s (owner: %s)" % (name, field, owner[0])))
        if not owned(s.rel, M_OWNERS):
            offsets = table_writes(s, "ns.M") + [o for o, _ in field_writes(s, {"ns.M"} | aliases(s.code, "M"))]
            hits += [(s.rel, s.line(o), "writes ns.M (owner: %s)" % M_OWNERS[0]) for o in offsets]
        if s.rel.startswith("Data/"):  # data code asks for a redraw through ns.DataChanged (App/Lifecycle.lua, CO5)
            hits += [(s.rel, s.line(m.start()), "data code reaches ns.%s (ask through ns.DataChanged)" % m.group(1))
                     for m in UI_CALLS.finditer(s.code)]
    return hits


def binds_f(code):
    return re.search(r"\blocal\s+F\s*=\s*ns\.F\b(?!\.)", code) or re.search(r"(?<![\w.])ns\.F\s*=\s*F\b", code)


def f_assignments(addon):
    """{key: [(file, line)]} for F.key = ... (in files that bind F to ns.F) and ns.F.key = ..."""
    out = {}
    pat = re.compile(r"(?<![\w.])(ns\.F|F)\.([A-Za-z_]\w*)\s*=(?!=)")
    for s in addon:
        bound = binds_f(s.code)
        for m in pat.finditer(s.code):
            if m.group(1) == "F" and not bound:
                continue
            out.setdefault(m.group(2), []).append((s.rel, s.line(m.start())))
    return out


def lint_fkeys(addon):
    hits = []
    for key, places in sorted(f_assignments(addon).items()):
        files = sorted({f for f, _ in places})
        if len(files) > 1:
            f, line = next(p for p in places if p[0] == files[1])
            hits.append((f, line, "F.%s is also assigned in %s" % (key, files[0])))
    return hits


STRICT_DEF = re.compile(r"^[ \t]*function\s+ns\.([A-Za-z_]\w*)\s*\(|^ns\.([A-Za-z_]\w*)\s*=(?!=)"
                        r"|^[ \t]*ns\.([A-Za-z_]\w*)\s*=\s*function\b", re.M)


def lint_defs(addon):
    seen, hits = {}, []
    for s in addon:
        for m in STRICT_DEF.finditer(s.code):
            name = m.group(1) or m.group(2) or m.group(3)
            first = seen.setdefault(name, s.rel)
            if first != s.rel:
                hits.append((s.rel, s.line(m.start()), "ns.%s is also defined in %s" % (name, first)))
    return hits


def defined_names(addon):
    """Every ns.X and Logic.X that some add-on line defines or assigns (any indent)."""
    names = set()
    for s in addon:
        for table in ("ns", "Logic"):
            names |= {table + "." + n for n in re.findall(r"\bfunction\s+" + table + r"\.([A-Za-z_]\w*)\s*\(", s.code)}
            names |= {table + "." + n for n in
                      re.findall(r"(?<![\w.])" + table + r"\.([A-Za-z_]\w*)\s*=(?!=)", s.code)}
    return names


def name_list(path):
    out = []
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.split("#", 1)[0].strip()
        if line:
            out.append(line.split()[0])
    return out


def lint_names(addon):
    """Returns (hits, note)."""
    frozen_path, removed_path = TOOLS / "names-frozen.txt", TOOLS / "names-removed.txt"
    if not frozen_path.exists():
        return [], "names: skipped until R2 writes tools/names-frozen.txt"
    frozen = set(name_list(frozen_path))
    if removed_path.exists():
        frozen -= set(name_list(removed_path))
    have = defined_names(addon)
    return [("tools/names-frozen.txt", 0, "%s is no longer defined" % n) for n in sorted(frozen - have)], None


def lint_listrules(addon):
    pat = re.compile(r"(?<!function )(?<![\w.])Logic\.(ToggleZone|ToggleAll)\s*\(")
    return [(s.rel, s.line(m.start()), "calls Logic.%s outside UI/List" % m.group(1))
            for s in addon if not s.rel.startswith("UI/List") for m in pat.finditer(s.code)]


def lint_kits(addon):
    hits = []
    for s in addon:
        for m in re.finditer(r"(?<![\w.])ns\.([A-Za-z_]\w*Kit)\b", s.code):
            folder = KITS.get(m.group(1))
            if folder is None:
                hits.append((s.rel, s.line(m.start()), "ns.%s is not a known area kit (add it to KITS)" % m.group(1)))
            elif not s.rel.startswith(folder):
                hits.append((s.rel, s.line(m.start()), "uses ns.%s outside %s" % (m.group(1), folder)))
    return hits


def call_args(code, start):
    """The text between the bracket at code[start] and its match (or the end of the file)."""
    depth, i = 0, start
    while i < len(code):
        if code[i] == "(":
            depth += 1
        elif code[i] == ")":
            depth -= 1
            if depth == 0:
                return code[start + 1:i]
        i += 1
    return code[start + 1:]


def lint_tokens(addon):
    hits = []
    u_num = re.compile(r"(?<![\w.])[uU]\(\s*(-?(?:\d*\.\d+|\d+))\s*\)")
    call = re.compile(r"(?<![\w.])(?:\w+[.:])?(" + "|".join(COLOUR_CALLS) + r")\s*\(")
    number = re.compile(r"(?<![\w.])(\d*\.\d+|\d+)(?![\w.])")
    for s in addon:
        if s.rel.startswith(TOKEN_ALLOW):
            continue
        for m in u_num.finditer(s.code):
            if float(m.group(1)) not in (0.0, 1.0):
                hits.append((s.rel, s.line(m.start()), "u(%s): a size outside Layout" % m.group(1)))
        for m in call.finditer(s.code):
            line = s.line(m.start())
            if "alpha" in s.lines[line - 1].split("--", 1)[-1] and "--" in s.lines[line - 1]:
                continue
            args = re.sub(r"\[[^\[\]]*\]", "", call_args(s.code, m.end() - 1))  # c[1] is an index, not a colour
            odd = [n for n in number.findall(args) if float(n) not in (0.0, 1.0)]
            if odd:
                hits.append((s.rel, line, "%s with literal %s" % (m.group(1), ", ".join(odd[:4]))))
        for m in re.finditer(r"\|c[0-9a-fA-F]{8}", s.code):
            hits.append((s.rel, s.line(m.start()), "colour code %s" % m.group(0)))
    return hits


def break_texts():
    """[(suite, file or None, text)] from BREAKS in tools/break_check.py: an entry is (file, old, new, rule), or a
    list of such tuples, or a tuple/dict whose text comes first or under "old" / "text"."""
    tree = ast.parse((TOOLS / "break_check.py").read_text(encoding="utf-8"))
    breaks = None
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(isinstance(t, ast.Name) and t.id == "BREAKS" for t in node.targets):
            breaks = ast.literal_eval(node.value)
    out = []

    def one(suite, entry):
        if isinstance(entry, dict):
            out.append((suite, entry.get("file"), entry.get("old", entry.get("text"))))
        elif isinstance(entry, (list, tuple)) and entry and isinstance(entry[0], (list, tuple, dict)):
            for e in entry:
                one(suite, e)
        elif isinstance(entry, (list, tuple)) and len(entry) >= 2:
            if isinstance(entry[0], str) and entry[0].endswith(".lua"):
                out.append((suite, entry[0], entry[1]))
            else:
                out.append((suite, None, entry[0]))

    for suite, entry in (breaks or {}).items():
        one(suite, entry)
    return out


def lint_breaks(addon):
    hits = []
    try:
        texts = break_texts()
    except (SyntaxError, ValueError) as e:
        return [("tools/break_check.py", 0, "BREAKS could not be read: %s" % e)]
    for suite, file, text in texts:
        found = [(s.rel, s.text.count(text)) for s in addon if text in s.text]
        total = sum(n for _, n in found)
        if total != 1:
            where = ", ".join("%s x%d" % f for f in found) or "nowhere"
            hits.append(("tools/break_check.py", 0, "%s: break text found %d times (%s)" % (suite, total, where)))
        elif file and found[0][0] != file:
            hits.append(("tools/break_check.py", 0, "%s: break text is in %s, not %s" % (suite, found[0][0], file)))
    return hits


def test_uses(tests):
    """(ns names, F keys) the tests use. A bare F.key counts only where the nearest binding of F above it is ns.F
    (the tests also call the chain fixtures F)."""
    names, keys = set(), set()
    for s in tests:
        names |= set(re.findall(r"(?<![\w.])(?:T\.)?ns\.([A-Za-z_]\w*)", s.code))
        keys |= set(re.findall(r"(?<![\w.])(?:T\.)?ns\.F\.([A-Za-z_]\w*)", s.code))
        binds = [(m.start(), bool(re.match(r"\s*(?:T\.)?ns\.F\b(?!\.)", s.code[m.end():])))
                 for m in re.finditer(r"\blocal\s+F\s*=", s.code)]
        binds += [(m.start(), False) for m in re.finditer(r"\bfunction\b[^(\n]*\(([^)]*)\)", s.code)
                  if "F" in re.findall(r"\w+", m.group(1))]
        binds.sort()
        for m in re.finditer(r"(?<![\w.])F\.([A-Za-z_]\w*)", s.code):
            prior = [b for b in binds if b[0] < m.start()]
            if prior and prior[-1][1]:
                keys.add(m.group(1))
    return names, keys


def lint_testnames(addon, tests):
    names, keys = test_uses(tests)
    have = {n.split(".", 1)[1] for n in defined_names(addon) if n.startswith("ns.")}
    assigned = f_assignments(addon)
    hits = [("tests", 0, "the tests use ns.%s, which nothing defines" % n) for n in sorted(names - have)]
    hits += [("tests", 0, "the tests use F.%s, which nothing assigns" % k) for k in sorted(keys - set(assigned))]
    return hits


# ---------------------------------------------------------------------------------------------------- leftovers
# The leftover lints (the bloat guards, 16 Dec 2026): a change that replaces something removes what it replaced
# (docs/agents/workflow.md, "Done includes the leftovers"). An exception goes on its allowlist with its reason; an entry
# that no longer applies fails too, so the lists hold only live exceptions. "Found 16 Dec 2026" entries were in the
# repo when the lints arrived: listed for the user, who decides whether they go.
ART_ALLOW = {  # a Media/ texture's stem: why no add-on Lua names it (a name built at runtime)
    "AddonIcon": "the .toc's IconTexture names it, for the game's add-on list",
}
SAVED_ALLOW = {}  # a saved key (ideas.<key> for an idea): why no add-on code reads it
UNUSED_ALLOW = {  # an ns function: why nothing in the add-on calls it
    "ScrollDrawer": "a test hook: the chainrows suite scrolls the chain with it",
    "ScrollPage": "a test hook: the details, ideas and pagefx suites scroll the page with it",
}
ART_SRC = TOOLS / "art-src"


def stale_allow(table, where, live):
    """An allowlist entry whose exception is gone (`live` is the set of names that still need one)."""
    return [(where, 0, "allowlist entry %s no longer applies: take it off" % k) for k in sorted(set(table) - live)]


def lint_art(addon):
    """Every TGA in Media/ is named by add-on Lua, and every file in tools/art-src/ by tools/make_art.py. Names, not
    paths: textures go through ns.MEDIA .. "Name" and helpers given a bare name (ns.Media, ns.SetIcon)."""
    code, hits, need = "\n".join(s.code for s in addon), [], set()
    for f in sorted((ROOT / "Media").rglob("*.tga")):
        if not re.search(r"[\"'\\/]%s[\"'.]" % re.escape(f.stem), code):
            need.add(f.stem)
            if f.stem not in ART_ALLOW:
                hits.append((f.relative_to(ROOT).as_posix(), 0, "no add-on Lua names it: remove it and its recipe in "
                             "tools/make_art.py, or allow it (ART_ALLOW) with the reason"))
    maker = (TOOLS / "make_art.py").read_text(encoding="utf-8")
    for f in sorted(p for p in ART_SRC.rglob("*") if p.is_file()) if ART_SRC.is_dir() else []:
        if not re.search(r"[\"']%s(?:\.\w+)?[\"']" % re.escape(f.stem), maker):
            hits.append((f.relative_to(ROOT).as_posix(), 0, "tools/make_art.py doesn't use this source: remove it"))
    return hits + stale_allow(ART_ALLOW, "tools/prereview.py ART_ALLOW", need)


def lua_block(code, opener):
    """The field names of the table literal that starts at `opener` (one per line, tab-indented, `name = {`)."""
    m = re.search(re.escape(opener) + r".*?\n\}", code, re.S)
    return re.findall(r"^\t(\w+)\s*=\s*\{", m.group(0), re.M) if m else []


def saved_keys():
    """(keys, writes, accessors): the db / cdb fields Settings/Settings.lua stores a value in (a line that only clears
    one doesn't count), with its PICKS and NUMS fields and those of Settings/Textures.lua and Sorting.lua; the (file, line) of each key's
    writes; and the getter a PICKS or NUMS field is read through ("ns.Name" or a local's name)."""
    src = Source(ROOT / "Settings" / "Settings.lua")
    keys, writes, accessors = {}, {}, {}
    lhs = re.compile(r"^[ \t]*((?:(?:ns\.)?c?db\.\w+\s*,\s*)*(?:ns\.)?c?db\.\w+)\s*=(?!=)(.*)$", re.M)
    for m in lhs.finditer(src.code):
        line = src.line(m.start())
        clears = re.fullmatch(r"\s*nil(?:\s*,\s*nil)*\s*", m.group(2)) is not None
        for key in re.findall(r"c?db\.(\w+)", m.group(1)):
            writes.setdefault(key, set()).add((src.rel, line))
            if not clears:
                keys.setdefault(key, (src.rel, line))
    for src in (src, Source(ROOT / "Settings" / "Textures.lua"), Source(ROOT / "Settings" / "Sorting.lua")):
        for opener in ("local PICKS = {", "ns.NUMS = {", "local NUMS = {"):
            for key in lua_block(src.code, opener):
                keys.setdefault(key, (src.rel, src.line(src.code.find(opener))))
        for m in re.finditer(r"(?:(ns\.\w+)|local\s+(\w+))\s*=\s*(?:getter|number)\(\"(\w+)\"\)", src.code):
            accessors[m.group(3)] = (m.group(1) or m.group(2), src.line(m.start()), src.rel)
    return keys, writes, accessors


def lint_savedkeys(addon):
    """Every key Settings/Settings.lua stores is read by some add-on code besides the lines that write it (its
    defaults and clearing lines), directly, through its getter or by its name in a string (Logic.TEX_FIELDS, read by ns.Tex);
    every idea is read through ns.Idea("key")."""
    keys, writes, accessors = saved_keys()
    settings = next(s for s in addon if s.rel == "Settings/Settings.lua")
    need, hits = set(), []
    for key, (f, line) in sorted(keys.items()):
        read = False
        for s in addon:
            for m in re.finditer(r"\b\w*(?:db|DB)\.%s\b(?!\s*=(?!=))" % key, s.code):
                if (s.rel, s.line(m.start())) not in writes.get(key, ()):
                    read = True
        if key in accessors and not read:
            name, at, rel = accessors[key]
            if name.startswith("ns."):
                read = any(s.line(m.start()) != at or s.rel != rel for s in addon
                           for m in re.finditer(r"(?<![\w.])%s\b|[\"']%s[\"']" % (re.escape(name), name[3:]), s.code))
            else:
                read = len(re.findall(r"(?<![\w.])%s\b" % name, settings.code)) > 1
        if not read:
            read = any(re.search(r"[\"']%s[\"']" % key, s.code) for s in addon if not s.rel.startswith("Settings/"))
        if not read:
            need.add(key)
            if key not in SAVED_ALLOW:
                hits.append((f, line, "saved key %s: no add-on code reads it (clear it in LoadSettings and drop its "
                             "writes, or allow it in SAVED_ALLOW with the reason)" % key))
    ideas = Source(ROOT / "Settings" / "Ideas.lua")
    used = {k for s in addon for k in re.findall(r"\bIdea\(\s*\"(\w+)\"\s*\)", s.code)}
    for m in re.finditer(r"\{\s*key\s*=\s*\"(\w+)\"", ideas.code):
        if m.group(1) not in used:
            need.add("ideas." + m.group(1))
            if "ideas." + m.group(1) not in SAVED_ALLOW:
                hits.append((ideas.rel, ideas.line(m.start()), "idea %s: nothing reads ns.Idea(\"%s\")" % ((m.group(1),) * 2)))
    return hits + stale_allow(SAVED_ALLOW, "tools/prereview.py SAVED_ALLOW", need)


FUNC_DEF = re.compile(r"^[ \t]*function\s+ns\.([A-Za-z_]\w*)\s*\(|^[ \t]*ns\.([A-Za-z_]\w*)\s*=\s*(?:function\b|\w+\(\s*\")",
                      re.M)


def lint_unused(addon, tests):
    """Every ns function (function ns.X, ns.X = function, ns.X = maker("field")) is used by add-on code besides its
    definition: a call, an alias, or its name as a string (ns[name]() dispatch, the settings' redraw names)."""
    defs = {}
    for s in addon:
        for m in FUNC_DEF.finditer(s.code):
            defs.setdefault(m.group(1) or m.group(2), (s.rel, s.line(m.start())))
    frozen = set(name_list(TOOLS / "names-frozen.txt")) if (TOOLS / "names-frozen.txt").exists() else set()
    test_code = "\n".join(s.code for s in tests)
    need, hits = set(), []
    for name, (f, line) in sorted(defs.items()):
        pat = re.compile(r"(?<![\w.])ns\.%s\b(?!\s*=(?!=))|[\"']%s[\"']" % (name, name))
        if any((s.rel, s.line(m.start())) != (f, line) for s in addon for m in pat.finditer(s.code)):
            continue
        need.add(name)
        if name in UNUSED_ALLOW:
            continue
        by = "only the tests use it" if re.search(r"(?<![\w.])ns\.%s\b" % name, test_code) else "nothing uses it"
        hits.append((f, line, "ns.%s: %s (remove it%s, or allow it in UNUSED_ALLOW with the reason)"
                     % (name, by, ", a frozen name, only with the user's OK" if "ns." + name in frozen else "")))
    return hits + stale_allow(UNUSED_ALLOW, "tools/prereview.py UNUSED_ALLOW", need)


# ---------------------------------------------------------------------------------------------------- checks
# docs/areas.md is read through its cards, which tools/repomap.py copies to the top of each map.
DOC_LIMITS = {"AGENTS.md": 5000, "docs/STATUS.md": 3000, "docs/areas.md": 9500, "docs/testing.md": 10000,
              "docs/agents/workflow.md": 10000, "docs/agents/quirks.md": 12000, "docs/probes.md": 8000,
              "docs/decisions.md": 9500}  # 21 Dec 2026, the user: room for new decisions


def cr_files():
    """The text files, in git or new, that hold a CR byte (every file is LF: .gitattributes, .editorconfig); a
    warning, not a failure, so another session's work isn't blocked. [] outside a git checkout."""
    try:
        names = subprocess.run(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=ROOT,
                               capture_output=True, check=True).stdout.decode("utf-8").split("\0")
    except (OSError, subprocess.CalledProcessError):
        return []
    out = []
    for name in filter(None, names):
        path = os.path.join(ROOT, name)
        data = open(path, "rb").read() if os.path.isfile(path) else b""
        if b"\r" in data and b"\0" not in data:
            out.append(name)
    return out


def lint_docs():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    files = dict(DOC_LIMITS)
    mapdir, decdir = os.path.join(root, "docs", "map"), os.path.join(root, "docs", "decisions")
    for name in sorted(os.listdir(mapdir)) if os.path.isdir(mapdir) else []:
        if name.endswith(".md"):
            files["docs/map/" + name] = 12000
    decisions = sorted(n for n in os.listdir(decdir) if n.endswith(".md")) if os.path.isdir(decdir) else []
    for name in decisions:
        files["docs/decisions/" + name] = 12000
    files["docs/REPOMAP.md"] = None
    hits = []
    for rel, limit in files.items():
        path = os.path.join(root, rel)
        if not os.path.exists(path):
            continue
        data = open(path, "rb").read()
        if limit and len(data) > limit:
            hits.append((rel, 1, "%d bytes (over %d)" % (len(data), limit)))
        fenced = False  # a table row or a line in a ``` block can't wrap: only prose lines are held to 200
        for i, line in enumerate(data.decode("utf-8", "replace").splitlines(), 1):
            if line.startswith("```"):
                fenced = not fenced
            elif len(line) > 200 and not fenced and not line.startswith("|"):
                hits.append((rel, i, "line of %d characters (over 200)" % len(line)))
    areas = os.path.join(root, "docs", "areas.md")
    for i, line in enumerate(open(areas, encoding="utf-8").read().splitlines() if os.path.exists(areas) else [], 1):
        for name in re.findall(r"`([\w-]+\.md)`", line):  # a card's maps: a map split or renamed leaves them stale
            if not os.path.exists(os.path.join(mapdir, name)):
                hits.append(("docs/areas.md", i, "no map docs/map/%s" % name))
        for name in re.findall(r"`docs/decisions/([\w-]+\.md)`", line):  # and its decisions files
            if name not in decisions:
                hits.append(("docs/areas.md", i, "no docs/decisions/%s" % name))
    index = os.path.join(root, "docs", "decisions.md")  # the index names every decisions file, and only those
    named = set(re.findall(r"`([\w-]+\.md)`", open(index, encoding="utf-8").read())) if os.path.exists(index) else set()
    for name in sorted(set(decisions) ^ named) if decisions else []:
        hits.append(("docs/decisions.md", 1, "the index names %s, not in docs/decisions/" % name if name in named
                     else "the index doesn't name docs/decisions/%s" % name))
    testing, rows = os.path.join(root, "docs", "testing.md"), set()  # every suite has its row in the suites table
    for line in open(testing, encoding="utf-8").read().splitlines() if os.path.exists(testing) else []:
        m = re.match(r"\| ([\w, ]+) \| ", line)
        if m:
            rows.update(n.strip() for n in m.group(1).split(","))
    for name in sorted(os.listdir(os.path.join(root, "tests"))):
        m = re.match(r"test_(\w+)\.lua$", name)
        if m and m.group(1) not in rows:
            hits.append(("docs/testing.md", 1, "no row for the suite %s (tests/%s)" % (m.group(1), name)))
    return hits


ENV = dict(os.environ, PYTHONIOENCODING="utf-8", PYTHONDONTWRITEBYTECODE="1")
COMMANDS = [("check_lua", "tools/check_lua.py"), ("check_toc", "tools/check_toc.py"),
            ("self check_lua", "tools/check_lua.py", "--self-test"), ("self check_toc", "tools/check_toc.py", "--self-test"),
            ("self shotdiff", "tools/shotdiff.py", "--self-test"), ("self locals", "tools/locals.py", "--self-test"),
            ("self profile", "tools/profile.py", "--self-test"),
            ("self release", "tools/release.py", "--self-test"), ("self zipcheck", "tools/zipcheck.py", "--self-test"),
            ("self prereview", "tools/prereview.py", "--self-test"), ("self where", "tools/where.py", "--self-test"),
            ("self sync_game", "tools/sync_game.py", "--self-test"), ("self space", "tools/space.py", "--self-test"),
            ("art", "tools/make_art.py", "--check"), ("tests", "tools/runtests.py"), ("perf", "tools/profile.py", "--check"),
            ("cover", "tools/make_cover.py", "--check"), ("map", "tools/repomap.py", "--check")]
BREAK = ("break", "tools/break_check.py")


def tool(label):
    """A check's name in its failure lines: its tool and flags, e.g. "release --self-test"."""
    c = next(c for c in COMMANDS + [BREAK] if c[0] == label)
    return " ".join([Path(c[1]).stem, *c[2:]])


def start(full, read_only=False):
    """Starts every check at once (they are separate processes); checks() gathers every one of them."""
    cmds = COMMANDS + ([BREAK + (("--no-log",) if read_only else ())] if full else [])
    return {c[0]: subprocess.Popen([sys.executable, *c[1:]], cwd=ROOT, env=ENV, stdout=subprocess.PIPE,
                                   stderr=subprocess.STDOUT) for c in cmds}


def run(*args):
    r = subprocess.run([sys.executable, *args], cwd=ROOT, capture_output=True, env=ENV)
    text = (r.stdout + r.stderr).decode("utf-8", "replace")
    return r.returncode, [line.rstrip() for line in text.splitlines() if line.strip()]


def result(procs, key):
    p = procs[key]
    text = p.communicate()[0].decode("utf-8", "replace")
    return p.returncode, [line.rstrip() for line in text.splitlines() if line.strip()]


def failed(label, code, out, picked=()):
    """A failed check's lines, each starting with its tool: the lines picked from its output, else all of it, else its
    exit code (a check that dies without a word fails too)."""
    return ["%s: %s" % (tool(label), line.strip()) for line in (picked or out or ["exit %s, no output" % code])]


def checks(procs, rerun=run, read_only=False):
    """Gathers every started check (procs: label -> process, in COMMANDS' order): (failure lines, summary parts, notes).
    Any nonzero exit fails and names its tool. rerun(*args) runs a tool: the self-test's stand-in replaces it."""
    res = {label: result(procs, label) for label in procs}
    fails, parts, notes = [], [], []
    for label in ("check_lua", "check_toc"):
        code, out = res.pop(label)
        if code:
            fails += failed(label, code, out)
        parts.append(label + (" FAILED" if code else ""))
    bad = []
    for label in [k for k in res if k.startswith("self ")]:
        code, out = res.pop(label)
        if code:
            bad.append(label[5:])
            fails += failed(label, code, out)
    parts.append("self-tests" + (" FAILED (%s)" % ", ".join(bad) if bad else ""))
    code, out = res.pop("art")
    total = next((line.split(":", 1)[1].split()[0] for line in out if line.startswith("art check:")), "?")
    if code:
        fails += failed("art", code, out, [line for line in out if line.startswith("FAIL")])
    parts.append("art " + total)
    code, out = res.pop("tests")
    if code == 77:
        fails += failed("tests", code, [" ".join(out)] if out else [])
        parts.append("tests not run")
    else:
        tally = next((line for line in out if line.startswith("TOTAL")), "")
        m = re.match(r"TOTAL (\d+) tests, (\d+) failed", tally)
        if code or not m:
            fails += failed("tests", code, out, [line for line in out if line.startswith(("  FAIL", "       "))])
        parts.append("tests %d/%s" % (int(m.group(1)) - int(m.group(2)), m.group(1)) if m else "tests ?")
    code, out = res.pop("perf")
    if code:
        fails += failed("perf", code, out, [line[5:] for line in out if line.startswith("FAIL ")])
    parts.append("perf budget")
    code, out = res.pop("cover")
    if code:
        fails += failed("cover", code, out)
    parts.append("cover rows")
    code, out = res.pop("map")
    if code and read_only:
        fails += failed("map", code, out + ["not rewritten (--read-only): python tools/repomap.py"])
    elif code:  # rewritten, then checked again: a rewrite that fails or leaves it stale fails
        code, out = rerun("tools/repomap.py")
        if not code:
            code, out = rerun("tools/repomap.py", "--check")
        if code:
            fails += failed("map", code, out)
        else:
            notes.append("docs/REPOMAP.md was stale and is rewritten")
    parts.append("map")
    if "break" in res:
        code, out = res.pop("break")
        ok = sum(1 for line in out if line.startswith("ok "))
        if code:
            fails += failed("break", code, out, [line for line in out if line.startswith("FAIL")])
        parts.append("break %d/%d" % (ok, sum(1 for line in out if line.startswith(("ok ", "FAIL ")))))
    for label, (code, out) in res.items():  # a check added to COMMANDS without a step above still counts
        if code:
            fails += failed(label, code, out)
    return fails, parts, notes


def self_test():
    """The gathering on stand-in processes: a clean run passes; every check that exits nonzero, with output or none,
    fails and names its tool; a stale map whose rewrite fails, or stays stale, fails."""
    class Done:
        def __init__(self, code=0, text=""):
            self.returncode, self.text = code, text

        def communicate(self):
            return self.text.encode("utf-8"), None

    clean = {"art": "art check: 37/37 textures OK", "tests": "TOTAL 5 tests, 0 failed", "break": "ok   x: caught"}
    labels = [c[0] for c in COMMANDS + [BREAK]]

    def gather(bad=None, text="", rerun=lambda *a: (0, []), read_only=False):
        procs = {k: Done(1, text) if k == bad else Done(0, clean.get(k, "")) for k in labels}
        return checks(procs, rerun, read_only)

    problems = []
    fails, _, notes = gather()
    if fails or notes:
        problems.append("a clean run fails: %s" % "; ".join(fails + notes))
    for label in [k for k in labels if k != "map"]:  # a stale map is rewritten: its cases follow
        for text in ("", "FAIL something"):
            fails = gather(label, text)[0]
            if not any(f.startswith(tool(label) + ": ") for f in fails):
                problems.append("%s exiting 1 (%s) isn't named: %s" % (label, repr(text), fails))
    for why, rerun in (("the rewrite fails", lambda *a: (1, [])), ("it stays stale", lambda *a: (len(a) - 1, []))):
        if not gather("map", "", rerun)[0]:
            problems.append("a stale map passes when " + why)
    ran = []
    fails, _, notes = gather("map", "", lambda *a: ran.append(a) or (0, []), read_only=True)
    if not fails or ran or notes:
        problems.append("--read-only, a stale map: %s" % ("rewritten" if ran else fails or "passes"))
    fails, _, notes = gather("map", "")
    if fails or not notes:
        problems.append("a stale map that rewrites cleanly: %s" % (fails or "no note"))
    for line in problems:
        print("FAIL " + line)
    print("prereview self-test: %s" % ("%d problem(s)" % len(problems) if problems else "ok"))
    return 1 if problems else 0


def main():
    ap = argparse.ArgumentParser(description="Offline checks and lints, failures only.")
    ap.add_argument("--full", action="store_true", help="also run tools/break_check.py")
    ap.add_argument("--self-test", action="store_true", help="check the gathering of results on stand-in processes")
    ap.add_argument("--read-only", action="store_true", help="write nothing: no map rewrite, no break log")
    a = ap.parse_args()
    if a.self_test:
        return self_test()
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import lowprio
    lowprio.lower()  # the game first: every check started below inherits it (tools/lowprio.py)

    procs = start(a.full, a.read_only)
    addon, tests = addon_sources(), test_sources()
    names_hits, names_note = lint_names(addon)
    lint_notes = []
    lints = {
        "header": lint_header(addon, tests), "banners": lint_banners(addon), "size": lint_size(addon),
        "owners": lint_owners(addon), "fkeys": lint_fkeys(addon), "defs": lint_defs(addon), "names": names_hits,
        "listrules": lint_listrules(addon), "kits": lint_kits(addon), "tokens": lint_tokens(addon),
        "breaks": lint_breaks(addon), "testnames": lint_testnames(addon, tests), "docs": lint_docs(),
        "art": lint_art(addon), "savedkeys": lint_savedkeys(addon), "unused": lint_unused(addon, tests),
    }
    if names_note:
        del lints["names"]
        lint_notes.append(names_note)
    lint_fails = ["lint %s: %s:%s: %s" % (name, f, line, msg) for name, hits in lints.items() for f, line, msg in hits]
    fails, parts, notes = checks(procs, read_only=a.read_only)
    notes += lint_notes
    cr = cr_files()
    if cr:
        notes.append("CR line ends (LF only: .gitattributes) in %s" % ", ".join(cr))
    fails = fails + lint_fails
    clean = sum(1 for h in lints.values() if not h)
    parts.append("lints %d/%d clean" % (clean, len(lints)))

    for line in fails:
        print(line)
    summary = "prereview: %s. %s" % ("FAILED, %d problem(s)" % len(fails) if fails else "OK", ", ".join(parts))
    if notes:
        summary += "; " + "; ".join(notes)
    print(summary)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
