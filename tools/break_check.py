"""Shows each test suite failing once (PLAN.md 6.2; docs/history/RESTRUCTURE-PLAN.md 5.1 and 5.2): for every suite, copy the add-on
to a temporary folder, break the rule that suite guards, run only that suite there, and expect it to fail on the
assertion the break names. A break is a text found exactly once across the add-on's Lua files (by discovery, as
check_toc.py finds them), so a move doesn't touch it; a step that rewrites a break's text updates it here. A break
counts only when the broken add-on still loads and logs in (on the stub, with the mock's log and Questie) and some
failing test's name or error holds its assertion text, so a load error can't pass for a caught break. A suite may
have a list of breaks; it counts when every one does. One line per suite goes to tests/break-log.txt (rewritten every
run).
Exit 1 if a suite still passes with a rule broken, fails on another assertion, a break's text isn't found exactly
once, or a broken add-on doesn't load.

Usage: python tools/break_check.py [suite ...]
       python tools/break_check.py --show [suite ...]   also print every failing test's error (to name an assertion)
"""
import datetime
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from check_toc import addon_lua  # noqa: E402

# suite: {old: the text to replace, new: its replacement, rule: the rule it breaks, expect: the assertion it must trip
# (its message, or for an assertion without one its test's name)}, or a list of them.
BREAKS = {
    "abandon": {"old": "if C_QuestLog.GetAbandonQuest() ~= id then", "new": "if false then",
                "rule": "Accept abandons whatever quest is staged",
                "expect": "a staged quest other than ours means no AbandonQuest"},
    "chain": {"old": "elseif step < curStep then", "new": "elseif step <= curStep then",
              "rule": "a step on the current step counted as done",
              "expect": "a same-step sibling ordered before the current quest is marked next"},
    "chainrows": {"old": "h + P.cy - K.BeadStop(B, nextState))", "new": "h + P.cy)",
                  "rule": "a thread runs into the next bead", "expect": "to the next bead"},
    "check": {"old": "local p = ph / uh", "new": "local p = pw / uh", "rule": "p from the screen width",
              "expect": "FAIL|r window in pixels"},
    "details": [{"old": "e.final = ok and e.named and e.confirmed and e.desc ~= nil",
                 "new": "e.final = ok and e.desc ~= nil", "rule": "unconfirmed or unnamed reads cached as final",
                 "expect": "not cached"},
                {"old": "if id and not D.cache[id] and waitsFor(D.last[id], itemID) then",
                 "new": "if id and not D.cache[id] then", "rule": "every item event re-reads an uncached page",
                 "expect": "an item the page doesn't show: no read"}],
    "dispatch": {"old": "list[#list + 1] = fn",
                 "new": 'table.insert(list, event == "QUEST_TURNED_IN" and 1 or #list + 1, fn)',
                 "rule": "QUEST_TURNED_IN's second handler runs first",
                 "expect": "dispatch trace differs from tests/golden/dispatch.trace"},
    "golden": [
        {"old": 'zone = hex("e4dfd2"),', "new": 'zone = hex("e4dfd3"),', "rule": "a colour token one step off",
         "expect": "frame tree differs from tests/golden/"},
        {"old": 'row.hover = row:CreateTexture(nil, "BACKGROUND", nil, 4)',
         "new": 'row.hover = row:CreateTexture(nil, "BACKGROUND", nil, 3)',
         "rule": "a chain row texture one sublevel down", "expect": "frame tree differs from tests/golden/"},
    ],
    "ideas": {"old": 'default = "posts", redraw = "RenderXP" },', "new": 'default = "posts", redraw = "RenderList" },',
              "rule": "switching the XP bar's dividers redraws the list, not the bar", "expect": "hairlines at once"},
    "keys": {"old": "ns.Hide() -- Esc: the whole window, in one press", "new": "return", "rule": "Esc closes nothing",
             "expect": "one Esc: the whole window"},
    "gate": {"old": "if not (old and same(old, new, true)) then", "new": "if true then",
             "rule": "every request rebuilds and redraws", "expect": "the same model"},
    "layout": {"old": "list = { x = 6.1, y = 55.14,", "new": "list = { x = 7.1, y = 55.14,",
               "rule": "the list pane one unit right", "expect": "div#win>div.list:1.x"},
    "list": {"old": "\t\t\t\ton = not S.qShut[z]", "new": "\t\t\t\ton = not closed[z]",
             "rule": "a search ignores zones shut for it", "expect": "a zone name match, opened despite being closed"},
    "focus": {"old": "\telse\n\t\tns.ToggleTrack(id)\n\tend\n\tns.SetFocus(id)", "new": "\tend\n\tns.SetFocus(id)",
              "rule": "the quest icon focuses an untracked quest without tracking it", "expect": "tracked first"},
    "live": {"old": "C_Timer.After(0.5, function()", "new": "C_Timer.After(5, function()",
             "rule": "the follow-up rebuild 5 s late", "expect": "the follow-up shows the new count"},
    "mapmode": {"old": "ns.PlaceBox(F.mmMap, f, B.map)", "new": "ns.PlaceBox(F.mmMap, f, L.page)",
                "rule": "the map's slot over the page instead of its box", "expect": "the map's place"},
    "looks": {"old": "\tLogic.GoalRows(row, rows)", "new": "\t-- no goal rows",
              "rule": "Blizzard's bars draw no objectives under their quests", "expect": "goal rows under each quest"},
    "marks": {"old": "if not (id and id == ctx.ui) then", "new": "if not id then",
              "rule": "our marks drawn on whatever map the game shows", "expect": "hidden on another map"},
    "options": {"old": "L.row.h = L.row.base + (tonumber(gap) or 0)", "new": "L.row.h = L.row.base",
                "rule": "the quest spacing never reaches the list's rows", "expect": "pitch 19"},
    "swap": {"old": "local pageY = swap and top or (gripY + M.grip.h)", "new": "local pageY = gripY + M.grip.h",
             "rule": "Swap's page stays under the grip's place instead of taking the whole box",
             "expect": "the page y"},
    "swapmotion": {"old": "local dur = M.open * (fwd and 1 or M.back)", "new": "local dur = M.open",
                   "rule": "Back takes as long as the open", "expect": "turned and done within a Back"},
    "mapchain": {"old": 'local right = (B.side == "right") == (place ~= "far")', "new": 'local right = B.side == "right"',
                 "rule": "the far drawer opens at the near edge", "expect": "far: the map's left edge"},
    "maprules": {"old": "if #objs == #goals then", "new": "if false then",
                 "rule": "objectives never matched to goals by index", "expect": "same length: by index"},
    "pagefx": {"old": "return th + R.gap + R.line", "new": "return th", "rule": "no room under the title for its ink rule",
               "expect": "whole title lines above the rule"},
    "places": {"old": "ctx.ui = ctx.z and Q.UiMap(ctx.z)", "new": "ctx.ui = ctx.z and Q.UiMap(40)",
               "rule": "the map stays on one zone whatever the quest's place", "expect": "the chosen zone's map"},
    "redirect": {"old": "\tR.driver:SetScript(\"OnUpdate\", R.Check)", "new": "\t-- no check on the next frame",
                 "rule": "a way in no hook knows (M with the panel's setting on) leaves the game's quest log showing",
                 "expect": "M, quest log setting on: the window opens"},
    "select": {"old": "\t\tns.ClearSearch()\n", "new": "\t\t-- search kept\n",
               "rule": "OpenQuest keeps a search that hides the quest", "expect": "the search is cleared"},
    "snapshot": {"old": "M.readyXP = M.readyXP + (q.xp or 0)", "new": "M.readyXP = M.readyXP",
                 "rule": "ready XP not summed", "expect": "the mock's '+73,510 XP'"},
    "overview": {"old": 'l.state, curSet = "cur", true', "new": 'l.state, curSet = "ahead", true',
                 "rule": "the route's leg you're on never marked yours",
                 "expect": "The Haunted Isle: three legs, not one"},
    "spoken": {"old": "tw = W - L.play.size - L.play.gap", "new": "tw = W",
               "rule": "the title runs under the Read aloud button", "expect": "play.x"},
    "stack": {"old": "\tif a >= 0 and b >= 0 then\n\t\treturn max(a, b)",
              "new": "\tif a >= 0 and b >= 0 then\n\t\treturn a + b",
              "rule": "positive margins add instead of collapsing", "expect": "default div#ps>h3:1"},
    "theme": {"old": "ns.Place(post, f, x - d / 2, P.y - T.up * px,", "new": "ns.Place(post, f, x - d / 2, P.y,",
              "rule": "the dividers stop at the bar's top instead of bridging up to the footer seam",
              "expect": "from the seam's bronze, 2 px over the bar"},
    "tray": {"old": "prev + (I.split - D.w) / 2, top", "new": "prev, top",
             "rule": "the divider before what a quest gives besides sits centred in its gap",
             "expect": "the divider centred: even each side"},
    "turnin": {"old": "meta = { mt = 0, mb = 5 }", "new": "meta = { mt = 0, mb = 0 }",
               "rule": "the turn-in line loses its 5-unit bottom margin", "expect": "turn in -> chain link"},
    "xp": {"old": "o.levelUp = CUR + R >= MAX", "new": "o.levelUp = CUR + R > MAX",
           "rule": "ready XP that exactly fills the level doesn't level you", "expect": "exactly the missing XP levels you"},
}

