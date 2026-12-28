"""One command before a change is handed over (docs/history/RESTRUCTURE-PLAN.md section 4): every offline check and the lints. It
prints only what fails, and one summary line.

Usage: python tools/prereview.py   check_lua, check_toc, gamenames, make_art --check, the tests and the mistakes they must notice
                                   (tools/runtests.py), the perf budget (tools/profile.py --check), the tools' self-tests
                                   and the lints; it writes nothing

Exit 0 when nothing fails, 1 otherwise. Needs lupa, numpy and pillow (pip install lupa numpy pillow).

The lints read the Lua as text with comments blanked, so each is a heuristic that names a file and a line; a
reviewer still reads the change. Every lint's hits are errors.
  header     every add-on and test Lua file starts with a comment
  banners    every add-on Lua file has a section banner (a comment between two `-----` lines; the map uses them)
  size       add-on files over 400 lines or 16 KB (tools/repomap.py says how much room a file has left), but a tool's lists (LISTS)
  owners     each ns.S field, ns.db / ns.cdb and ns.M is written only in its owner folder, and ns.S / ns.F are
             created only in Core/State.lua (docs/history/RESTRUCTURE-PLAN.md section 3, the owner table); the pick
             only by ns.SetPick; Data/ calls no ns.Render* (ns.DataChanged instead)
  oneway     what the add-on has one way to is done that way alone (ONE_WAY): drawing a part of the window, the game's
             timers and sounds, a press of the mouse elsewhere
  guards     the game's names (App/GameNames.lua) are read straight, never asked first whether they are there
  memos      what a part shows (x.key and the like) is noted after it is drawn, never before: x.key = nil, the draw,
             x.key = key. Noted first, a part that failed half drawn stays so until something else about it changes
  fkeys      each F key is assigned in one file
  defs       each ns.X and Logic.X is defined (a function, or a top-level assignment) in one file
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
  testnames  every ns name and F key the tests use is still defined
  docs       a page read whole stays small (DOC_LIMITS); what is read by part has a limit for the part (SECTION) and none for the
             whole: a section of docs/decisions/ and docs/areas.md, a topic of docs/agents/quirks/; lines <= 200 characters;
             docs/areas.md's cards name every decisions file, AGENTS.md every quirks topic, and only those there are; and a page of
             docs/ named by its path, anywhere but in docs/history/, is there
  The leftover lints (a replaced thing goes in the same change; each allowlist entry has its reason, and a stale one
  fails):
  art        every picture in Media/ is named (a string) by add-on Lua, every tools/art-src/ file by tools/make_art.py
             (make_art --check covers the textures' bytes and files it doesn't make); exceptions in ART_ALLOW
  savedkeys  every key Settings/ stores (db / cdb, the rows of Settings/Rows.lua) is read besides its writing lines and
             where the player sets it: directly, or by its name (ns.Setting("key")); exceptions in SAVED_ALLOW. And a
             setting that is read, tried or saved by its name has a row
  unused     every ns function is used by add-on code besides its definition (a call, an alias, its name as a string);
             test hooks and the like in UNUSED_ALLOW. A frozen name goes only with the user's OK
"""
import argparse
import bisect
import collections
import functools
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
LISTS = {"Data/QuestChoices.lua"}  # made by a tool and never read whole, so as long as they need to be
BANNER = re.compile(r"^-{20,}\s*$")
LONG_OPEN = re.compile(r"\[(=*)\[")
READS = {"ns": re.compile(r"(?<![\w.])ns\.([A-Za-z_]\w*)\b(?!\s*=(?!=))"), "text": re.compile(r"[\"']([A-Za-z_]\w*)[\"']"),
         "db": re.compile(r"\b\w*(?:db|DB)\.(\w+)\b(?!\s*=(?!=))"), "field": re.compile(r"\w\.(\w+)\b(?!\s*=(?!=))")}

