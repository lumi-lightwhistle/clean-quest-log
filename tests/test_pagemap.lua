-- pagemap (round 61, the user's picks "A and H", 23 Dec 2026, docs/decisions/page-head.md): the map behind the quest page's title
-- (UI/Page/PageMap.lua, L.pageMap): which place it shows, brown while the quest is under way, in its own colours once it is
-- complete, those spreading from the place once, when it is completed as you look at it; a dungeon's painting; none in a
-- battleground.
local TOL = 0.02
local ID, WS, WPL, BRD, WSG, ONY = 92069, 618, 28, 1584, 3277, 2159
local UI = { [WS] = 1452, [WPL] = 1422, [15] = 1445, [WSG] = 1445 }

-- The mock's 92069 under heading `zone`, with goals `goals`, their places (NPCs in zone `z` at `spots`), its turn-in at `to`.
local function open(o)
	o = o or {}
	T.MockLog()
	WOW.SetLog({ { name = o.zone or "Winterspring", { id = ID, title = "Winterfall Activity", level = 56, desc = "x", obj = "y",
		xp = 500, tag = o.tag, objectives = o.goals or { { "Shaman slain", 1, 8 } } } },
		{ name = "Durotar", { id = 7261, title = "Another", level = 5, desc = "x", obj = "y", xp = 5, objectives = {} } } })
	if not o.bare then
		local Fx = T.FakeQuestie({ zones = { ui = UI, dungeons = { [BRD] = { "Blackrock Depths" },
			[ONY] = { "Onyxia's Lair", { { 15, 52, 76 } } } } },
			extra = { [ID] = { name = "Winterfall Activity", questLevel = 56, zoneOrSort = o.sort or WS, startedBy = { {}, {}, {} },
				finishedBy = { o.to and { 90002 } or {}, {}, {} }, objectives = { o.spots and { { 90001, "Shaman" } } or {}, {}, {} } } } })
		Fx.npcs[90001] = { name = "Shaman", zoneID = o.z or WS, spawns = { [o.z or WS] = o.spots or {} } }
		Fx.npcs[90002] = { name = "Salfa", zoneID = o.toZ or WS, spawns = { [o.toZ or WS] = { o.to } } }
	end
	WOW.areaNames = { [BRD] = "Blackrock Depths", [WSG] = "Warsong Gulch", [ONY] = "Onyxia's Lair", [WS] = "Winterspring", [WPL] = "Western Plaguelands" }
	WOW.mapInfo = { [1452] = { name = "Winterspring", mapType = 3 }, [1422] = { name = "Western Plaguelands", mapType = 3 },
		[1445] = { name = "Dustwallow Marsh", mapType = 3 } }
	for ui in pairs(WOW.mapInfo) do
		WOW.mapArt[ui] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { ui } }
	end
	WOW.quests[ID].complete = o.ready
	local ns = T.Load({ cdb = { selected = ID } })
	ns.Show()
	ns.OpenSwap()
	WOW.Advance(1)
	return ns
end

