"""Makes Data/QuestChoices.lua, our own list of what the quests with a choice of items give (why: docs/decisions/quest-rewards.md), from the
game's own file of quests: what its server answered, word for word. How to bring the list up to date: docs/RELEASING.md, "What quests give".

Usage: python tools/quest_choices.py            what the game's file would change in the list; writes nothing
       python tools/quest_choices.py --write    and writes the list
       ... --file FILE [FILE ...]               other files than the installed game's
       python tools/quest_choices.py --self-test

The game writes the file (Cache/WDB/<language>/questcache.wdb) when it is shut: the quests it was asked about since the last patch. One that isn't
in it keeps its place in the list; one that is, and gives no choice any more, goes. Of several files only those of the newest game count. Exit 1,
nothing written, when that can't be trusted: a file isn't laid out as known, is older than the list, says something else of a quest than another
file, or of more than one quest in ten that the list has too (its layout, then, more likely than the quests), or has fewer than half of the list's
quests, too few to tell; or the list itself has a word that isn't one of its own.
"""
import argparse
import re
import struct
import sys
import tempfile
from pathlib import Path

import sync_game

ROOT = Path(__file__).resolve().parent.parent
LIST = ROOT / "Data" / "QuestChoices.lua"
HEAD = """-- Clean Quest Log: every quest with a choice of items, and what it gives, in the words of the game's server: our own list, for the choices the
-- game leaves out (Data/QuestGives.lua, docs/decisions/quest-rewards.md). Made by tools/quest_choices.py: don't edit it, don't read it whole.
-- %d quests, game build %d.
local _, ns = ...

----------------------------------------
-- " quest=choices:item,item,...": how many there are to choose from, those first, then what else it gives; "x5": five of it
----------------------------------------
ns.QUEST_CHOICES = [[
%s
]]
"""
WIDTH = 150
REWARDS, CHOICES = 29, 45  # where they start in a quest's record, in whole numbers: 4 x (item, amount, drop, drop's amount), 6 x (item, amount, picture)


class Unknown(Exception):
    """A file isn't laid out as this tool knows it."""


def quests(data):
    """(the game's build, { quest: what it gives as text, or None when there is nothing to choose }) of a questcache.wdb."""
    if data[:4] != b"TSQW":
        raise Unknown("not the game's file of quests")
    out, at = {}, 24
    while at + 8 <= len(data):
        quest, size = struct.unpack_from("<II", data, at)
        at += 8
        if not quest:
            break
        what = gives(quest, data[at:at + size])
        if out.get(quest, what) != what:
            raise Unknown("it has quest %d twice, each time another" % quest)
        out[quest] = what
        at += size
    if at != len(data) or not out:
        raise Unknown("it doesn't end where its last quest does")
    return struct.unpack_from("<I", data, 4)[0], out


def checked(quest, choices, given):
    """What a quest gives as text, of [(item, amount)] each; None when there is nothing to choose. Unknown for what no quest gives."""
    if len(choices) > 6 or len(given) > 4 or choices and len(dict(choices + given)) < len(choices + given) or not all(
            0 < item < 1000000 and 0 < n <= 10000 for item, n in choices + given):
        raise Unknown("quest %d gives %s and %s" % (quest, choices, given))
    words = ["%d" % item + ("x%d" % n if n != 1 else "") for item, n in choices + given]
    return "%d:%s" % (len(choices), ",".join(words)) if choices else None


def gives(quest, record):
    if len(record) < 4 * (CHOICES + 18) or struct.unpack_from("<I", record)[0] != quest:
        raise Unknown("quest %d's record doesn't start with it" % quest)

    def items(start, count, step, spare):
        found = []
        for k in range(count):
            n = struct.unpack_from("<%di" % step, record, 4 * (start + k * step))
            if (n[0] == 0 and n[1]) or any(n[spare:]):
                raise Unknown("quest %d gives %s" % (quest, n))
            if n[0] and len(found) < k:
                raise Unknown("quest %d has an empty place before an item" % quest)
            found += [n[:2]] if n[0] else []
        return found
    return checked(quest, items(CHOICES, 6, 3, 2), items(REWARDS, 4, 4, 4))