# Owners (docs/history/RESTRUCTURE-PLAN.md section 3): a path prefix matches today's file (UI/List.lua) and the area folder
# (UI/List/...).
STATE = "Core/State.lua"
SETTINGS = ("Settings/",)
PICK = "UI/Drawer/Pane/ChainState.lua"  # the pick and its place: ns.SetPick only (CO5)
UI_CALLS = re.compile(r"(?<![\w.])ns\.(Render\w*|DrawerIsOpen)\b")  # the UI's draws and its drawer's state, called or passed
S_OWNERS = {"sel": ("UI/List",), "q": ("UI/List",), "qRaw": ("UI/List",), "qShut": ("UI/List",),
            "listPos": ("UI/List",), "want": (PICK,), "panel": ("UI/Drawer",),
            "pageOff": ("UI/Page",), "goalsOpen": ("UI/Page",), "flt": ("UI/List",),
            "peek": ("UI/List",),
            "swapOpen": ("UI/Frame/Swap",)}
PANEL_OWNERS = {"pick": (PICK,), "obj": (PICK,), "mapZ": (PICK,), "home": (PICK,), "open": (PICK,)}  # the rest: all of UI/Drawer
CDB_OWNERS = {"closed": ("UI/List", "Settings/")}
M_OWNERS = ("Data/Snapshot",)
KITS = {"PageKit": "UI/Page/", "DrawerKit": "UI/Drawer/", "ListKit": "UI/List/"}
# What an area is built of, read by nobody else: it says what others need of it (ns.ListParts, ns.PageParts, ns.ChainParts).
INSIDE = {"rows": "UI/List/", "openBeds": "UI/List/", "listFade": "UI/List/", "listFadeTop": "UI/List/", "pageBlocks": "UI/Page/",
          "chainRows": "UI/Drawer/", "chainHeads": "UI/Drawer/", "chainFades": "UI/Drawer/"}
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

    @functools.cached_property
    def targets(self):
        """[(offset, target)] of every assignment: the only target, or each of several (`S.pick, S.obj = ...`)."""
        out = []
        for m in ASSIGN.finditer(self.code):
            at, parts = m.start(1), m.group(1).split(",")
            before = self.code[max(0, at - 200):at].rstrip(" \t")
            if len(parts) > 1 and not (before == "" or before[-1] in "\n;)" or STATEMENT_KEY.search(before)):
                at, parts = at + len(",".join(parts[:-1])) + 1, parts[-1:]  # a table constructor's key = value, ...
            for part in parts:
                out.append((at + len(part) - len(part.lstrip()), part.strip()))
                at += len(part) + 1
        return out

    @functools.cached_property
    def reads(self):
        """{kind: {name: [lines]}} of the names read (not assigned): "ns" ns.X, "db" db.X or cdb.X, "field" any.X, "text" the
        name alone in a string."""
        out = {kind: collections.defaultdict(list) for kind in READS}
        for kind, pattern in READS.items():
            for m in pattern.finditer(self.code):
                out[kind][m.group(1)].append(self.line(m.start()))
        return out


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
    split = ": split it by job, don't squeeze it (docs/agents/workflow.md, Keeping it lean)"
    out = [(s.rel, len(s.lines), "%d lines (over %d)%s" % (len(s.lines), MAX_LINES, split))
           for s in addon if len(s.lines) > MAX_LINES]
    for s in addon:  # C5: no file is a long read again
        n = len(s.text.encode("utf-8"))
        if n > MAX_BYTES and s.rel not in LISTS:
            out.append((s.rel, 1, "%d bytes (over %d)%s" % (n, MAX_BYTES, split)))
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
    out = [(at, t.group(1) or t.group(2)) for at, t in ((at, target.match(part)) for at, part in src.targets) if t]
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
        panel = {b + ".panel" for b in {"ns.S"} | aliases(s.code, "S")}
        for o, field in field_writes(s, panel | aliases(s.code, "S.panel")):
            if not owned(s.rel, PANEL_OWNERS.get(field, S_OWNERS["panel"])):
                hits.append((s.rel, s.line(o), "writes S.panel.%s (owner: %s)" % (field, PANEL_OWNERS.get(field, S_OWNERS["panel"])[0])))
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
            hits += [(s.rel, s.line(o), "writes a quest's table: it stays while the quest is the same (owner: %s)" % M_OWNERS[0])
                     for o, _ in field_writes(s, {"q", "quest"})]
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