-- The page's map pieces that show: brown's (`grey`), or its colours'.
local function pieces(ns, grey)
	local out = {}
	for _, r in ipairs(ns.F.pageContent._regions) do
		if r.masked and r:IsShown() and ((r._masks[3] == nil) == (grey == true)) then
			out[#out + 1] = r
		end
	end
	return out
end

-- The files those pieces draw, each once.
local function files(ns, grey)
	local out, seen = {}, {}
	for _, r in ipairs(pieces(ns, grey)) do
		local f = tostring(r:GetTexture())
		out[#out + 1], seen[f] = not seen[f] and f or nil, true
	end
	return table.concat(out, " ")
end

local function disc(ns) -- how far the colours reach, in layout units
	return pieces(ns)[1]._masks[3]:GetWidth() / 2 / ns.Layout.k
end

local function finish(ns)
	local q = WOW.quests[ID]
	for _, g in ipairs(q.objectives) do
		g[2] = g[3]
	end
	q.complete = true
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	return ns
end

-- Where the map's spot x, y (of 100) is drawn, in the map's own strip (shares of it), from a whole-map piece.
local function spot(ns, x, y)
	local t = pieces(ns, true)[1]
	local c, b, m = t._calls.SetTexCoord, T.box(ns, t, ns.F.pageContent), T.box(ns, t._masks[1], ns.F.pageContent)
	local u, v = (x / 100 - c[1]) / (c[2] - c[1]), (y / 100 - c[3]) / (c[4] - c[3])
	return (b.x + u * b.w - m.x) / m.w, (b.y + v * b.h - m.y) / m.h
end

----------------------------------------
T.test("MidSpot: the spot nearest their middle, never one between them", function()
	local mid = T.Load().Logic.MidSpot
	T.eq(mid({ { 10, 10 }, { 40, 40 }, { 90, 90 } })[1], 40)
	T.eq(mid({ { 10, 10 }, { 90, 90 } })[1], 10, "two: a true one")
	T.eq(mid({ { 7, 8 } })[2], 8)
end)

T.test("under way: the zone's own map in brown, the quest's place where the picture lies, behind every word", function()
	local ns = open({ spots = { { 66, 36 }, { 67, 37 }, { 66.5, 36.4 } } })
	local on, L = pieces(ns, true), ns.Layout
	T.eq(files(ns, true), "1452", "Winterspring's one file, nothing explored")
	T.eq(on[1]._calls.SetDesaturation[1], 1, "no colour of its own")
	T.eq(#pieces(ns), 0, "none of its colours")
	local x, y = spot(ns, 66.5, 36.4)
	T.near(x, L.pageMap.at[1], TOL, "the place across")
	T.near(y, L.pageMap.at[2], TOL, "and down")
	local layer, sub = on[1]:GetDrawLayer()
	T.ok(layer == "BACKGROUND" and sub < 0, "under the words and the lit goal")
	local m = T.box(ns, on[1]._masks[1], ns.F.pageContent)
	T.near(m.x + m.w, L.ps.padL + L.ps.contentW + L.pageMap.right, TOL, "its right end past the words'")
	T.near(m.y, -L.pageMap.up, TOL, "from the page's top")
	local n = #ns.F.pageContent._regions
	ns.RenderPage()
	T.eq(#ns.F.pageContent._regions, n, "drawn once")
end)

T.test("which place: the goal's zone, the turn-in's with nothing to do on the way, else the quest's own zone", function()
	local ns = open({ zone = "Western Plaguelands", spots = { { 50, 50 } } })
	T.eq(files(ns, true), "1452", "where the goal is, not the heading's")
	ns = open({ zone = "Western Plaguelands", sort = WPL, goals = {}, to = { 27, 34 } })
	T.eq(files(ns, true), "1452", "a delivery: where it goes")
	T.near((spot(ns, 27, 34)), ns.Layout.pageMap.at[1], TOL, "at whom it goes to")
	ns = open({ zone = "Western Plaguelands", sort = WPL, to = { 27, 34 } })
	T.eq(files(ns, true), "1422", "a goal with no known place: its own zone")
end)
-- a delivery's map lies round its zone, not whom it goes to
T.catches("#Logic.GoalsTold(q.goals, ctx.e.obj) == 0", "false")

T.test("no Questie: the heading's own zone, or none where it is no place", function()
	local ns = open({ zone = "Western Plaguelands", bare = true })
	T.eq(files(ns, true), "1422")
	ns = open({ zone = "Miscellaneous", bare = true })
	T.eq(#pieces(ns, true), 0, "nowhere known: none")
end)

-- Seen in game with Questie turned off, 26 Dec 2026: the map stayed where the player was.
T.test("no Questie: the docked map's zone is the heading's; no Auto-open chains; Ready's tooltip says no +0 XP", function()
	local ns = open({ zone = "Western Plaguelands", bare = true })
	T.eq((ns.F.mapCtx or {}).ui, 1422, "its heading's zone")
	T.eq(ns.F.swapAuto:IsShown(), false, "there are no chains to open")
	WOW.RunScript(ns.F.ready, "OnEnter")
	T.eq(#WOW.tooltip.lines, 2, "its title and how many")
	ns.M.readyXP = 500
	WOW.RunScript(ns.F.ready, "OnEnter")
	T.eq(#WOW.tooltip.lines, 3, "and what they pay")
	ns = open({ zone = "Miscellaneous", bare = true })
	T.eq((ns.F.mapCtx or {}).ui, nil, "no place: the map is left as it is")
	Questie = { API = { isReady = false } }
	T.eq(ns.PlaceReady(), false, "still loading: waited for, so the map turns once")
	Questie = nil
	ns = open({ zone = "Western Plaguelands" })
	T.ok(ns.F.swapAuto:IsShown(), "with Questie")
end)
-- the map stays where the player is
T.catches("ctx.ui = (ns.HeadPlace(q.zone) or {}).ui", "")
-- a tick box that does nothing
T.catches("a:SetShown(ns.Questie.Loaded())", "a:Show()")
-- "+0 XP"
T.catches("xp > 0 and { key", "{ key")

T.test("a dungeon: its big painting, or the way in; a battleground: none, its crest in the line under the title", function()
	local ns = open({ zone = "Blackrock Depths", sort = BRD, tag = "Dungeon" })
	local big = ns.Layout.headPlace.at[BRD].big
	T.eq(pieces(ns, true)[1]:GetTexture(), big.file, "its painting")
	local m = T.box(ns, pieces(ns, true)[1]._masks[1])
	T.near(m.w, ns.Layout.pageMap.paint.w, TOL)
	ns = open({ zone = "Onyxia's Lair", sort = ONY, tag = "Raid" })
	T.eq(files(ns, true), "1445", "one with no painting: the zone it is entered from")
	local x, y = spot(ns, 52, 76)
	T.near(x, ns.Layout.pageMap.at[1], TOL, "at its door")
	T.near(y, ns.Layout.pageMap.at[2], TOL)
	ns = open({ zone = "Warsong Gulch", sort = WSG, tag = "PvP" })
	T.eq(#pieces(ns, true), 0, "a battleground: no map")
	local crest = ns.F.pageBlocks.levelIcon
	T.ok(crest:IsShown())
	local want = UIParent:CreateTexture()
	ns.SetIcon(want, "PvPBadge")
	T.eq(tostring(crest:GetTexture()) .. tostring(crest:GetAtlas()), tostring(want:GetTexture()) .. tostring(want:GetAtlas()), "the list's crest")
end)
-- a battleground's quest shows a map
T.catches("p.k ~= 3 and inZone(", "inZone(")

T.test("complete: the same bit of map in its own colours; failed: brown", function()
	local ns = open({ spots = { { 66, 36 } }, ready = true })
	local b, c = pieces(ns, true)[1], pieces(ns)
	T.ok(#c > 0, "its colours")
	T.eq(c[1]:GetTexture(), b:GetTexture(), "the same map")
	T.eq(table.concat({ unpack(c[1]._calls.SetTexCoord) }, " "), table.concat({ unpack(b._calls.SetTexCoord) }, " "), "the same bit of it")
	T.near(disc(ns), ns.Layout.pageMap.spread.r, TOL, "all of them there, no spreading on a page just opened")
	ns.SelectQuest(7261)
	T.eq(#pieces(ns), 0, "gone with its quest")
	ns.SelectQuest(ID)
	T.near(disc(ns), ns.Layout.pageMap.spread.r, TOL, "back at once")
	local real = C_QuestLog.IsFailed
	WOW.quests[ID].complete = nil
	C_QuestLog.IsFailed = function(id)
		return id == ID
	end
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	local n, brown = #pieces(ns), #pieces(ns, true)
	C_QuestLog.IsFailed = real
	T.eq(n, 0, "failed: no colour")
	T.ok(brown > 0, "the brown stays")
end)
-- the colours spread each time a finished quest's page opens
T.catches("if seen and colour and", "if done and colour and")

T.test("completed as you look: the colours spread from the place once, under a second", function()
	local ns = open({ spots = { { 66, 36 } } })
	local S = ns.Layout.pageMap.spread
	T.ok(S.secs < 1)
	finish(ns)
	local a = disc(ns)
	T.ok(a < S.r / 4, "from nearly nothing: " .. a)
	local m, d = T.box(ns, pieces(ns)[1]._masks[1]), T.box(ns, pieces(ns)[1]._masks[3])
	T.near(d.x + d.w / 2, m.x + ns.Layout.pageMap.at[1] * m.w, TOL, "from the quest's place")
	T.near(d.y + d.h / 2, m.y + ns.Layout.pageMap.at[2] * m.h, TOL)
	WOW.Advance(S.secs / 2)
	local b = disc(ns)
	T.ok(b > a and b < S.r, "on its way: " .. b)
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	T.ok(disc(ns) >= b, "a redraw doesn't start it again")
	WOW.Advance(S.secs)
	T.near(disc(ns), S.r, TOL, "there")
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	T.near(disc(ns), S.r, TOL, "and never again")
end)

T.test("a place with no map: nothing drawn, nothing spreads", function()
	local ns = open({ zone = "Miscellaneous", bare = true })
	finish(ns)
	WOW.Advance(1)
	T.eq(#pieces(ns) + #pieces(ns, true), 0)
end)

T.test("completed with the window closed, or on another quest's page: the colours simply there", function()
	local ns = open({ spots = { { 66, 36 } } })
	ns.frame:Hide()
	finish(ns)
	T.ShowPage(ns)
	T.near(disc(ns), ns.Layout.pageMap.spread.r, TOL, "no spreading for what you didn't see")
	ns = open({ spots = { { 66, 36 } } })
	ns.SelectQuest(7261)
	finish(ns)
	ns.SelectQuest(ID)
	T.near(disc(ns), ns.Layout.pageMap.spread.r, TOL, "nor on coming back to it")
end)

T.test("an error in the spreading leaves the colours whole", function()
	T.ExpectErrors()
	local ns = open({ spots = { { 66, 36 } } })
	finish(ns)
	local d = pieces(ns)[1]._masks[3]
	local real, n = d.SetSize, 0
	d.SetSize = function(...)
		n = n + 1
		if n == 1 then
			error("boom")
		end
		return real(...)
	end
	WOW.Advance(0.1)
	T.near(disc(ns), ns.Layout.pageMap.spread.r, TOL)
end)

T.test("more of the map explored: laid over it, as strong together as the one", function()
	local ns = open({ spots = { { 66, 36 } } })
	local one = pieces(ns, true)[1]._calls.SetGradient[2].a
	C_MapExplorationInfo = { GetExploredMapTextures = function()
		return { { textureWidth = 400, textureHeight = 300, offsetX = 500, offsetY = 100, fileDataIDs = { 77 } } }
	end }
	WOW.Fire("MAP_EXPLORATION_UPDATED")
	T.eq(files(ns, true), "1452 77", "both")
	T.near(1 - (1 - pieces(ns, true)[1]._calls.SetGradient[2].a) ^ 2, one, TOL, "two layers, one strength")
end)
-- the explored parts of the map twice as strong
T.catches("Logic.Explored(art.pieces) and 1 - sqrt(1 - a) or ", "")