def read_list(text):
    """(the game's build it was made of, { quest: what it gives as text }) of the Lua list; 0 and none for no text."""
    if not text:
        return 0, {}
    body, head = re.search(r"\[\[(.*?)\]\]", text, re.S), re.search(r"-- (\d+) quests, game build (\d+)", text)
    found = {}
    for word in body[1].split() if body else []:
        m = re.fullmatch(r"(\d+)=((\d+):(\d+(?:x\d+)?(?:,\d+(?:x\d+)?)*))", word)
        its = [(int(item), int(n or 1)) for item, n in re.findall(r"(\d+)(?:x(\d+))?", m[4])] if m else []
        if not m or int(m[1]) in found or checked(int(m[1]), its[:int(m[3])], its[int(m[3]):]) != m[2]:
            raise Unknown("%r in it" % word)
        found[int(m[1])] = m[2]
    if not head or int(head[1]) != len(found):
        raise Unknown("%d quests in it, not as many as it says" % len(found))
    return int(head[2]), found


def written(listed, build):
    lines = [""]
    for quest in sorted(listed):
        entry = " %d=%s" % (quest, listed[quest])
        if len(lines[-1]) + len(entry) > WIDTH:
            lines.append("")
        lines[-1] += entry
    return HEAD % (len(listed), build, "\n".join(lines))


def merged(have, said):
    """(the list with a file's word on its quests, { quest: (before, after) } of those that differ)."""
    new = {**have, **said}
    new = {quest: what for quest, what in new.items() if what}
    return new, {q: (have.get(q), new.get(q)) for q in {**have, **new} if have.get(q) != new.get(q)}


def game_files():
    game = sync_game.installed_dir()
    return sorted(game.parents[2].glob("Cache/WDB/*/questcache.wdb")) if game else []


def self_test():
    def record(quest, choices=(), given=(), drop=0):
        n = [0] * 80
        n[0] = quest
        for k, (item, count) in enumerate(given):
            n[REWARDS + 4 * k:REWARDS + 4 * k + 4] = [item, count, drop, drop and 1]
        for k, (item, count) in enumerate(choices):
            n[CHOICES + 3 * k:CHOICES + 3 * k + 2] = [item, count]
        body = struct.pack("<80i", *n)
        return struct.pack("<II", quest, len(body)) + body

    def wdb(*records):
        return b"TSQW" + struct.pack("<I", 7) + b"\0" * 16 + b"".join(records) + b"\0" * 8
    failed = []

    def check(what, got, want):
        if got != want:
            failed.append("FAIL %s: %r, want %r" % (what, got, want))

    def refused(what, data):
        try:
            quests(data)
            failed.append("FAIL %s: read all the same" % what)
        except Unknown:
            pass
    good = wdb(record(9, [(35, 1), (7, 5)], [(12, 1), (13, 20)], drop=4), record(14, given=[(1, 1)]), record(114, [(8, 1)]))
    check("a file", quests(good), (7, {9: "2:35,7x5,12,13x20", 14: None, 114: "1:8"}))
    refused("another file", b"BDNW" + good[4:])
    refused("a file cut short", good[:-20])
    refused("a file with none", wdb())
    refused("another quest's record", good.replace(struct.pack("<I", 114) + struct.pack("<i", 0), struct.pack("<II", 115, 0), 1))
    refused("an amount where an item was", wdb(record(9, [(35, 0)])))
    refused("an item no game has", wdb(record(9, [(1 << 30, 1)])))
    refused("a choice after an empty place", wdb(record(9, [(0, 0), (35, 1)])))
    refused("a quest twice, each time another", wdb(record(9, [(35, 1)]), record(9, [(36, 1)])))
    check("a quest twice, the same", quests(wdb(record(9, [(35, 1)]), record(9, [(35, 1)])))[1], {9: "1:35"})
    whole = written({9: "1:35", 14: "2:1,2"}, 7)
    for spoilt in ("fourteen=2:1,2", "14=2:1,2Z", "14=2:1", "14=2:1,,2", "9=1:35", "14=7:1,2", "14=0:1", "14=2:1,2x0", "14=2:0,2", "14=2:1,1", "14=2:1,2,2", "14=2:1,2,3,3", "14=2:1,2x10001",
                   "14=2:1,2x1", "14=1:1,2,3,4,5,6"):
        try:
            read_list(whole.replace("14=2:1,2", spoilt))
            failed.append("FAIL a list with %s in it: read all the same" % spoilt)
        except Unknown:
            pass
    have = {9: "1:35", 14: "2:1,2", 20: "2:3,4"}
    new, changed = merged(have, quests(good)[1])
    check("merged", new, {9: "2:35,7x5,12,13x20", 20: "2:3,4", 114: "1:8"})
    check("what changed", changed, {9: ("1:35", "2:35,7x5,12,13x20"), 14: ("2:1,2", None), 114: (None, "1:8")})
    check("the list read back", read_list(written(new, 7)), (7, new))
    many = {q: "3:%d,%d,%d" % (q, q + 1, q + 2) for q in range(1, 900)}
    check("a long one read back", read_list(written(many, 7)), (7, many))
    check("no line too long", max(map(len, written(many, 7).splitlines())) <= WIDTH, True)
    with tempfile.TemporaryDirectory() as folder:
        file, target = Path(folder) / "questcache.wdb", Path(folder) / "QuestChoices.lua"

        def listed():
            return read_list(target.read_text(encoding="utf-8"))[1] if target.exists() else {}
        file.write_bytes(good)
        for write, want in ((False, {}), (True, quests(good)[1])):
            check("run", run([file], write, target, print_=lambda text: None), 0)
            check("written", listed(), {q: w for q, w in want.items() if w})
        other = Path(folder) / "other.wdb"
        both, seven = {9: "2:35,7x5,12,13x20", 114: "1:8"}, struct.pack("<I", 7)
        for what, data, files, want in (
                ("an older game's beside it", wdb(record(9, [(1, 1)])).replace(seven, struct.pack("<I", 6), 1), [file, other], 0),
                ("an older game's alone", wdb(record(9), record(114, [(8, 1)])).replace(seven, struct.pack("<I", 6), 1), [other], 1),
                ("a newer one with too little to tell", wdb(record(20, [(1, 1)])).replace(seven, struct.pack("<I", 8), 1), [file, other], 1),
                ("the same game's with too little to tell", wdb(record(20, [(1, 1)])), [file, other], 1),
                ("the same game's, another word on a quest", wdb(record(9, [(1, 1)])), [file, other], 1)):
            other.write_bytes(data)
            check(what, run(files, True, target, print_=lambda text: None), want)
            check(what + ": the list as it was", listed(), both)
        target.write_text(written(many, 7), encoding="utf-8")
        for what, records in (("something else of them all", [record(q, [(5, 1), (6, 1)]) for q in many]),
                              ("too few of them to tell", [record(q, [(q, 1), (q + 1, 1), (q + 2, 1)]) for q in range(1, 400)])):
            file.write_bytes(wdb(*records))
            check("a file with " + what, run([file], True, target, print_=lambda text: None), 1)
            check("the list as it was", listed(), many)
        target.write_text("ns.QUEST_CHOICES = {}", encoding="utf-8")
        check("a list that can't be read", run([file], True, target, print_=lambda text: None), 1)
    print("\n".join(failed + ["quest_choices self-test: " + ("%d problem(s)" % len(failed) if failed else "ok")]))
    return 1 if failed else 0


