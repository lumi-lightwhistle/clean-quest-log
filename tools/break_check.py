"""Shows each test suite failing once (PLAN.md 6.2; docs/history/RESTRUCTURE-PLAN.md 5.1 and 5.2): for every suite, break the rule that
suite guards (in memory, through tools/runtests.py's OVERRIDES: no file is written), run only that suite, and expect
it to fail on the assertion the break names. The breaks run in parallel worker processes. A break is a text found exactly once across the add-on's Lua files (by discovery, as
check_toc.py finds them), so a move doesn't touch it; a step that rewrites a break's text updates it here. A break
counts only when the broken add-on still loads and logs in (on the stub, with the mock's log and Questie) and some
failing test's name or error holds its assertion text, so a load error can't pass for a caught break. A suite may
have a list of breaks; it counts when every one does. One line per suite goes to tests/break-log.txt (a partial run
replaces only its suites' lines).
Exit 1 if a suite still passes with a rule broken, fails on another assertion, a break's text isn't found exactly
once, or a broken add-on doesn't load.

Usage: python tools/break_check.py [suite ...]
       python tools/break_check.py --show [suite ...]   also print every failing test's error (to name an assertion)
"""
import datetime
import io
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from contextlib import redirect_stdout
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from check_toc import addon_lua  # noqa: E402
import runtests  # noqa: E402