STRICT_DEF = re.compile(r"^[ \t]*function\s+((?:ns|Logic)\.[A-Za-z_]\w*)\s*\(|^((?:ns|Logic)\.[A-Za-z_]\w*)\s*=(?!=)"
                        r"|^[ \t]*((?:ns|Logic)\.[A-Za-z_]\w*)\s*=\s*function\b", re.M)


def lint_defs(addon):
    seen, hits = {}, []
    for s in addon:
        for m in STRICT_DEF.finditer(s.code):
            name = m.group(1) or m.group(2) or m.group(3)
            first = seen.setdefault(name, s.rel)
            if first != s.rel:
                hits.append((s.rel, s.line(m.start()), "%s is also defined in %s" % (name, first)))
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


# What is done, the files that do it, and the way to it for all the others.
GAME_NAMES = "App/GameNames.lua"  # a list of names, none of them called
ONE_WAY = [
    (r"(?<!function )(?<![\w.])ns\.(?:RenderList|RenderPage|RenderXP|RenderDrawer|RenderChainPanel|RenderGives|RenderButtons|SwapAfterDraw)\b",
     ("Core/Draw.lua",), "a part drawn by hand: ns.Redraw (Core/Draw.lua) says which"),
    (r"\bOnMouseDown\b", ("Core/Press.lua", "Core/Scroll.lua", "UI/Frame/Swap.lua", "UI/Frame/Window.lua", "UI/List/ListRows.lua", "UI/List/RowParty.lua",
                          "UI/List/SortPanel.lua", "UI/Options/OptionsHand.lua"),
     "a press of its own: ns.Press (Core/Press.lua)"),
    (r"\bInCombatLockdown\b", ("Core/Core.lua", "App/Keys.lua", "UI/Pad/PadHand.lua"), "a fight asked about by hand: ns.InCombat (Core/Core.lua)"),
    (r"\bIsProtected\b", ("Core/Core.lua",), "a locked frame asked about by hand: ns.Locked (Core/Core.lua)"),
    (r"\bOnUpdate\b", ("Core/Clock.lua",), "a clock of its own: ns.EachFrame, ns.Watch or ns.WhileShown (Core/Clock.lua), guarded and in order"),
    (r"\bC_Timer\b", ("Core/Core.lua",), "a timer of its own: ns.After or ns.Every (Core/Core.lua), which keep an error for /cql check"),
    (r"\b(?:PlaySound|SOUNDKIT)\b", ("Core/Core.lua",), "a sound of its own: ns.Sound (Core/Core.lua) asks its setting"),
    (r"\bGLOBAL_MOUSE_DOWN\b", ("Core/Core.lua", "UI/Map/MapClick.lua"),
     "a press elsewhere caught by hand: ns.Elsewhere (Core/Core.lua)"),
    (r"\b(?:GetItemInfo|CreateFromItemID|GET_ITEM_INFO_RECEIVED|SetItemByID|SetQuestLogItem|HandleModifiedItemClick)\b", ("Core/Items.lua", "App/Check.lua"),
     "an item's name, tooltip or click by hand: ns.ItemInfo, ns.ItemTip, ns.ItemClick (Core/Items.lua)"),
    (r"\b(?:Get)?LibQuestieDB\b", ("Data/Questie.lua",), "QuestieDB reached by hand: ns.Questie.Lib (Data/Questie.lua)"),
    (r"\b(?:C_Reputation|GetFactionInfoByID|GetFactionDataByID)\b", ("Data/Faction.lua", "App/Check.lua"),
     "a faction read by hand: ns.Faction, ns.Standing (Data/Faction.lua)"),
    (r"\bGetPhysicalScreenSize\b", ("Core/Widgets.lua", "App/Check.lua"),
     "a pixel measured by hand: ns.Pixel, ns.Whole, ns.Thick (Core/Widgets.lua)"),
    (r'\brawget\(_G, (?!"(?:CleanQuestLog\w*|Questie\w*|(?:Get)?LibQuestieDB|QuestXP|Spoken|VoiceOver'
     r'|WorldMapFrame|QuestMapFrame|QuestLogPopupDetailFrame|ColorPickerFrame|QuestModelScene)"\))', (),
     "a name of the game's read as if it could be missing: read it straight (/cql check says when one is gone); rawget is for other"
     " add-ons and for what the game loads when it is first needed"),
    (r"(?m)^\s*(?:L|ns\.Layout)\.\w+(?:\.\w+)+ *(?:,[^=\n]*)?=(?!=)", ("Core/", "UI/Drawer/Pane/MapChain.lua"),
     "a size or a place of the window's changed by hand: L.Arrange (Core/Layout/Arrange.lua) puts every part where it goes"),
]