# The broken add-on must still load and log in before its suite's failure counts.
LOAD = """return function()
    T.MockLog()
    T.FakeQuestie()
    T.Load({ cdb = { selected = 6184, drawerWant = true } })
    assert(T.ns and T.ns.frame, "no window after PLAYER_LOGIN")
end"""


def apply(tmp, old, new):
    """Replaces the one occurrence of old across the copy's add-on Lua; (file, None) or (None, problem)."""
    found = [(p, p.read_bytes().decode("utf-8").count(old)) for p in addon_lua(tmp)]
    found = [(p, n) for p, n in found if n]
    total = sum(n for _, n in found)
    if total != 1:
        where = ", ".join("%s x%d" % (p.relative_to(tmp).as_posix(), n) for p, n in found) or "nowhere"
        return None, "the break's text is found %d times (%s), not once" % (total, where)
    path = found[0][0]
    path.write_bytes(path.read_bytes().decode("utf-8").replace(old, new).encode("utf-8"))
    return path.relative_to(tmp).as_posix(), None


def loads(tmp):
    """(True, None) when the add-on in tmp loads and logs in on the stub, else (False, the error)."""
    from lupa import lua51
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    lua.globals().CQL_ROOT = tmp.as_posix()
    for name in ("wow.lua", "harness.lua"):
        lua.execute((tmp / "tests" / name).read_text(encoding="utf-8"))
    ok, err = lua.eval("function(f) local ok, err = pcall(f) return ok, tostring(err) end")(lua.execute(LOAD))
    return bool(ok), None if ok else err