# suite: {old: the text to replace, new: its replacement, rule: the rule it breaks, expect: the assertion it must trip
# (its message, or for an assertion without one its test's name)}, or a list of them.
BREAKS = {
    "abandon": [{"old": "if C_QuestLog.GetAbandonQuest() ~= id then", "new": "if false then",
                 "rule": "Accept abandons whatever quest is staged",
                 "expect": "a staged quest other than ours means no AbandonQuest"},
                {"old": "\tns.DataChanged(\"watch\")\n", "new": "",
                 "rule": "a track toggle doesn't redraw the buttons", "expect": "expected \"Untrack\", got"},
                {"old": "\twatch = function()\n\t\tns.RenderButtons()", "new": "\twatch = function()",
                 "rule": "the watch notice draws nothing", "expect": "expected \"Untrack\", got"}],
    "chain": [{"old": "elseif step < curStep then", "new": "elseif step <= curStep then",
               "rule": "a step on the current step counted as done",
               "expect": "a same-step sibling ordered before the current quest is marked next"},
              {"old": "if Q.chainFailed ~= id then", "new": "if true then",
               "rule": "a chain read that failed is kept as no chain", "expect": "read again: the mark is back"},
              {"old": "\tif c == FAILED then\n\t\tQ.chainFailed = id\n", "new": "\tif c == FAILED then\n",
               "rule": "a failed chain read met again in the cache passes for no chain",
               "expect": "the failure wasn't kept"}],
    "chainrows": [{"old": "h + P.cy - K.BeadStop(B, nextState))", "new": "h + P.cy)",
                   "rule": "a thread runs into the next bead", "expect": "to the next bead"},
                  {"old": ' .. ":" .. table.concat(names, ",") -- names: the panel lists them',
                   "new": " -- names: the panel lists them",
                   "rule": "the party's signature counts members but not who: another member doesn't redraw",
                   "expect": "the panel names Bo, not Ana"},
                  {"old": "w - R.sub.x - math.max(R.title.rest, pw))", "new": "w - R.sub.x - R.title.rest)",
                   "rule": "the step line runs under the party's count",
                   "expect": "every row two lines, the party's count on each"},
                  {"old": "ns.SetPick(nil, nil, ns.S.mapZ)", "new": "ns.SetPick(nil, nil, nil)",
                   "rule": "the panel's X lets the map's zone go too", "expect": "the panel's X"},
                  {"old": "\t\tF.drawerChainSig = sig\n\t\tns.SetPick(nil, S.obj, S.mapZ)",
                   "new": "\t\tF.drawerChainSig = sig\n\t\tns.SetPick(nil, nil, nil)",
                   "rule": "new chain rows let the place go too", "expect": "new rows: the step goes"},
                  {"old": "ns.SetPick(ns.S.pick ~= row.index and row.index or nil, nil, nil)",
                   "new": "ns.SetPick(ns.S.pick ~= row.index and row.index or nil, ns.S.obj, ns.S.mapZ)",
                   "rule": "a row's click keeps the picked place", "expect": "a row's click"},
                  {"old": "ns.SetPick(S.pick, nil, S.mapZ)", "new": "ns.SetPick(nil, nil, S.mapZ)",
                   "rule": "a place gone lets the step go too", "expect": "a place the quest doesn't have"},
                  {"old": "ns.SetPick(S.pick, S.obj, nil)", "new": "ns.SetPick(nil, S.obj, nil)",
                   "rule": "a zone gone lets the step go too", "expect": "a zone the quest doesn't touch"},
                  {"old": "\tif S.pick and not (chain and chain.rows[S.pick]) then\n\t\tns.SetPick(nil, S.obj, S.mapZ)",
                   "new": "\tif S.pick and not (chain and chain.rows[S.pick]) then\n\t\tns.SetPick(nil, nil, nil)",
                   "rule": "a step out of range lets the place go too", "expect": "a step the chain doesn't have"},
                  {"old": "function ns.ResetStep()\n\tns.SetPick(nil, nil, nil)",
                   "new": "function ns.ResetStep()\n\tns.SetPick(ns.S.pick, nil, nil)",
                   "rule": "ResetStep keeps the step", "expect": "ResetStep: all three"},
                  {"old": "\t\tF.drawerFor = S.sel\n\t\tns.SetPick(nil, nil, nil)",
                   "new": "\t\tF.drawerFor = S.sel\n\t\tns.SetPick(nil, S.obj, S.mapZ)",
                   "rule": "a new quest keeps the old one's place", "expect": "a new quest: the step"},
                  {"old": "ns.SetPick(S.pick, nil, S.mapZ)", "new": "ns.SetPick(S.pick, nil, nil)",
                   "rule": "a place gone lets the zone go too", "expect": "the step and zone kept"}],
    "check": [{"old": "local p = ph / uh", "new": "local p = pw / uh", "rule": "p from the screen width",
               "expect": "FAIL|r window in pixels"},
              {"old": "local q = p * ns.Scale() / 100", "new": "local q = p",
               "rule": "the window's pixels checked against 100 % at any Scale", "expect": "the pixel line at 120%"},
              {"old": "local q = p * ns.Scale() / 100", "new": "local q = p * f:GetScale() * L.k",
               "rule": "the pixels expected from the window's own scale (a wrong scale passes)",
               "expect": "a window at the wrong scale is caught"}],
    "details": [{"old": "e.final = ok and e.named and e.confirmed and e.desc ~= nil",
                 "new": "e.final = ok and e.desc ~= nil", "rule": "unconfirmed or unnamed reads cached as final",
                 "expect": "not cached"},
                {"old": "if id and not D.cache[id] and waitsFor(D.last[id], itemID) then",
                 "new": "if id and not D.cache[id] then", "rule": "every item event re-reads an uncached page",
                 "expect": "an item the page doesn't show: no read"},
                {"old": "\t\tif ns.S.sel == id and Snap.Shown() then\n\t\t\tns.RenderPage(false)",
                 "new": "\t\tif false then\n\t\t\tns.RenderPage(false)",
                 "rule": "a late read doesn't redraw the page (the details notice)",
                 "expect": "filled in: expected \"Shadowforge Blade\""}],
    "dispatch": [{"old": "list[#list + 1] = fn",
                  "new": 'table.insert(list, event == "QUEST_TURNED_IN" and 1 or #list + 1, fn)',
                  "rule": "QUEST_TURNED_IN's second handler runs first",
                  "expect": "dispatch trace differs from tests/golden/dispatch.trace"},
                 {"old": "\t\tend\n\t\tns.RenderTray()\n\tend,\n\titems", "new": "\t\tend\n\tend,\n\titems",
                  "rule": "the details notice skips the chain panel",
                  "expect": "dispatch trace differs from tests/golden/dispatch.trace"}],
    "golden": [
        {"old": 'zone = hex("e4dfd2"),', "new": 'zone = hex("e4dfd3"),', "rule": "a colour token one step off",
         "expect": "frame tree differs from tests/golden/"},
        {"old": 'row.hover = row:CreateTexture(nil, "BACKGROUND", nil, 4)',
         "new": 'row.hover = row:CreateTexture(nil, "BACKGROUND", nil, 3)',
         "rule": "a chain row texture one sublevel down", "expect": "frame tree differs from tests/golden/"},
        {"old": "CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2)) then",
         "new": "CreateColor(r2, g2, b2, a2), CreateColor(r1, g1, b1, a1)) then",
         "rule": "every gradient's two ends swapped (ns.Gradient)", "expect": "frame tree differs from tests/golden/"},
        {"old": "\tif ns.HasAtlas(atlas) then\n\t\tb[setter .. \"Atlas\"](b, atlas)",
         "new": "\tif false then\n\t\tb[setter .. \"Atlas\"](b, atlas)",
         "rule": "the maximise and close buttons drawn from files though the atlases exist (ns.ButtonArt)",
         "expect": "frame tree differs from tests/golden/"},
    ],
    "ideas": {"old": 'default = "posts", redraw = "RenderXP" },', "new": 'default = "posts", redraw = "RenderList" },',
              "rule": "switching the XP bar's dividers redraws the list, not the bar", "expect": "hairlines at once"},
    "keys": {"old": "ns.Hide() -- Esc: the whole window, in one press", "new": "return", "rule": "Esc closes nothing",
             "expect": "one Esc: the whole window"},
    "lean": [{"old": "local P, pl = old.player, new.player", "new": "local P, pl = {}, new.player",
              "rule": "a show that keeps the model drops the XP gained while shut", "expect": "the new XP"},
             {"old": "return table.concat({ p.level, p.xp, p.max,", "new": "return table.concat({ p.level, p.max,",
              "rule": "the XP bar's key misses the XP", "expect": "XP: drawn"},
             {"old": "tostring(S.obj), off, to, H, W.w,", "new": "tostring(S.obj), to, H, W.w,",
              "rule": "the rows' key misses a wheel's scroll", "expect": "the scroll moved away"},
             {"old": 'parts[i] = "0/0:"', "new": 'parts[i] = "0/1:"',
              "rule": "the solo party signature isn't partyOn's", "expect": "no row filled"},
             {"old": 'keys[#keys + 1] = tostring(k) .. "=" .. tostring(v)', "new": "keys[#keys + 1] = tostring(k)",
              "rule": "the settings print misses the values", "expect": "the step line setting"},
             {"old": "old.chain == chain and F.mapCtxM == ns.M and ctxKey() == F.mapCtxKey then",
              "new": "old.chain == chain and F.mapCtxM == ns.M then",
              "rule": "a show reuses the map context after a pick", "expect": "a pick"},
             {"old": "old.chain == chain and F.mapCtxM == ns.M and", "new": "old.chain == chain and",
              "rule": "a show reuses the map context of an old model", "expect": "the new model"},
             {"old": 's = s .. ":" .. tostring(g.have)', "new": 's = s .. ":" .. tostring(g.need)',
              "rule": "the model signs a goal's need, not its count", "expect": "the model's signature is the game's"},
             {"old": "p[#p + 1] = tostring(public(o.numFulfilled) or 0)",
              "new": 'p[#p + 1] = tostring(public(o.numFulfilled) or "?")',
              "rule": "a hidden count signs differently from the model's 0", "expect": "a hidden count"},
             {"old": '{ "PLAYER_XP_UPDATE", "xpgain" }', "new": '{ "PLAYER_XP_UPDATE", "rebuild" }',
              "rule": "an XP tick reads the whole log", "expect": "no log read"},
             {"old": "xpWait = true", "new": "xpCheck(); xpWait = true",
              "rule": "an XP tick draws at the event, before the frame's pass", "expect": "nothing before the frame's pass"},
             {"old": "\telseif S.dirty then", "new": "\telseif S.dirty and not xp then",
              "rule": "an XP tick's check stands in for a log event's rebuild", "expect": "one full redraw"},
             {"old": "S.dirty = S.dirty or xp", "new": "S.dirty = S.dirty",
              "rule": "an XP tick lost when the window shuts before the pass", "expect": "marked dirty, as a log event"},
             {"old": "ns.ApplyMode() -- Map mode's lay-out and,", "new": "ns.ApplyLevels() ns.ApplyMode() -- Map mode's lay-out and,",
              "rule": "login walks the layers twice", "expect": "one walk"},
             {"old": "atlasKnown[name] = has", "new": "atlasKnown[name] = nil",
              "rule": "every atlas check asks the client", "expect": "asked once each"}],
    "gate": [{"old": "return old and same(old, new, true) and old.player.level == new.player.level",
              "new": "return false",
              "rule": "every request rebuilds and redraws", "expect": "the same model"},
             {"old": "\tif held and held > 0 then", "new": "\tif false then",
              "rule": "a quest's level flip redraws the window", "expect": "a level flip redraws nothing"},
             {"old": "local shown = public(info.difficultyLevel)", "new": "local shown = public(info.level)",
              "rule": "the level read isn't the one the game's log prints", "expect": "the level the game's log prints"},
             {"old": "now - M.player.since >= S.SETTLE", "new": "true",
              "rule": "the server's rescale after a level-up is ignored", "expect": "a read just after a level-up counts"},
             {"old": "local new, old = S.Build(true), ns.M", "new": "local new, old = S.Build(), ns.M",
              "rule": "a show's rebuild keeps a stale level", "expect": "a show after a log event reads afresh"},
             {"old": "\t\tns.RenderXP()\n\t\tif ns.DrawerIsOpen() then", "new": "\t\tns.RenderXP()\n\t\tif false then",
              "rule": "an XP tick leaves the chain panel", "expect": "the tray (the pane shows)"},
             {"old": "\txp = function()\n\t\tns.RenderXP()", "new": "\txp = function()",
              "rule": "an XP tick leaves the bar", "expect": "the bar once"},
             {"old": "\tstanding = function()\n\t\tif Snap.Shown() and ns.DrawerIsOpen() then",
              "new": "\tstanding = function()\n\t\tif false then",
              "rule": "a standing change draws nothing", "expect": "standing redraws the tray"},
             {"old": "\tscreen = function()\n\t\tif Snap.Shown() then",
              "new": "\tscreen = function()\n\t\tif false then",
              "rule": "a scale change draws nothing", "expect": "a scale change re-snaps the bar"},
             {"old": "\t\tns.RenderXP()\n\t\tif ns.DrawerIsOpen() then", "new": "\t\tns.RenderXP()\n\t\tif true then",
              "rule": "an XP tick draws the chain panel with the pane shut", "expect": "no tray: the pane is shut"},
             {"old": "\t\tif Snap.Shown() and ns.DrawerIsOpen() then", "new": "\t\tif Snap.Shown() then",
              "rule": "a standing change draws the chain panel with the pane shut",
              "expect": "standing: no tray while the pane is shut"}],
    "layout": {"old": "pop = { x = 258, y = 118, w = 320,", "new": "pop = { x = 258, y = 118, w = 321,",
               "rule": "the popup one unit wider than the mock's", "expect": "popup w"},
    "list": [{"old": "\t\t\t\ton = not S.qShut[z]", "new": "\t\t\t\ton = not closed[z]",
              "rule": "a search ignores zones shut for it", "expect": "a zone name match, opened despite being closed"},
             {"old": "\treturn tex.SetGradientAlpha and pcall(tex.SetGradientAlpha, tex, orient, r1, g1, b1, a1, r2, g2, b2, a2) or false",
              "new": "\treturn false", "rule": "no gradient on an older client (SetGradientAlpha dropped)",
              "expect": "an older client's SetGradientAlpha: drawn"},
             {"old": "\t\th:SetColorTexture(cr, cg, cb, T[3])\n", "new": "",
              "rule": "a row's hover blank where gradients fail", "expect": "the hover flat, at its own alpha"},
             {"old": "chainOn, rowW, L.k, isF, pt", "new": "chainOn, rowW, L.k, false, pt",
              "rule": "a quest row's memo ignores the focus (a stale focus icon)", "expect": "isF: filled again"},
             {"old": "r.count, row.w or 0) then", "new": "r.count, 0) then",
              "rule": "a zone row's memo ignores the row's width", "expect": "w: filled again"},
             {"old": "r.text, isSel, r.last, r.goals, chainOn", "new": "r.text, isSel, r.last, nil, chainOn",
              "rule": "a Blizzard bar's memo ignores its goal count", "expect": "bz goals: filled again"},
             {"old": "\t\twhile i <= n and m[keys[i]] == (select(i, ...)) do",
              "new": "\t\tn = 1\n\t\twhile i <= n and m[keys[i]] == (select(i, ...)) do",
              "rule": "a memo compares only its first input", "expect": "rowW"},
             {"old": "\t\tif i > n then\n\t\t\treturn true", "new": "\t\tif false then\n\t\t\treturn true",
              "rule": "a memo never keeps (every redraw refills)", "expect": "kept before"}],
    "focus": [{"old": "\t\tcur, known = ns.SuperTracked(), true",
               "new": "\t\tcur, known = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID() or nil, true",
               "rule": "the list reads the game's focus itself (not ns.SuperTracked)",
               "expect": "no focus: nil (the game's 0 read through ns.SuperTracked)"},
              {"old": "local get = ST and ST.GetSuperTrackedQuestID or rawget(_G, \"GetSuperTrackedQuestID\")",
               "new": "local get = ST and ST.GetSuperTrackedQuestID",
               "rule": "the focus unread on a client with only the old global", "expect": "the old global form"},
              {"old": "\telse\n\t\tns.ToggleTrack(id)\n\tend\n\tns.SetFocus(id)", "new": "\tend\n\tns.SetFocus(id)",
               "rule": "the quest icon focuses an untracked quest without tracking it", "expect": "tracked first"},
              {"old": "rawget(_G, \"MAX_WATCHABLE_QUESTS\") or 25", "new": "rawget(_G, \"MAX_WATCHABLE_QUESTS\")",
               "rule": "no watch limit without the game's constants", "expect": "nothing added at 25"},
              {"old": "\t\tif not canUntrack() then", "new": "\t\tif false then",
               "rule": "a new player's watch untracked", "expect": "the tick box can't untrack it"}],
    "live": [{"old": "C_Timer.After(0.5, function()", "new": "C_Timer.After(5, function()",
              "rule": "the follow-up rebuild 5 s late", "expect": "the follow-up shows the new count"},
             {"old": "isF, pt and pt.key or false) then", "new": "isF, false) then",
              "rule": "a quest row's memo ignores its party count", "expect": "a pill on every shared quest"},
             {"old": "if not (P.fake or (IsInGroup and IsInGroup())) or not M then", "new": "if not M then",
              "rule": "the list's party read out of a group", "expect": "solo: nothing read"},
             {"old": "\tpill:SetScript(\"OnClick\", forward(K.RowClick))\n", "new": "",
              "rule": "a click on the party pill is lost", "expect": "its quest selected"},
             {"old": "\tif GameTooltip:IsOwned(pill) then -- another count", "new": "\tif false then -- another count",
              "rule": "the pill's tooltip kept stale", "expect": "a new count under the pointer: told"}],
    "mapmode": [{"old": "\t\tt[i] = { f:GetPoint(i) }", "new": "\t\tt[i] = { f:GetPoint(1) }",
                 "rule": "D.Points keeps the first anchor only", "expect": "anchor 2, value 1"},
                {"old": "\tif D.Maxed(w) ~= D.saved.max and resized(w) then\n\t\treturn\n\tend\n",
                 "new": "\tif D.Maxed(w) ~= D.saved.max then\n\t\tresized(w)\n\tend\n",
                 "rule": "the dock goes on placing a map the game maximised", "expect": "the game's place"},
                {"old": "\t\tD.saved.max = false\n\t\treturn false\n", "new": "\t\treturn false\n",
                 "rule": "the game's shrink of a full-screen map not noted", "expect": "the shrink noted"},
                {"old": "\t\tD.saved.max = false\n\t\treturn false\n", "new": "\t\tD.saved.max = false\n\t\treturn true\n",
                 "rule": "the game's shrink skips that frame's placing", "expect": "that same frame the map placed"},
                {"old": "\t\t\t\tHideUIPanel(w)\n\t\t\tend\n\t\t\treturn\n\t\tend\n\t\ttake(w, o.view, true)",
                 "new": "\t\t\t\tHideUIPanel(w)\n\t\t\tend\n\t\tend\n\t\ttake(w, o.view, true)",
                 "rule": "a cancelled open docked for a frame", "expect": "not even for a frame"},
                {"old": "\t\topening(w, D.opening)\n\t\treturn\n", "new": "\t\topening(w, D.opening)\n",
                 "rule": "the opening's tick runs on into the docked steps", "expect": "docked once combat ends"},
                {"old": "\t\tshutByGame(w)\n\t\treturn\n", "new": "\t\tshutByGame(w)\n",
                 "rule": "a map shut by the game placed on", "expect": "map watch"},
                {"old": "ns.PlaceBox(F.mmMap, f, B.map)", "new": "ns.PlaceBox(F.mmMap, f, L.page)",
                 "rule": "the map's slot over the page instead of its box", "expect": "the map's place"},
                {"old": "\telseif D.Locked(w) then -- it can't be moved in combat",
                 "new": "\telseif false then -- it can't be moved in combat",
                 "rule": "a locked map moved back in combat (refused: left stranded)", "expect": "in its own place"},
                {"old": "\tif D.Locked(w) then -- the window opens without it",
                 "new": "\tif false then -- the window opens without it",
                 "rule": "a locked map docked in combat", "expect": "not taken in combat"},
                {"old": "\tif D.lockWait or D.Locked(w) then", "new": "\tif D.lockWait then",
                 "rule": "the game's map opened in combat for a window opened then", "expect": "not opened in combat"},
                {"old": "\t\tt.take = true -- waiting for combat's end", "new": "\t\tlocal _ = t -- waiting for combat's end",
                 "rule": "the window back after the game shut a locked map: no note, never taken again",
                 "expect": "without the map"},
                {"old": "\tif waited and waited.ours and not docked and w and w:IsShown() then", "new": "\tif false then",
                 "rule": "a map our open showed in combat left open after the window went",
                 "expect": "shut once combat ends, as our open showed it"},
                {"old": "\tif not (D.Busy() or D.shutAfterCombat) then", "new": "\tif true then",
                 "rule": "the watch stopped with an open in flight after combat", "expect": "it joins once combat ends"},
                {"old": "\tif shown == ui and D.Fits(w, ui) then", "new": "\tif false then",
                 "rule": "every open sets the map afresh (SP1's skip gone)",
                 "expect": "the first open: ours alone"},
                {"old": "return base > 0 and math.abs(sc.baseScale - base) <= base * 1e-4 and",
                 "new": "return base > 0 and",
                 "rule": "zoom levels the game made for another size pass for the slot's",
                 "expect": "zoom levels made for another size: no fit"},
                {"old": "\tif C_Map.GetMapArtID and w.mapArtID ~= C_Map.GetMapArtID(ui) then", "new": "\tif false then",
                 "rule": "a map phased to other art while docked passes for fresh",
                 "expect": "phased while docked: a rescale sets it afresh"},
                {"old": "\t\tand sc.targetScale == s and", "new": "\t\tand",
                 "rule": "a zoom still on its way passes for the reset view", "expect": "a pending zoom: set afresh"},
                {"old": "\tif shown == ui then\n\t\tD.SecureMap(another(ui))", "new": "\tif true then\n\t\tD.SecureMap(another(ui))",
                 "rule": "the show's fresh view of the player's map wasted: the full refresh",
                 "expect": "the player on another map: our open, then one set"},
                {"old": "\tw:SetScale(scaleFor(w, host))", "new": "\tw:SetScale(1)",
                 "rule": "the docked map at its own scale: at another Scale the slot isn't the game's canvas",
                 "expect": "a new Scale: the map's own scale follows"},
                {"old": "\tw:SetScale(s.scale or 1)\n", "new": "",
                 "rule": "the map put back at the window's scale", "expect": "put back: its own scale"},
                {"old": "\tlocal p = info and info.mapType ~= WORLD and info.parentMapID",
                 "new": "\tlocal p = info and info.parentMapID",
                 "rule": "the refresh's in-between map one the client hasn't (Forever's cosmic map)",
                 "expect": "never a map the client hasn't"}],
    "looks": {"old": "\tLogic.GoalRows(row, rows)", "new": "\t-- no goal rows",
              "rule": "Blizzard's bars draw no objectives under their quests", "expect": "goal rows under each quest"},
    "marks": [{"old": "local st = ns.SuperTracked() -- read each tick",
               "new": "local st = ns.FocusedQuest() -- read each tick",
               "rule": "the marks read the list's kept focus, a change unseen till the event",
               "expect": "the game draws the pick's area itself"},
              {"old": "if not (id and id == ctx.ui) then", "new": "if not id then",
               "rule": "our marks drawn on whatever map the game shows", "expect": "hidden on another map"},
              {"old": "function ns.MarkHover(id)\n\tM.hover = id", "new": "function ns.MarkHover(id)\n\tM.hover = id\n\tM.Sync(ns.F.mapCtx)",
               "rule": "a row hover draws the map at once (a draw per row crossed)",
               "expect": "nothing drawn by the hover itself"},
              {"old": "\t\tns.MapMarks.Sync(F.mapCtx) -- our marks still follow the hover", "new": "\t\t-- no marks while locked",
               "rule": "a locked map's marks stop following the hover", "expect": "drawn by the locked map's tick"},
              {"old": 'return id ~= nil and prof ~= nil and rawget(prof, "alwaysGlowMap") and true or false',
               "new": "return false", "rule": "our glow on top of Questie's always-glow",
               "expect": "always-glow on: Questie glows it"},
              {"old": "P.game = x and y and { x * 100, y * 100, pin = true } or nil", "new": "P.game = nil",
               "rule": "a tracker click rings Questie's icons beside the game's own pin (two sets)",
               "expect": "one set of rings: Blizzard's pin only"},
              {"old": "str = not soft and 1 or o.bold and A.soft.str or o.str", "new": "str = 1",
               "rule": "a tracker click's pulse at the turn-in ping's full strength", "expect": "twice today's 40%"},
              {"old": "out[i] = g >= room and", "new": "out[i] = g >= 0 and",
               "rule": "every ring bold, in crowds too (17 Dec's clutter)", "expect": "in a crowd: the 16 Dec ring"},
              {"old": "c.str * math.min(1, math.sqrt(c.many / math.max(1, n)))", "new": "c.str",
               "rule": "a big crowd's rings as bright as a pair's", "expect": "half as bright"},
              {"old": "size = math.max(c.small, math.min(1, g / fit))", "new": "size = 1",
               "rule": "a crowd's rings full size, over each other", "expect": "shrunk to its gap"},
              {"old": "\t\tsc:SetSmoothing(\"OUT\")\n", "new": "",
               "rule": "the pulses grow evenly, slow off the spot", "expect": "eased out"},
              {"old": "local g, at = ring:CreateAnimationGroup(), (i - 1) * (A.each + A.next)",
               "new": "local g, at = ring:CreateAnimationGroup(), 0",
               "rule": "the three pulses at once: one ring", "expect": "pulse 2 at"},
              {"old": "P.til = now + (A.pulses - 1) * (A.each + A.next) + A.each", "new": "P.til = now + A.each",
               "rule": "the pick's glow eased before the last pulse ends", "expect": "full while the pulse plays"},
              {"old": "ns.MapMarks.Lift(0.5 + 0.5 * math.cos(k * math.pi))", "new": "ns.MapMarks.Lift(1)",
               "rule": "the pick's glow held full after the pulse, never eased to its rest", "expect": "easing to its rest"},
              {"old": 'local sel = ns.SwapView() ~= "list" and ctx and ctx.sel or nil', "new": "local sel = ctx and ctx.sel",
               "rule": "the pick's glow stays after Swap's Back", "expect": "Back: no glow of the pick's"},
              {"old": "\t\treturn base * min(1, k / lvl)", "new": "\t\treturn base * k",
               "rule": "a quest Questie's focus faded dimmed again (35% of its 30%)", "expect": "focus fade"},
              {"old": "not rec or rec.data ~= d)", "new": "not rec)",
               "rule": "Questie's redraw of an icon left at its own alpha", "expect": "dimmed again"},
              {"old": "\tns.MapDim.Sync(child and sel or nil, map)", "new": "\tns.MapDim.Sync(child and ctx and ctx.sel or nil, map)",
               "rule": "other quests stay dimmed after Swap's Back", "expect": "35%"},
              {"old": "if not id or not ns.DimOthers() then", "new": "if not id then",
               "rule": "the setting off leaves other quests dimmed", "expect": "off: every icon restored at once"},
              {"old": "and q.FadeIcons and", "new": "and",
               "rule": "Back fades the open quest's icons Questie no longer fades", "expect": "no FadeOut of ours"},
              {"old": "if id ~= MD.on or map ~= MD.map then", "new": "if id ~= MD.on then",
               "rule": "another map's icons dimmed a walk later (a flash at full)", "expect": "dimmed at once"},
              {"old": 's.glowF:SetShown(P.mode == "end" and (P.ready or p.pin))', "new": 's.glowF:SetShown(P.mode == "end")',
               "rule": "a glow behind the not-ready turn-in", "expect": "not ready: no glow behind it"},
              {"old": "\telseif moved then\n\t\tns.PulseQuest(id)", "new": "\telseif moved then\n\t\t-- no pulse",
               "rule": "a Swap list click that opens the page plays no pulse",
               "expect": "the tracker click's pulse (the user"},
              {"old": "\t\t\tdup = dup or ((o[1] - p[1]) * cw / 100) ^ 2 + ((o[2] - p[2]) * ch / 100) ^ 2 < near ^ 2",
               "new": "\t\t\tdup = dup", "rule": "icons on or near one spot ring once each",
               "expect": "one ring per spot"},
              {"old": "\t\tns.MapMarks.Clear(true) -- a tracker click's pulse waiting on it", "new": "\t\t-- (kept)",
               "rule": "a pulse outlives a close before the map showed", "expect": "shut while the map opened: dropped"},
              {"old": "\t\tif now - P.at > A.wait then", "new": "\t\tif false then",
               "rule": "a pulse plays whenever the map docks, however late", "expect": "too late: no pulse"}],
    "mapchoice": [{"old": "\tif db.schema == 1 then", "new": "\tif false then",
                   "rule": "a player saved before the question is asked", "expect": "marked as asked"},
                  {"old": "\t\tcard.pings[i].rings:Play()", "new": "\t\t-- no ping",
                   "rule": "the question's cards show no ping", "expect": "the ping plays"},
                  {"old": "M.merge), true", "new": "M.merge), false",
                   "rule": "the Questie card's crowd rung bold (not as the map rings it)",
                   "expect": "the map's size and strength"},
                  {"old": "if ns.InCombat() or mapShown() then", "new": "if ns.InCombat() then",
                   "rule": "Quest Objectives written while the world map shows (its pins refresh tainted)",
                   "expect": "not while the map shows"},
                  {"old": "elseif cdb.poiOwn or cdb.poiN", "new": "elseif cdb.poiN",
                   "rule": "a character whose player set Quest Objectives is written again",
                   "expect": "theirs: not written"},
                  {"old": " or cdb.poiN == ns.MapChoiceN() or not ns.Questie.Loaded() then",
                   "new": " or cdb.poiN == ns.MapChoiceN() then",
                   "rule": "the account's pick applied on a character without Questie",
                   "expect": "Questie only without Questie"},
                  {"old": "ask = CreateFrame(\"Frame\", nil, UIParent)", "new": "ask = CreateFrame(\"Frame\", nil, ns.frame)",
                   "rule": "the question a child of the window (never drawn over the docked map)",
                   "expect": "not the window's child"},
                  {"old": "local S = mode == \"again\" and P.card3 or P.card2", "new": "local S = P.card2",
                   "rule": "a card's shot stretched (not shown 1:1)", "expect": "the view inside the shot"}],
    "options": [{"old": "\tbuildScroll()\n\tbuildSide()\n", "new": "\tbuildSide()\n\tbuildScroll()\n",
                 "rule": "the settings window's side column built before its scroll (their levels swap)",
                 "expect": "built in order"},
                {"old": "L.row.h = L.row.base + (tonumber(gap) or 0)", "new": "L.row.h = L.row.base",
                 "rule": "the quest spacing never reaches the list's rows", "expect": "pitch 19"},
                {"old": "\tif first and not shown then", "new": "\tif false then",
                 "rule": "a page built on its first visit draws its rows as they were made, not as the settings are",
                 "expect": "its switch drawn off at its first visit"},
                {"old": "\tif pages[i] then\n\t\treturn nil", "new": "\tif false then\n\t\treturn nil",
                 "rule": "a page built again at every visit", "expect": "a second visit builds nothing"},
                {"old": "for n, page in pairs(pages) do", "new": "for n, page in ipairs(pages) do",
                 "rule": "a page shown over one built later stays shown (ipairs stops at the first page not built)",
                 "expect": "General shown: the XP bar page hidden"},
                {"old": "\tns.LevelNew(pages[i])\n", "new": "",
                 "rule": "a page built after the window keeps the levels it was made at, not the tree rule's",
                 "expect": "every frame at its parent's level + 1"},
                {"old": "local tag = page and \"The quest, in the list's place\" or",
                 "new": "local tag = false and \"The quest, in the list's place\" or",
                 "rule": "the panel's light keeps the list's words with the page open", "expect": "panel named at 100%"},
                {"old": "\tlight:SetScale(f:GetScale())\n\tlight:ClearAllPoints()", "new": "\tlight:ClearAllPoints()",
                 "rule": "the light keeps the scale it was made at", "expect": "at 120%"},
                {"old": 'track:SetScript("OnMouseUp", stop)', "new": 'track:SetScript("OnMouseUp", function() end)',
                 "rule": "a slider follows the pointer after the release",
                 "expect": "after the release the pointer moves nothing"},
                {"old": "\t\tlocal share = math.max(0, math.min(1, (GetCursorPosition() - from.x) / from.w))",
                 "new": "\t\tlocal es = track:GetEffectiveScale()\n\t\tlocal share = math.max(0, math.min(1, "
                        "(GetCursorPosition() - track:GetLeft() * es) / (track:GetWidth() * es)))",
                 "rule": "a slider's drag reads the track afresh each frame (Scale feeds back on itself)",
                 "expect": "the value holds as the window moves under it"},
                {"old": '\t\tself:SetScript("OnUpdate", dragStep)\n\t\tdragStep(self, 0)\n',
                 "new": '\t\tdragStep(self, 0)\n\t\tself:SetScript("OnUpdate", dragStep)\n',
                 "rule": "a press whose value hides the slider leaves its drag running",
                 "expect": "the drag stopped with the hide"},
                {"old": 'close:SetScript("OnClick", function()\n\t\tpanel:Hide()',
                 "new": 'close:SetScript("OnClick", function()\n\t\t-- shuts nothing',
                 "rule": "the settings window's X shuts nothing", "expect": "the X shuts the settings"}],
    "swap": {"old": "L.page.x, L.page.y, L.page.w, L.page.h = panelX, top, pw, lh",
             "new": "L.page.x, L.page.y, L.page.w, L.page.h = panelX, top + 40, pw, lh - 40",
             "rule": "Swap's page short of the list's place instead of taking the whole box",
             "expect": "the page y"},
    "swapmotion": [{"old": "local dur = M.open * (fwd and 1 or M.back)", "new": "local dur = M.open",
                    "rule": "Back takes as long as the open", "expect": "the slate most of the way over"},
                   {"old": "\t\tthere = onPill(row)\n", "new": "\t\tthere = row:IsMouseOver()\n",
                    "rule": "a press begun on the party pill kept when let go on the row", "expect": "pill to body: given back"}],
    "mapchain": {"old": 'local right = (B.side == "right") == (place ~= "far")', "new": 'local right = B.side == "right"',
                 "rule": "the far drawer opens at the near edge", "expect": "far: the map's left edge"},
    "maprules": {"old": "if #objs == #goals then", "new": "if false then",
                 "rule": "objectives never matched to goals by index", "expect": "same length: by index"},
    "pagefx": {"old": "return th + R.gap + R.line", "new": "return th", "rule": "no room under the title for its ink rule",
               "expect": "whole title lines above the rule"},
    "places": [{"old": "ctx.ui = ctx.z and Q.UiMap(ctx.z)", "new": "ctx.ui = ctx.z and Q.UiMap(40)",
                "rule": "the map stays on one zone whatever the quest's place", "expect": "the chosen zone's map"},
               {"old": "local te = Q.Field(\"Quest\", qid, \"triggerEnd\")", "new": "local te = nil",
                "rule": "an escort's end has no say in the map", "expect": "the map on the escort's end"},
               {"old": "for _, z in ipairs(o.spot and {} or zoneKeys(o.spawns)) do",
                "new": "for _, z in ipairs(zoneKeys(o.spawns)) do",
                "rule": "an event's spot moves a chain step's place", "expect": "the event's zone not counted"},
               {"old": "(type(o) == \"table\" and type(o[4]) == \"table\" and 1 or 0)",
                "new": "#list(type(o) == \"table\" and o[4])",
                "rule": "a reputation pair counts as two rows", "expect": "after the wolf's and the reputation's"},
               {"old": "\tS.pick, S.obj, S.mapZ = pick, obj, mapZ", "new": "\tS.pick, S.obj = pick, obj",
                "rule": "the pick's setter loses the zone", "expect": "the chosen zone dropped"},
               {"old": "ns.SetPick(nil, t and \"end\" or nil, t and t.zoneID or nil)",
                "new": "ns.SetPick(nil, t and \"end\" or nil, nil)",
                "rule": "the turn-in's click leaves the map's zone", "expect": "a click picks the turn-in"}],
    "redirect": {"old": "\tR.driver:SetScript(\"OnUpdate\", R.Check)", "new": "\t-- no check on the next frame",
                 "rule": "a way in no hook knows (M with the panel's setting on) leaves the game's quest log showing",
                 "expect": "M, quest log setting on: the window opens"},
    "select": [{"old": "\tlocal q, S = ns.M.byId[questID], ns.S\n", "new": "\tns.Show()\n\tlocal q, S = ns.M.byId[questID], ns.S\n",
                "rule": "OpenQuest shows a shut window before the pick: the last quest drawn first",
                "expect": "one draw, of the quest asked for"},
               {"old": "\t\tns.ClearSearch()\n", "new": "\t\t-- search kept\n",
                "rule": "OpenQuest keeps a search that hides the quest", "expect": "the search is cleared"},
               {"old": "pcall(QuestUtil.ShareQuest, id)", "new": "pcall(QuestUtil.ShareQuest, ns.S.sel)",
                "rule": "Share quest in a row's menu shares the selected quest, not the row's",
                "expect": "the row's quest shared"}],
    "snapshot": {"old": "M.readyXP = M.readyXP + (q.xp or 0)", "new": "M.readyXP = M.readyXP",
                 "rule": "ready XP not summed", "expect": "the mock's '+73,510 XP'"},
    "overview": [{"old": 'l.state, curSet = "cur", true', "new": 'l.state, curSet = "ahead", true',
                  "rule": "the route's leg you're on never marked yours",
                  "expect": "The Haunted Isle: three legs, not one"},
                 {"old": "\t\tif not ns.Atlas(tex, \"questlog-questtypeicon-group\") then\n",
                  "new": "\t\tif not ns.Media(tex, name) then\n",
                  "rule": "the elite icon a Media file, not the game's atlas", "expect": "the game's group icon"},
                 {"old": "\t\t\ttex:SetTexture(nil)\n\t\tend\n\t\treturn false\n",
                  "new": "\t\t\ttex:SetTexture(nil)\n\t\tend\n\t\treturn true\n",
                  "rule": "the group icon drawn as a swirl", "expect": "the group icon: no swirl"}],
    "spoken": {"old": "tw = W - L.play.size - L.play.gap", "new": "tw = W",
               "rule": "the title runs under the Read aloud button", "expect": "play.x"},
    "stack": {"old": "\tif a >= 0 and b >= 0 then\n\t\treturn max(a, b)",
              "new": "\tif a >= 0 and b >= 0 then\n\t\treturn a + b",
              "rule": "positive margins add instead of collapsing", "expect": "default div#ps>h3:1"},
    "theme": [{"old": "ns.Place(post, f, x - d / 2, P.y - T.up * px,", "new": "ns.Place(post, f, x - d / 2, P.y,",
               "rule": "the dividers stop at the bar's top instead of bridging up to the footer seam",
               "expect": "from the seam's bronze, 2 px over the bar"},
              {"old": "\tns.Place(Y.channel, f, P.x - k, P.y, bw + 2 * k, P.f)",
               "new": "\tns.Place(Y.channel, f, P.x - k, P.y, bw + 2 * k, P.f - 1)",
               "rule": "the bar's channel a unit short: the plateless footer shows through", "expect": "covered whole"},
              {"old": "\tF.footer:SetShown(ns.XPShow())", "new": "\tF.footer:Show()",
               "rule": "the footer shown with the XP bar off", "expect": "the bar off: no footer"},
              {"old": "\tfoot:EnableMouse(true)\n", "new": "\tfoot:EnableMouse(true)\n\tns.PlateSection(foot, L.foot.w, L.foot.h)\n",
               "rule": "a plate drawn under the XP bar again (never seen)", "expect": "a region of the footer's own"}],
    "tray": [{"old": "prev + (I.split - D.w) / 2, top", "new": "prev, top",
              "rule": "the divider before what a quest gives besides sits centred in its gap",
              "expect": "the divider centred: even each side"},
             {"old": "p.plain + (i - 1) * T.plain.adv", "new": "p.plain",
              "rule": "the reputations after the first drawn over the money's line", "expect": "one under another"},
             {"old": "\titems = function()\n\t\tif Snap.Shown() then", "new": "\titems = function()\n\t\tif false then",
              "rule": "the items notice draws nothing", "expect": "drawn again when the item arrives"},
             {"old": "\titems = function()\n\t\tif Snap.Shown() then", "new": "\titems = function()\n\t\tif true then",
              "rule": "the items notice draws the panel while the window is shut",
              "expect": "the index built while shut"}],
    "turnin": {"old": "meta = { mt = 0, mb = 5 }", "new": "meta = { mt = 0, mb = 0 }",
               "rule": "the turn-in line loses its 5-unit bottom margin", "expect": "turn in -> chain link"},
    "xp": {"old": "o.levelUp = CUR + R >= MAX", "new": "o.levelUp = CUR + R > MAX",
           "rule": "ready XP that exactly fills the level doesn't level you", "expect": "exactly the missing XP levels you"},
    "window": [{"old": "\thookShowHide(f)\n", "new": "",
                "rule": "the settings window's show and hide scripts never set", "expect": "the settings window shut"},
               {"old": 'close:SetScript("OnClick", function()\n\t\t\tns.Hide()',
                "new": 'close:SetScript("OnClick", function()\n\t\t\t-- shuts nothing',
                "rule": "the title's X shuts nothing", "expect": "the window shut"},
               {"old": "ns.SetUnlocked(not ns.Unlocked())", "new": "ns.SetUnlocked(true)",
                "rule": "the lock's click only ever unlocks", "expect": "a second click locks"},
               {"old": "\t\t\tf:StopMovingOrSizing()\n\t\t\tns.SaveWindowPoint()", "new": "\t\t\tf:StopMovingOrSizing()",
                "rule": "a drag's new place isn't saved", "expect": "the place is saved"},
               {"old": "\t\t\tself:Hide()\n\t\t\talpha = 0", "new": "\t\t\talpha = 0",
                "rule": "a toast that has faded out stays shown", "expect": "and then hides"},
               {"old": "if I.warmed or ns.Questie.QuestieReady() or rawget(_G, \"Questie\") == nil or waited",
                "new": "if I.warmed or rawget(_G, \"Questie\") == nil or waited",
                "rule": "the warm-up waits the whole minute though Questie is ready", "expect": "drawn once"},
               {"old": "or rawget(_G, \"Questie\") == nil or waited >= WARM_GIVEUP then", "new": "or waited >= WARM_GIVEUP then",
                "rule": "without Questie the warm-up waits a minute", "expect": "drawn at the first poll"}],
    "cover": [{"old": '\tchainXP = { bool = true, redraw = "RenderDrawer" },',
               "new": '\tchainXP = { bool = true, redraw = "RenderDrawer" },\n\tlistBold = { bool = false, redraw = "RenderList" },',
               "rule": "a setting added without the cover's rows written again", "expect": "listBold"}],
    "random": {"old": "if S.sel and M.byId[S.sel] then", "new": "if S.sel then",
               "rule": "the selection kept after its quest leaves the log", "expect": "which left the log"},
    "errors": [{"old": "if e.area == area and e.msg == msg then", "new": "if false then",
                "rule": "a repeated error kept again and sent on again", "expect": "a repeat: no new entry"},
               {"old": "local handler = rawget(_G, \"geterrorhandler\")", "new": "local handler = nil",
                "rule": "an error kept but never sent to the game's error handler",
                "expect": "sent to the game's error handler"},
               {"old": "\tlist[KEEP + 1] = nil", "new": "",
                "rule": "every error kept, none dropped", "expect": "the last 8 kept"},
               {"old": "ns.Record(area, err, 3)", "new": "ns.Record(area, err)",
                "rule": "an error kept without its stack", "expect": "the check: errors none"},
               {"old": "\t\t\tns.Try(event, fn, event, ...)", "new": "\t\t\tfn(event, ...)",
                "rule": "one handler's error skips the rest on its event", "expect": "one handler's error on an event"},
               {"old": "try(\"xp bar\", ns.RenderXP)", "new": "ns.RenderXP()",
                "rule": "a pane's error during an open leaves Esc dead and the tick stopped",
                "expect": "a pane's error during an open"},
               {"old": "try(\"levels\", ns.ApplyLevels)", "new": "ns.ApplyLevels()",
                "rule": "the levels' error at the open's start leaves Esc dead",
                "expect": "the levels failing at the open's start"},
               {"old": "C_Timer.NewTicker(0.1, guardedTick)", "new": "C_Timer.NewTicker(0.1, tick)",
                "rule": "the tick's error unguarded", "expect": "the tick's error"},
               {"old": "\tstacking = false\n\treturn ok", "new": "\tstacking = not ok\n\treturn ok",
                "rule": "the raise's flag stuck after an error", "expect": "the next raises again"},
               {"old": "ns.Try(\"chain panel\", ns.RenderTray)", "new": "ns.RenderTray()",
                "rule": "the chain panel's draw flag stuck after an error", "expect": "the chain panel's draw failing"},
               {"old": "glider:SetScript(\"OnUpdate\", guardedGlide)", "new": "glider:SetScript(\"OnUpdate\", glide)",
                "rule": "the glide's error every frame", "expect": "the wheel's glide failing"},
               {"old": "mover:SetScript(\"OnUpdate\", ns.Guard(\"search motion\", function(_, e)",
                "new": "mover:SetScript(\"OnUpdate\", select(1, function(_, e)",
                "rule": "the search well's motion errs every frame", "expect": "the search well's motion failing"},
               {"old": "driver:SetScript(\"OnUpdate\", guardedStep)", "new": "driver:SetScript(\"OnUpdate\", step)",
                "rule": "Swap's motion errs every frame", "expect": "Swap's motion failing"},
               {"old": "mover:SetScript(\"OnUpdate\", guardedTick)", "new": "mover:SetScript(\"OnUpdate\", tick)",
                "rule": "the chain panel's motion errs every frame", "expect": "the chain panel's motion failing"},
               {"old": "driver:SetScript(\"OnUpdate\", guardedTick)", "new": "driver:SetScript(\"OnUpdate\", P.Tick)",
                "rule": "the turn-in's ping errs every frame", "expect": "the turn-in's ping failing"},
               {"old": "ns.Try(\"map place\", follow, w)", "new": "follow(w)",
                "rule": "a placing error skips the stack and the marks", "expect": "the map's watch"},
               {"old": "ns.Try(\"map watch\", tick)", "new": "tick()",
                "rule": "the map's watch unguarded", "expect": "the map's watch"},
               {"old": "local ok, res = ns.Try(\"chain\", Logic.Chain,", "new": "local ok, res = pcall(Logic.Chain,",
                "rule": "a failed chain read shows only as no chain", "expect": "the chain: an error kept"},
               {"old": "local ok = ns.Try(\"snapshot\", fn)", "new": "local ok = pcall(fn)",
                "rule": "a failed read in the snapshot not kept", "expect": "the read: its area"},
               {"old": "\t\tns.outsideFails[dep] = (ns.outsideFails[dep] or 0) + 1",
                "new": "\t\tlocal _ = dep", "rule": "the calls out that fail not counted",
                "expect": "calls into other add-ons that fail"},
               {"old": "ns.CallOut(\"Questie\", entity.Get, id, name)", "new": "pcall(entity.Get, id, name)",
                "rule": "Questie's entity read not counted when it fails", "expect": "calls into other add-ons that fail"},
               {"old": "\t\t\tif i > 1 then", "new": "\t\t\tif false then",
                "rule": "a repeated error stays where it was first kept", "expect": "the repeat moved to the front"},
               {"old": "now - (sentAt[area] or -QUIET) >= QUIET", "new": "true",
                "rule": "a message that changes every frame floods the error handler",
                "expect": "a's new messages within 10 s: not sent on"},
               {"old": "\treturn fn(unpack(call, 1, call.n))", "new": "\treturn fn(call[1])",
                "rule": "a tried call gets its first argument only", "expect": "each handler gets the event's arguments"},
               {"old": "pcall(g.set, g.to)", "new": "g.set(g.to)",
                "rule": "a glide's end fails again on the pane that failed", "expect": "one record"},
               {"old": "if ok and now == g.at then", "new": "if ok then",
                "rule": "a glide's end snaps a pane other code drew meanwhile", "expect": "keeps its place"},
               {"old": "\trun = true\n\tfinish()\nend", "new": "\tfinish()\nend",
                "rule": "an error in Swap's own end leaves it half done", "expect": "the list gone"},
               {"old": "ns.Try(\"chain panel motion\", placeEnd)", "new": "placeEnd()",
                "rule": "the chain panel's end stops at a placing that fails again", "expect": "the new words drawn"},
               {"old": "guardedTick(driver, 0) -- the first look", "new": "P.Tick() -- the first look",
                "rule": "the ping's first look unguarded", "expect": "the turn-in's ping failing at its first look"},
               {"old": "and not ns.Try(\"map ping\", ns.MapPing.Pulse) then\n\t\tns.Try(\"map ping\", ns.MapPing.Stop)",
                "new": "then\n\t\tns.MapPing.Pulse()", "rule": "a failing pulse repeats every docked frame",
                "expect": "the pulse let go"},
               {"old": "watch:SetScript(\"OnUpdate\", ns.Guard(\"scroll bar\", function(_, el)",
                "new": "watch:SetScript(\"OnUpdate\", select(1, function(_, el)",
                "rule": "a scroll bar's hover watch errs every frame", "expect": "a scroll bar's hover watch failing"},
               {"old": "grip:SetScript(\"OnUpdate\", guardedStep)", "new": "grip:SetScript(\"OnUpdate\", step)",
                "rule": "a scroll bar's drag errs every frame", "expect": "a scroll bar's drag failing"},
               {"old": "\t\tguarded(self, 0)", "new": "\t\tfollow(self)",
                "rule": "the XP tooltip's first look unguarded", "expect": "the XP bar's tooltip failing"},
               {"old": "\t\tself:Hide()\n\t\tself:SetScript(\"OnUpdate\", fade)\n", "new": "\t\tself:Hide()\n",
                "rule": "after a toast's error no toast fades in again", "expect": "the next one fades in"},
               {"old": "\t\tdragStep(self, 0)\n", "new": "\t\tfromCursor()\n",
                "rule": "a settings slider's press unguarded", "expect": "a settings slider's drag failing"},
               {"old": "driver:SetScript(\"OnUpdate\", ns.Guard(\"item index\", function(self)",
                "new": "driver:SetScript(\"OnUpdate\", select(1, function(self)",
                "rule": "the item index errs every frame", "expect": "the item index failing"},
               {"old": "local msg = e.msg:gsub(\"|\", \"||\")", "new": "local msg = e.msg",
                "rule": "a | in an error's message starts a colour or link in chat", "expect": "as written"},
               {"old": "if file and not (#at > 0 and file == \"Core.lua\") then", "new": "if file then",
                "rule": "the check's where line full of the error plumbing's own frames", "expect": "as written"},
               {"old": "ns.Record(area, err, 3)", "new": "ns.Record(area, err, 2)",
                "rule": "the kept stack starts in our message handler, not where the error happened",
                "expect": "as written"},
               {"old": "self:SetScript(\"OnUpdate\", nil) -- stopped: kept once, not every frame", "new": "local _ = nil",
                "rule": "a guarded driver runs on after its error", "expect": "the watch stopped"},
               {"old": "\t\t\t\tns.Try(area, stop, self)", "new": "\t\t\t\tstop(self)",
                "rule": "a guarded driver's stop unguarded", "expect": "whose stop fails too"},
               {"old": "\t\tns.Try(\"search motion\", set, to)", "new": "\t\tset(to)",
                "rule": "the search well's end stops at a set that fails again", "expect": "the button back"},
               {"old": "\tns.Try(\"search motion\", set, from)", "new": "\tset(from)",
                "rule": "the search well's first frame unguarded", "expect": "close failing at every frame"},
               {"old": "\tlocal pulse = P.mode == \"pulse\"\n\tP.mode, P.sel, P.ui, P.play, P.til, P.game = nil, nil, nil, false, nil, nil -- first: a glow that fails can't keep it\n\tif pulse then\n\t\tns.Try(\"map ping\", ns.MapMarks.Lift, 0) -- the pick's glow at its rest\n\tend\n",
                "new": "\tif P.mode == \"pulse\" then\n\t\tns.MapMarks.Lift(0)\n\tend\n\tP.mode, P.sel, P.ui, P.play, P.til = nil, nil, nil, false, nil\n",
                "rule": "a glow that fails keeps the pulse erring every docked frame", "expect": "whose glow fails"},
               {"old": "\t\tif index.state == \"building\" then", "new": "\t\tif true then",
                "rule": "a draw that fails as the index ends throws the index away", "expect": "the index kept"},
               {"old": "\t\tself:Hide()\n\t\tif index.state == \"building\" then", "new": "\t\tif index.state == \"building\" then",
                "rule": "the item index's driver left shown after an error", "expect": "its driver hidden"},
               {"old": "\t\tcheckErrors(line) -- a build that failed: its error", "new": "",
                "rule": "a failed build's error missing from the check", "expect": "a build that failed at login"}],
    "maprules": [{"old": "\treturn (tostring(s or \"\"):lower():gsub(\"^%s+\", \"\"):gsub(\"%s+$\", \"\"))",
                  "new": "\treturn (tostring(s or \"\"):lower())",
                  "rule": "names compared with their spaces (Logic.Lower)", "expect": "got \"  plague wolf pelt"},
                 {"old": "\treturn (tostring(s or \"\"):lower():gsub(\"^%s+\", \"\")",
                  "new": "\treturn (tostring(s or \"\"):gsub(\"^%s+\", \"\")",
                  "rule": "names compared in their case (Logic.Lower)", "expect": "got \"Plague Wolf Pelt\""}],
    "boot": [{"old": "\tmigrate(db)", "new": "",
              "rule": "an old save's dead keys kept (no migrate)", "expect": "chars: expected nil"},
             {"old": "\tdb.point = ns.Logic.ValidPoint(db.point)",
              "new": "\tdb.point = type(db.point) == \"table\" and db.point or nil",
              "rule": "a saved position used unchecked", "expect": "the window built"},
             {"old": "\tif ns.Try(\"build\", I.Build) then", "new": "\tif pcall(I.Build) or true then",
              "rule": "a failed build carries on half-built", "expect": "no half-built window in use"},
             {"old": "\t\tif ns.frame and ns.frame:IsShown() and ns.MapDock.Busy() then",
              "new": "\t\tif ns.frame:IsShown() and ns.MapDock.Busy() then",
              "rule": "the redirect's check reads a stood-down window",
              "expect": "the redirect's check leaves the game's log be"}],
}