def lint_oneway(addon):
    return [(s.rel, s.line(m.start()), says) for pat, home, says in ONE_WAY
            for s in addon if not s.rel.startswith(home + (GAME_NAMES,)) for m in re.finditer(pat, s.code)]


def lint_guards(addon):
    """The game's names asked whether they are there, in the ways one asks: X and X.y(), not X, type(X), X or "words", X ~= nil."""
    names, table = set(), ""
    for word in re.search(r"\[\[(.*)\]\]", (ROOT / GAME_NAMES).read_text(encoding="utf-8"), re.S).group(1).split():
        if word.endswith(":"):
            table = word[:-1] + "."
            names |= {word[:-1], word.split(".")[0].rstrip(":")}
        else:
            names.add(table + word)
    a = "(%s)" % "|".join(sorted(map(re.escape, names), key=len, reverse=True))
    ways = re.compile(r'(?<![\w.:"])(?<!== )%s and [^\n]*\b\1\b|\bnot \(?%s\b(?!\s*[(.:\[])|\btype\(%s\)|(?<![\w.:"])%s (?:or ["\'{]|[~=]= nil)' % (a, a, a, a))
    return [(s.rel, s.line(m.start()), "asks whether the game has %s: it does (/cql check says when it is gone)" % next(filter(None, m.groups())))
            for s in addon for m in ways.finditer(s.code)]


MEMO = r"[\w.]*(?:[kK]ey|\bdrawn|\brestFor)"
MEMOS = [re.compile(r"(?m)^(\t*)if (%s) == (\w+) then\n\1\treturn[^\n]*\n\1end\n\1\2\b[^\n=]*= *\3\b" % MEMO),
         re.compile(r"(?m)^(\t*)if (\w+) == (%s) then\n\1\treturn[^\n]*\n\1end\n\1\3\b[^\n=]*= *\2\b" % MEMO),
         re.compile(r"(?m)^(\t*)if (%s) ~= (\w+) then *\n\1\t\2\b[^\n=]*= *\3\b" % MEMO)]


def lint_memos(addon):
    return [(s.rel, s.line(m.start()), "notes what it shows before drawing it: nil first, the key after the draw")
            for s in addon for pat in MEMOS for m in pat.finditer(s.code)]