def failures(out):
    """[(test name, error)] from runtests' output."""
    blocks, cur = [], None
    for line in out.splitlines():
        m = re.match(r"  FAIL \S+ / (.*)$", line)
        if m:
            cur = (m.group(1), [])
            blocks.append(cur)
        elif line.startswith("  ok   ") or line.startswith("TOTAL ") or re.match(r"\S+\s+\d+ tests, \d+ failed$", line):
            cur = None
        elif cur is not None:
            cur[1].append(line.strip())
    return [(name, "\n".join(err)) for name, err in blocks]


def one(suite, brk, show):
    """(counted, message) for one break of one suite."""
    with tempfile.TemporaryDirectory() as d:
        tmp = Path(d) / "CleanQuestLog"
        shutil.copytree(ROOT, tmp, ignore=shutil.ignore_patterns(".git", "art-src", "Media", "reference"))
        file, problem = apply(tmp, brk["old"], brk["new"])
        if problem:
            return False, "%s: %s" % (brk["rule"], problem)
        ok, err = loads(tmp)
        if not ok:
            return False, "%s: the broken add-on doesn't load and log in (%s), so the break proves nothing" % (
                brk["rule"], err.splitlines()[0] if err else "?")
        r = subprocess.run([sys.executable, str(ROOT / "tools" / "runtests.py"), suite, "--root", str(tmp)],
                           capture_output=True)
        out = r.stdout.decode("utf-8", "replace")
    fails = failures(out)
    if show:
        for name, err in fails:
            print("    %s / %s\n      %s" % (suite, name, err.replace("\n", "\n      ")))
    if r.returncode != 1 or not fails:
        return False, "%s in %s: the suite STILL PASSES" % (brk["rule"], file)
    hit = next(((name, err) for name, err in fails if brk["expect"] in name + " / " + err), None)
    if not hit:
        name, err = fails[0]
        return False, "%s in %s: %d test(s) failed, but none on %r; first: %s / %s" % (
            brk["rule"], file, len(fails), brk["expect"], name, err.splitlines()[0] if err else "")
    return True, "%s in %s: %d test(s) failed, on %r in %s" % (brk["rule"], file, len(fails), brk["expect"], hit[0])


def run(suite, show=False):
    brks = BREAKS[suite]
    brks = brks if isinstance(brks, list) else [brks]
    results = [one(suite, b, show) for b in brks]
    return all(ok for ok, _ in results), "%s: %s" % (suite, "; ".join(msg for _, msg in results))


def main():
    show = "--show" in sys.argv
    asked = [a for a in sys.argv[1:] if not a.startswith("--")]
    unknown = [s for s in asked if s not in BREAKS]
    suites = [s for s in asked if s in BREAKS] or sorted(BREAKS)
    have = sorted(p.stem[5:] for p in (ROOT / "tests").glob("test_*.lua"))
    missing = [s for s in have if s not in BREAKS] if not asked else []
    lines = ["break check %s" % datetime.datetime.now().strftime("%Y-%m-%d %H:%M")]
    ok_all = True
    for s in suites:
        ok, msg = run(s, show)
        ok_all = ok_all and ok
        lines.append(("ok   " if ok else "FAIL ") + msg)
        print(lines[-1])
    for s in missing:
        lines.append("FAIL %s: no break defined" % s)
        print(lines[-1])
        ok_all = False
    for s in unknown:
        lines.append("FAIL %s: no such suite in BREAKS" % s)
        print(lines[-1])
        ok_all = False
    (ROOT / "tests" / "break-log.txt").write_bytes(("\n".join(lines) + "\n").encode("utf-8"))
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