# The broken add-on must still load and log in before its suite's failure counts.
LOAD = """return function()
    T.MockLog()
    T.FakeQuestie()
    T.Load({ cdb = { selected = 6184, drawerWant = true } })
    assert(T.ns and T.ns.frame, "no window after PLAYER_LOGIN")
end"""


def apply(old, new):
    """Finds the one occurrence of old across the add-on's Lua: (file, its text with the break, None) or
    (None, None, problem)."""
    found = [(p, p.read_bytes().decode("utf-8").count(old)) for p in addon_lua(ROOT)]
    found = [(p, n) for p, n in found if n]
    total = sum(n for _, n in found)
    if total != 1:
        where = ", ".join("%s x%d" % (p.relative_to(ROOT).as_posix(), n) for p, n in found) or "nowhere"
        return None, None, "the break's text is found %d times (%s), not once" % (total, where)
    path = found[0][0]
    return path.relative_to(ROOT).as_posix(), path.read_bytes().decode("utf-8").replace(old, new), None


def loads():
    """(True, None) when the add-on, with the break planted in runtests.OVERRIDES, loads and logs in on the stub."""
    lua = runtests.base(ROOT)
    ok, err = lua.eval("function(f) local ok, err = pcall(f) return ok, tostring(err) end")(lua.execute(LOAD))
    return bool(ok), None if ok else err