def lint_kits(addon):
    hits = []
    for s in addon:
        for m in re.finditer(r"(?<![\w.])ns\.([A-Za-z_]\w*Kit)\b", s.code):
            folder = KITS.get(m.group(1))
            if folder is None:
                hits.append((s.rel, s.line(m.start()), "ns.%s is not a known area kit (add it to KITS)" % m.group(1)))
            elif not s.rel.startswith(folder):
                hits.append((s.rel, s.line(m.start()), "uses ns.%s outside %s" % (m.group(1), folder)))
        for m in re.finditer(r"(?<![\w.])(?:ns\.)?F\.(%s)\b" % "|".join(INSIDE), s.code):
            if not s.rel.startswith(INSIDE[m.group(1)]):
                hits.append((s.rel, s.line(m.start()), "reads F.%s, which %s is built of: ask it (as ns.ListParts)" % (m.group(1), INSIDE[m.group(1)])))
        if not s.rel.startswith("UI/Map/MapDock"):
            called = ["ns.MapDock"] + [m.group(1) for m in re.finditer(r"\blocal (\w+) = ns\.MapDock\b(?!\.)", s.code)]
            called += [a.strip() for m in re.finditer(r"\blocal ([\w, ]+?) = ([^\n]*\bns\.MapDock\b[^\n]*)", s.code)
                       for a, b in zip(m.group(1).split(","), m.group(2).split(",")) if b.strip() == "ns.MapDock"]
            for m in re.finditer(r"(?<![\w.])(?:%s)\.([a-z]\w*)" % "|".join(map(re.escape, dict.fromkeys(called))), s.code):
                hits.append((s.rel, s.line(m.start()), "reads or writes the docked map's own note %s: ask it (D.Here, D.Docked, D.Next: UI/Map/MapDock*.lua)" % m.group(1)))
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
SAVED_ALLOW = {}  # a saved key: why no add-on code reads it
UNUSED_ALLOW = {  # an ns function: why nothing in the add-on calls it
    "QuestRGB": "a frozen name: the ideas and list suites ask a level's colour with it",
    "ScrollDrawer": "a test hook: the chainrows suite scrolls the chain with it",
    "Resting": "a test hook: whether any of the settings' movement still runs",
}
ART_SRC = TOOLS / "art-src"


def stale_allow(table, where, live):
    """An allowlist entry whose exception is gone (`live` is the set of names that still need one)."""
    return [(where, 0, "allowlist entry %s no longer applies: take it off" % k) for k in sorted(set(table) - live)]


def lint_art(addon):
    """Every picture in Media/ is named by add-on Lua, and every file in tools/art-src/ by tools/make_art.py. Names, not
    paths: textures go through ns.MEDIA .. "Name" and helpers given a bare name (ns.Media, ns.SetIcon)."""
    code, hits, need = "\n".join(s.code for s in addon), [], set()
    for f in sorted(f for f in (ROOT / "Media").rglob("*") if f.is_file()):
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


ROWS = "Settings/Rows.lua"  # ns.SETTINGS, a row each
SHOWN = (ROWS, "UI/Options/", "UI/Edit/EditBoxes.lua", "UI/List/SortPanel.lua")  # where the player sets one: no reading of it
ROW = re.compile(r"^\t(\w+) = \{(.*?)(?=^\t\w+ = \{|^\})", re.M | re.S)
BY_NAME = re.compile(r"ns\.(?:Kept)?Setting\(\"(\w+)\"\)|ns\.(?:Keep|Try)Settings\(\{([^{}]*)\}\)")


def saved_keys(addon):
    """(keys, writes, rows): the db / cdb fields Settings/Settings.lua stores a value in (a line that only clears one
    doesn't count) and every row of Settings/Rows.lua that is saved there; the (file, line) of each key's writes; and
    the names of all the rows."""
    keys, writes, rows = {}, {}, set()
    lhs = re.compile(r"^[ \t]*((?:(?:ns\.)?c?db\.\w+\s*,\s*)*(?:ns\.)?c?db\.\w+)\s*=(?!=)(.*)$", re.M)
    for src in addon:
        for m in lhs.finditer(src.code) if src.rel == "Settings/Settings.lua" else []:
            line = src.line(m.start())
            clears = re.fullmatch(r"\s*nil(?:\s*,\s*nil)*\s*", m.group(2)) is not None
            for key in re.findall(r"c?db\.(\w+)", m.group(1)):
                writes.setdefault(key, set()).add((src.rel, line))
                if not clears:
                    keys.setdefault(key, (src.rel, line))
        for m in ROW.finditer(src.code) if src.rel == ROWS else []:
            rows.add(m.group(1))
            if not re.match(r"\s*outside = true", m.group(2)):
                keys.setdefault(m.group(1), (src.rel, src.line(m.start())))
    return keys, writes, rows


