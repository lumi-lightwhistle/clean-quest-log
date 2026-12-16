"""Compares Clean Quest Log's copies of Clean Quest Tracker code with CQT itself. Read only; run by hand, not in
prereview (CQT may be absent).

Usage: python tools/cqt_drift.py [CQT folder]

CQT is the folder given, else $CQT_DIR, else the installed CleanQuestTracker beside the installed add-on (the path in
CLAUDE.local.md), else the sibling checkout ..\\Clean Quest Tracker. Prints CQT's version; for each pair of copies, how
alike they are (0..1: difflib on the code's characters without comments, blank lines or case) and the game API names
one side uses and the other doesn't; then the facts one side has and the other lacks. What to do about a drift is the
user's call (CQT is public, CQL private: no shared library).
"""
import difflib
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from sync_game import installed_dir  # noqa: E402

# label: (CQL file, CQL names, CQT file, CQT names); a name is a function's, or a table's (TYPE_LETTERS)
PAIRS = {
    "party: Questie's comms": ("Data/Party.lua", ["questieComms"], "Tracker/Party.lua", ["QuestieComms"]),
    "party: a member's answer": ("Data/Party.lua", ["answer"], "Tracker/Party.lua", ["Answer"]),
    "party: Questie's names": ("Data/Party.lua", ["questieNames"], "Tracker/Party.lua", ["QuestieNames"]),
    "party: progress by GUID": ("Data/Party.lua", ["progressGUIDs"], "Tracker/Party.lua", ["ProgressGUIDs"]),
    "type letters: the table": ("UI/List/ListRules.lua", ["TYPE_LETTERS"], "Tracker/Tracker.lua", ["TYPE_LETTERS"]),
    "type letters: the rule": ("UI/List/ListRules.lua", ["Logic.TypeLetter"], "Tracker/Tracker.lua", ["T.TypeLetter"]),
    "title colour": ("Core/QuestColors.lua", ["ns.QuestTitleRGB"], "Tracker/Tracker.lua", ["T.Title"]),
    "search: clicks outside": ("UI/Header/Search.lua", ["watchClicks"], "UI/FrameSearch.lua", ["WatchClicks"]),
    "search: the line": ("UI/Header/Search.lua", ["layLine"], "UI/FrameSearch.lua", ["LayoutLine"]),
    "search: open and close": ("UI/Header/Search.lua", ["ns.OpenSearch", "ns.CloseSearch"], "UI/FrameSearch.lua",
                               ["F.OpenSearch", "F.CloseSearch"]),
    "track and untrack": ("Data/QuestActions.lua", ["watchLimit", "toggleTrack"], "Tracker/Tracker.lua",
                          ["OpenQuestMenu"]),
}
# label: (pattern, CQL file, CQT file)
FACTS = {
    "the 25-watch fallback": (r"\bor 25\b", "Data/QuestActions.lua", "Tracker/Tracker.lua"),
    "the can-untrack check": (r"QuestUtil\.CanRemoveQuestWatch", "Data/QuestActions.lua", "Tracker/Tracker.lua"),
}
API = re.compile(r"\b(?:C_[A-Za-z]+|QuestUtil|Constants|Questie\w*)(?:\.\w+)+|\b(?:MAX_[A-Z_]+|Unit[A-Z]\w+|Get[A-Z]\w+)\b")


def find_cqt():
    for p in sys.argv[1:2] + [os.environ.get("CQT_DIR")]:
        if p:
            return Path(p)
    game = installed_dir()
    if game and (game.parent / "CleanQuestTracker").is_dir():
        return game.parent / "CleanQuestTracker"
    return ROOT.parent / "Clean Quest Tracker"


def chunk(text, name):
    """The source of function or table `name` (from its first line to the end at its own indent), or ''."""
    lines = text.splitlines()
    head = re.compile(r"^(\s*)(?:local\s+)?(?:function\s+%s\s*\(|%s\s*=\s*(?:function\s*\(|\{))" % (
        re.escape(name), re.escape(name)))
    for i, line in enumerate(lines):
        m = head.match(line)
        if not m:
            continue
        if line.rstrip().endswith("}") and "{" in line:  # a one-line table
            return line
        stop = re.compile(r"^%s(end|\})\b" % re.escape(m.group(1)))
        for j in range(i + 1, len(lines)):
            if stop.match(lines[j]):
                return "\n".join(lines[i:j + 1])
    return ""


def code(src):
    out = []
    for line in src.splitlines():
        line = re.sub(r"--.*$", "", line) if line.count('"') % 2 == 0 else line
        line = line.strip().lower()
        if line:
            out.append(line)
    return out


def main():
    cqt = find_cqt()
    toc = next(cqt.glob("*.toc"), None)
    if not toc:
        print("CQT not found at %s (give its folder, or set CQT_DIR)" % cqt)
        return 1
    ver = re.search(r"^## Version:\s*(\S+)", toc.read_text(encoding="utf-8-sig"), re.M)
    print("CQT %s at %s" % (ver.group(1) if ver else "?", cqt))
    for label, (mine, my_names, theirs, their_names) in PAIRS.items():
        a = "\n".join(chunk((ROOT / mine).read_text(encoding="utf-8"), n) for n in my_names)
        b = "\n".join(chunk((cqt / theirs).read_text(encoding="utf-8"), n) for n in their_names)
        if not a.strip() or not b.strip():
            print("%-30s  not found (%s)" % (label, mine if not a.strip() else theirs))
            continue
        ratio = difflib.SequenceMatcher(None, " ".join(code(a)), " ".join(code(b)), autojunk=False).ratio()
        ca, cb = set(API.findall(a)), set(API.findall(b))
        diff = "; ".join(s for s in ("only CQL: " + ", ".join(sorted(ca - cb)) if ca - cb else "",
                                      "only CQT: " + ", ".join(sorted(cb - ca)) if cb - ca else "") if s)
        print("%-30s  %.2f  %s" % (label, ratio, diff))
    for label, (pat, mine, theirs) in FACTS.items():
        a = bool(re.search(pat, (ROOT / mine).read_text(encoding="utf-8")))
        b = bool(re.search(pat, (cqt / theirs).read_text(encoding="utf-8")))
        print("%-30s  %s" % (label, "both" if a and b else "CQL lacks it" if b else "CQT lacks it" if a else "neither"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