def one(args):
    """(suite, counted, message, shown errors) for one break of one suite. Runs in a worker process: the break is
    planted in memory (runtests.OVERRIDES), never written to a file."""
    suite, brk, show = args
    file, text, problem = apply(brk["old"], brk["new"])
    if problem:
        return suite, False, "%s: %s" % (brk["rule"], problem), ""
    runtests.OVERRIDES.clear()
    runtests.OVERRIDES[(ROOT / file).as_posix()] = text
    runtests._BC.clear()
    try:
        ok, err = loads()
        if not ok:
            return suite, False, "%s: the broken add-on doesn't load and log in (%s), so the break proves nothing" % (
                brk["rule"], err.splitlines()[0] if err else "?"), ""
        with redirect_stdout(io.StringIO()):
            _, fails = runtests.run_suite(ROOT, suite)
    finally:
        runtests.OVERRIDES.clear()
        runtests._BC.clear()
    shown = "".join("    %s / %s\n      %s\n" % (suite, n, e.replace("\n", "\n      ")) for n, e in fails) if show else ""
    if not fails:
        return suite, False, "%s in %s: the suite STILL PASSES" % (brk["rule"], file), shown
    hit = next(((n, e) for n, e in fails if brk["expect"] in n + " / " + e), None)
    if not hit:
        n, e = fails[0]
        return suite, False, "%s in %s: %d test(s) failed, but none on %r; first: %s / %s" % (
            brk["rule"], file, len(fails), brk["expect"], n, e.splitlines()[0] if e else ""), shown
    return suite, True, "%s in %s: %d test(s) failed, on %r in %s" % (
        brk["rule"], file, len(fails), brk["expect"], hit[0]), shown