def lint_savedkeys(addon):
    """Every key Settings/ stores is read by some add-on code besides the lines that write it (its defaults and clearing
    lines) and where the player sets it: directly, by its name in a string (ns.Setting) or as a field of the table it is
    handed on in (ns.ListSize). And each name a setting is read, tried or saved by has a row."""
    keys, writes, rows = saved_keys(addon)
    need, hits = set(), []
    for s in addon:
        for m in BY_NAME.finditer(s.code):
            for name in [m.group(1)] if m.group(1) else re.findall(r"(?<![\w.])(\w+)\s*=(?!=)", m.group(2)):
                if name not in rows:
                    hits.append((s.rel, s.line(m.start()), "no setting %s: each has its row in %s" % (name, ROWS)))
    for key, (f, line) in sorted(keys.items()):
        read = any((s.rel, n) not in writes.get(key, ()) for s in addon for n in s.reads["db"].get(key, ()))
        if not read:
            read = any(key in s.reads["text"] or key in s.reads["field"] for s in addon if not s.rel.startswith(SHOWN))
        if not read:
            need.add(key)
            if key not in SAVED_ALLOW:
                hits.append((f, line, "saved key %s: no add-on code reads it (clear it in LoadSettings and drop its "
                             "writes, or allow it in SAVED_ALLOW with the reason)" % key))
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
        if any((s.rel, n) != (f, line) for s in addon for n in s.reads["ns"].get(name, []) + s.reads["text"].get(name, [])):
            continue
        need.add(name)
        if name in UNUSED_ALLOW:
            continue
        by = "only the tests use it" if re.search(r"(?<![\w.])ns\.%s\b" % name, test_code) else "nothing uses it"
        hits.append((f, line, "ns.%s: %s (remove it%s, or allow it in UNUSED_ALLOW with the reason)"
                     % (name, by, ", a frozen name, only with the user's OK" if "ns." + name in frozen else "")))
    return hits + stale_allow(UNUSED_ALLOW, "tools/prereview.py UNUSED_ALLOW", need)


# ---------------------------------------------------------------------------------------------------- checks
DOC_LIMITS = {"AGENTS.md": 5000, "docs/STATUS.md": 3000, "docs/testing.md": 10000, "docs/agents/workflow.md": 10000,
              "docs/probes.md": 8000, "docs/decisions.md": 3000}
SECTION = 7000  # bytes of what is read by part: a section of docs/decisions/ or docs/areas.md, a topic of docs/agents/quirks/
POINTER = re.compile(r"(?<![\w./\\-])docs/[\w./-]+\.md\b")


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


def pages(folder):
    """The pages of a docs folder ("docs/decisions/"), by path."""
    return [folder + p.name for p in sorted((ROOT / folder).glob("*.md"))]