def run(files, write, target=LIST, print_=print):
    file, said, found = target, {}, []
    try:
        made, have = read_list(target.read_bytes().decode("utf-8") if target.exists() else "")
        for file in files:
            found.append((*quests(Path(file).read_bytes()), file))
        build = max(f[0] for f in found)
        for its, new, file in found:
            print_("%s: %d quests, %d with a choice (game build %d%s)" % (
                file, len(new), sum(map(bool, new.values())), its, "" if its == build else ": left out, an older game's"))
            if its < made and its == build:
                raise Unknown("older than the list, which is of build %d" % made)
            another = [q for q in new if its == build and said.get(q, new[q]) != new[q]]
            if another:
                raise Unknown("quest %d gives something else than in the file before it" % another[0])
            said.update(new if its == build else {})
    except Unknown as why:
        print_("quest_choices: %s: %s; nothing written" % (file, why))
        return 1
    new, changed = merged(have, said)
    for q, (before, after) in sorted(changed.items()):
        if before:
            print_("  %d: %s, was %s" % (q, after or "no choice", before))
    print_("the list: %d quests, now %d (%d new, %d changed, %d gone); %d of them not in the files, kept" % (
        len(have), len(new), sum(not b for b, a in changed.values()), sum(bool(a and b) for b, a in changed.values()),
        sum(not a for b, a in changed.values()), len(set(have) - set(said))))
    for its, its_word, file in found:  # (each for itself: one read right says nothing of another)
        both = [q for q in have if q in its_word and its == build]
        if sum(its_word[q] != have[q] for q in both) * 10 > len(both):
            print_("%s: more than one in ten of the quests it and the list have are another now: look at its layout first; nothing written" % file)
            return 1
        if its == build and len(both) * 2 < len(have):
            print_("%s: too few of the list's quests are in it to tell whether it is read right: ask the game for all first; nothing written" % file)
            return 1
    if write:
        target.write_bytes(written(new, build).encode("utf-8"))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--file", nargs="+", type=Path)
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    if a.self_test:
        return self_test()
    files = a.file or game_files()
    if not files:
        print("no file of quests found: --file FILE")
        return 2
    return run(files, a.write)


if __name__ == "__main__":
    sys.exit(main())