def write_log(lines, suites):
    """tests/break-log.txt keeps one line per suite: a run of some suites replaces only their lines."""
    log = ROOT / "tests" / "break-log.txt"
    keep = {}
    if log.exists():
        for ln in log.read_text(encoding="utf-8").splitlines()[1:]:
            m = re.match(r"(?:ok  |FAIL) (\S+?):", ln)
            if m:
                keep[m.group(1)] = ln
    for ln in lines[1:]:
        m = re.match(r"(?:ok  |FAIL) (\S+?):", ln)
        if m:
            keep[m.group(1)] = ln
    log.write_bytes(("\n".join([lines[0]] + [keep[k] for k in sorted(keep)]) + "\n").encode("utf-8"))


def main():
    show = "--show" in sys.argv
    asked = [a for a in sys.argv[1:] if not a.startswith("--")]
    unknown = [s for s in asked if s not in BREAKS]
    suites = [s for s in asked if s in BREAKS] or sorted(BREAKS)
    have = sorted(p.stem[5:] for p in (ROOT / "tests").glob("test_*.lua"))
    missing = [s for s in have if s not in BREAKS] if not asked else []
    lines = ["break check %s" % datetime.datetime.now().strftime("%Y-%m-%d %H:%M")]
    ok_all = True
    work = [(s, b, show) for s in suites for b in (BREAKS[s] if isinstance(BREAKS[s], list) else [BREAKS[s]])]
    work.sort(key=lambda w: runtests.SLOW.index(w[0]) if w[0] in runtests.SLOW else len(runtests.SLOW))
    with ProcessPoolExecutor(max_workers=min(12, os.cpu_count() or 1)) as ex:
        res = list(ex.map(one, work))
    for s in suites:
        mine = [r for r in res if r[0] == s]
        for r in mine:
            sys.stdout.write(r[3])
        ok = all(r[1] for r in mine)
        ok_all = ok_all and ok
        lines.append(("ok   " if ok else "FAIL ") + "%s: %s" % (s, "; ".join(r[2] for r in mine)))
        print(lines[-1])
    for s in missing:
        lines.append("FAIL %s: no break defined" % s)
        print(lines[-1])
        ok_all = False
    for s in unknown:
        lines.append("FAIL %s: no such suite in BREAKS" % s)
        print(lines[-1])
        ok_all = False
    write_log(lines, suites)
    return 0 if ok_all else 1


if __name__ == "__main__":
    sys.exit(main())