def lint_docs():
    hits, whole = [], {**DOC_LIMITS, **{rel: SECTION for rel in pages("docs/agents/quirks/")}}
    for rel in [*whole, "docs/areas.md", *pages("docs/decisions/")]:
        path = ROOT / rel
        if not path.exists():
            continue
        data = path.read_bytes()
        if len(data) > whole.get(rel, len(data)):
            hits.append((rel, 1, "%d bytes (over %d)" % (len(data), whole[rel])))
        fenced, start, size = False, 1, 0  # a table row or a line in a ``` block can't wrap: only prose is held to 200
        for i, line in enumerate(data.decode("utf-8", "replace").splitlines(), 1):
            if line.startswith("```"):
                fenced = not fenced
            elif len(line) > 200 and not fenced and not line.startswith("|"):
                hits.append((rel, i, "line of %d characters (over 200)" % len(line)))
            if line.startswith("## "):
                start, size = i, 0
            size += len(line.encode("utf-8")) + 1
            if rel not in whole and size > SECTION >= size - len(line.encode("utf-8")) - 1:
                hits.append((rel, start, "a section over %d bytes: split it" % SECTION))
    # the page that tells of a folder's pages (AGENTS.md: the bullet that names the folder) names each, and no other
    for rel, part, folder in (("docs/areas.md", "", "docs/decisions/"), ("AGENTS.md", r"^- [^`\n]*`docs/agents/quirks/`.*?(?=^- |\Z)",
                                                                        "docs/agents/quirks/")):
        text = (ROOT / rel).read_text(encoding="utf-8")
        text = text if not part else "".join(re.findall(part, text, re.M | re.S))
        named, there = {folder + n for n in re.findall(r"`([\w-]+\.md)`", text)}, set(pages(folder))
        hits += [(rel, 1, "names %s, which isn't there" % n if n in named else "doesn't name %s: nobody would read it" % n)
                 for n in sorted(there ^ named)]
    for path in sorted(p for kind in ("lua", "py", "md", "yml") for p in ROOT.rglob("*." + kind)):
        rel = path.relative_to(ROOT).as_posix()
        if not rel.startswith(("docs/history/", ".git/", ".claude/")):
            for i, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
                hits += [(rel, i, "points at %s, which isn't there" % name) for name in POINTER.findall(line) if not (ROOT / name).exists()]
    return hits


ENV = dict(os.environ, PYTHONIOENCODING="utf-8", PYTHONDONTWRITEBYTECODE="1")
COMMANDS = [("check_lua", "tools/check_lua.py"), ("check_toc", "tools/check_toc.py"), ("gamenames", "tools/gamenames.py"),
            ("self check_lua", "tools/check_lua.py", "--self-test"), ("self check_toc", "tools/check_toc.py", "--self-test"),
            ("self shotdiff", "tools/shotdiff.py", "--self-test"), ("self locals", "tools/locals.py", "--self-test"),
            ("self profile", "tools/profile.py", "--self-test"),
            ("self release", "tools/release.py", "--self-test"), ("self zipcheck", "tools/zipcheck.py", "--self-test"),
            ("self prereview", "tools/prereview.py", "--self-test"), ("self where", "tools/where.py", "--self-test"),
            ("self sync_game", "tools/sync_game.py", "--self-test"), ("self space", "tools/space.py", "--self-test"),
            ("self repomap", "tools/repomap.py", "--self-test"), ("self unmissed", "tools/unmissed.py", "--self-test"),
            ("self runtests", "tools/runtests.py", "--self-test"), ("self strip", "tools/strip.py", "--self-test"),
            ("self game_versions", "tools/game_versions.py", "--self-test"),
            ("self quest_choices", "tools/quest_choices.py", "--self-test"),
            ("art", "tools/make_art.py", "--check"), ("tests", "tools/runtests.py"), ("perf", "tools/profile.py", "--check")]


def tool(label):
    """A check's name in its failure lines: its tool and flags, e.g. "release --self-test"."""
    c = next(c for c in COMMANDS if c[0] == label)
    return " ".join([Path(c[1]).stem, *c[2:]])


def start():
    """Starts every check at once (they are separate processes); checks() gathers every one of them."""
    return {c[0]: subprocess.Popen([sys.executable, *c[1:]], cwd=ROOT, env=ENV, stdout=subprocess.PIPE,
                                   stderr=subprocess.STDOUT) for c in COMMANDS}


def result(procs, key):
    p = procs[key]
    text = p.communicate()[0].decode("utf-8", "replace")
    return p.returncode, [line.rstrip() for line in text.splitlines() if line.strip()]


def failed(label, code, out, picked=()):
    """A failed check's lines, each starting with its tool: the lines picked from its output, else all of it, else its
    exit code (a check that dies without a word fails too)."""
    return ["%s: %s" % (tool(label), line.strip()) for line in (picked or out or ["exit %s, no output" % code])]


def checks(procs):
    """Gathers every started check (procs: label -> process, in COMMANDS' order): (failure lines, summary parts). Any nonzero
    exit fails and names its tool."""
    res = {label: result(procs, label) for label in procs}
    fails, parts = [], []
    for label in ("check_lua", "check_toc", "gamenames"):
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
        m = re.match(r"TOTAL (\d+) tests, (\d+) failed; (\d+) mistakes, (\d+) missed", tally)
        if code or not m:
            fails += failed("tests", code, out, [line for line in out if line.startswith(("  FAIL", "       "))])
        n = [int(x) for x in m.groups()] if m else []
        parts.append("tests %d/%d, mistakes noticed %d/%d" % (n[0] - n[1], n[0], n[2] - n[3], n[2]) if m else "tests ?")
    code, out = res.pop("perf")
    if code:
        fails += failed("perf", code, out, [line[5:] for line in out if line.startswith("FAIL ")])
    parts.append("perf budget")
    for label, (code, out) in res.items():  # a check added to COMMANDS without a step above still counts
        if code:
            fails += failed(label, code, out)
    return fails, parts


def self_test():
    """The gathering on stand-in processes: a clean run passes; every check that exits nonzero, with output or none, fails and
    names its tool."""
    class Done:
        def __init__(self, code=0, text=""):
            self.returncode, self.text = code, text

        def communicate(self):
            return self.text.encode("utf-8"), None

    clean = {"art": "art check: 37/37 textures OK", "tests": "TOTAL 5 tests, 0 failed; 4 mistakes, 0 missed"}
    labels = [c[0] for c in COMMANDS]

    def gather(bad=None, text=""):
        return checks({k: Done(1, text) if k == bad else Done(0, clean.get(k, "")) for k in labels})[0]

    problems = ["a clean run fails: " + line for line in gather()]
    for label in labels:
        for text in ("", "FAIL something"):
            fails = gather(label, text)
            if not any(f.startswith(tool(label) + ": ") for f in fails):
                problems.append("%s exiting 1 (%s) isn't named: %s" % (label, repr(text), fails))
    for line in problems:
        print("FAIL " + line)
    print("prereview self-test: %s" % ("%d problem(s)" % len(problems) if problems else "ok"))
    return 1 if problems else 0


def main():
    ap = argparse.ArgumentParser(description="Offline checks and lints, failures only.")
    ap.add_argument("--self-test", action="store_true", help="check the gathering of results on stand-in processes")
    ap.add_argument("--full", "--read-only", action="store_true", help="as every run is now; taken for older notes")
    a = ap.parse_args()
    if a.self_test:
        return self_test()
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import lowprio
    lowprio.lower()  # the game first: every check started below inherits it (tools/lowprio.py)

    procs = start()
    addon, tests = addon_sources(), test_sources()
    names_hits, names_note = lint_names(addon)
    lint_notes = []
    lints = {
        "header": lint_header(addon, tests), "banners": lint_banners(addon), "size": lint_size(addon),
        "owners": lint_owners(addon), "oneway": lint_oneway(addon), "guards": lint_guards(addon), "memos": lint_memos(addon),
        "fkeys": lint_fkeys(addon), "defs": lint_defs(addon), "names": names_hits,
        "listrules": lint_listrules(addon), "kits": lint_kits(addon), "tokens": lint_tokens(addon),
        "testnames": lint_testnames(addon, tests), "docs": lint_docs(),
        "art": lint_art(addon), "savedkeys": lint_savedkeys(addon), "unused": lint_unused(addon, tests),
    }
    if names_note:
        del lints["names"]
        lint_notes.append(names_note)
    lint_fails = ["lint %s: %s:%s: %s" % (name, f, line, msg) for name, hits in lints.items() for f, line, msg in hits]
    fails, parts = checks(procs)
    notes = lint_notes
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
