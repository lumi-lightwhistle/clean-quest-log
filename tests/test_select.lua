-- select: Up / Down, reveal offsets in whole rows, row and header clicks, the wheel, OpenQuest true / false, and a
-- search cleared (or a zone opened) when it hides the quest OpenQuest asks for.
local function open(sel, cdb)
	T.MockLog()
	cdb = cdb or {}
	cdb.selected = sel or 6184
	local ns = T.Load({ cdb = cdb })
	ns.Show()
	return ns
end

-- The quest IDs drawn in the pooled rows, top to bottom, and the row showing a quest.
local function drawn(ns)
	local out = {}
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "quest" then
			out[#out + 1] = row.data.q.id
		end
	end
	return out
end

local function rowFor(ns, id)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "quest" and row.data.q.id == id then
			return row
		end
	end
end

local function zoneRow(ns, zone)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "zone" and row.data.zone == zone then
			return row
		end
	end
end

local function visible(ns, id)
	local L = ns.Layout
	for n, r in ipairs(ns.rows) do
		if r.kind == "quest" and r.q.id == id then
			local top = (n - 1 - ns.S.offset) * L.row.h
			return top >= 0 and top + L.row.h <= L.ls.h
		end
	end
	return false
end

T.test("Up and Down step through quest rows, skipping headers, and stop at the ends", function()
	local ns = open(7261)
	ns.MoveSelection(1)
	T.eq(ns.S.sel, 6804, "Alterac Valley's only quest, then Azshara's first (the header is skipped)")
	ns.MoveSelection(1)
	T.eq(ns.S.sel, 6805)
	ns.MoveSelection(-1)
	ns.MoveSelection(-1)
	T.eq(ns.S.sel, 7261)
	ns.MoveSelection(-1)
	T.eq(ns.S.sel, 7261, "stays on the first quest")
	T.eq(ns.cdb.selected, 7261, "the selection is saved per character")
	local last = ns.M.quests[#ns.M.quests].id
	ns.SelectQuest(last)
	ns.MoveSelection(1)
	T.eq(ns.S.sel, last, "stays on the last quest")
end)

T.test("moves keep the selected row in view, scrolling by whole rows", function()
	local ns = open(7261)
	T.eq(ns.S.offset, 0)
	for _ = 1, 40 do
		ns.MoveSelection(1)
		T.eq(ns.S.offset % 1, 0, "offset in whole rows")
		T.ok(visible(ns, ns.S.sel), "the selected row is in view")
		T.ok(rowFor(ns, ns.S.sel) ~= nil, "and drawn")
	end
	local deepest = ns.S.offset
	T.ok(deepest > 0, "the list scrolled")
	T.eq(deepest, ns.Logic.MaxOffset(#ns.rows, ns.Layout.ls.h, 18), "the last quest puts the list at its end")
	for _ = 1, 40 do
		ns.MoveSelection(-1)
		T.ok(visible(ns, ns.S.sel))
	end
	T.eq(ns.S.sel, 7261)
	T.eq(ns.S.offset, 1, "the first quest's row at the top; its header stays above, as the mock's reveal()")
end)

T.test("the drawn rows are the rows at the offset; the wheel scrolls three rows and clamps", function()
	local ns = open(7261)
	local area = ns.F.list
	WOW.RunScript(area, "OnMouseWheel", -1)
	T.eq(ns.S.offset, 3)
	for i, row in ipairs(ns.F.rows) do
		if row:IsShown() then
			T.ok(row.data == ns.rows[3 + i], "row " .. i .. " draws rows[offset + i]")
		end
	end
	for _ = 1, 50 do
		WOW.RunScript(area, "OnMouseWheel", -1)
	end
	T.eq(ns.S.offset, ns.Logic.MaxOffset(#ns.rows, ns.Layout.ls.h, 18))
	for _ = 1, 50 do
		WOW.RunScript(area, "OnMouseWheel", 1)
	end
	T.eq(ns.S.offset, 0)
	T.eq(ns.S.sel, 7261, "the wheel never changes the selection")
end)

T.test("a quest row click selects it; a header click shuts and opens its zone for this character", function()
	local ns = open(6184)
	rowFor(ns, 6804):Click()
	T.eq(ns.S.sel, 6804)
	T.ok(rowFor(ns, 6804).sel:IsShown(), "the selection band on the clicked row")
	T.ok(not rowFor(ns, 6805).sel:IsShown(), "and on no other")
	zoneRow(ns, "Azshara"):Click()
	T.eq(ns.cdb.closed["Azshara"], true)
	T.eq(rowFor(ns, 6805), nil, "Azshara's quests are gone")
	T.eq(zoneRow(ns, "Azshara").data.count, 3, "the header keeps its count")
	T.eq(ns.S.sel, 6804, "a shut zone keeps the selection")
	zoneRow(ns, "Azshara"):Click()
	T.eq(ns.cdb.closed["Azshara"], nil)
	T.ok(rowFor(ns, 6805) ~= nil)
end)

T.test("OpenQuest: false for a quest not in the log (or no number), true and shown for one in it", function()
	local ns = open(6184)
	ns.Hide()
	T.eq(ns.OpenQuest(123456), false)
	T.eq(ns.OpenQuest("nope"), false)
	T.eq(ns.OpenQuest(nil), false)
	T.ok(not ns.frame:IsShown(), "a refused quest leaves the window shut")
	T.eq(ns.OpenQuest(4866), true)
	T.ok(ns.frame:IsShown())
	T.eq(ns.S.sel, 4866)
	T.ok(visible(ns, 4866), "revealed")
	T.eq(ns.OpenQuest("4729"), true, "a numeric string works")
	T.eq(ns.S.sel, 4729)
	T.eq(_G.CleanQuestLog.OpenQuest(6184), true, "the public entry point")
	T.eq(ns.S.sel, 6184)
end)

T.test("OpenQuest on a quest the game has but the list leaves out (hidden): false, the window stays shut", function()
	local ns = open(6184)
	ns.Hide()
	WOW.quests[4866].hidden = true
	WOW.Fire("QUEST_LOG_UPDATE")
	T.ok(C_QuestLog.IsOnQuest(4866), "the game says it is on the quest")
	T.eq(ns.OpenQuest(4866), false)
	T.ok(not ns.frame:IsShown(), "no other quest shown in its place")
	T.eq(ns.S.sel, 6184, "the selection kept")
end)

T.test("OpenQuest opens a zone the player shut and reveals the row", function()
	local ns = open(7261, { closed = { ["Blackrock Spire"] = true } })
	T.eq(rowFor(ns, 4866), nil)
	T.eq(ns.OpenQuest(4866), true)
	T.eq(ns.cdb.closed["Blackrock Spire"], nil, "the zone is open again")
	T.ok(rowFor(ns, 4866) ~= nil and visible(ns, 4866))
	T.ok(rowFor(ns, 4866).sel:IsShown())
end)

T.test("OpenQuest clears a search that hides the quest and keeps one that shows it", function()
	local ns = open(7261)
	ns.F.search:SetText("azshara")
	T.eq(ns.S.q, "azshara")
	T.eq(ns.OpenQuest(6184), true)
	T.eq(ns.S.q, "", "the search is cleared")
	T.eq(ns.F.search:GetText(), "", "and the box is empty")
	T.ok(rowFor(ns, 6184) ~= nil and visible(ns, 6184))

	ns.F.search:SetText("Flint")
	T.eq(ns.S.q, "flint")
	ns.ToggleAll() -- shut every zone for this search
	T.eq(rowFor(ns, 6184), nil)
	T.eq(ns.OpenQuest(6184), true)
	T.eq(ns.S.q, "flint", "a search that shows the quest stays")
	T.eq(ns.S.qShut["Western Plaguelands"], nil, "its zone opens for the search")
	T.ok(rowFor(ns, 6184) ~= nil)
	T.eq(ns.cdb.closed["Western Plaguelands"], nil, "the per-character zones are untouched")
end)

T.test("OpenQuest on a quest under a header the game has collapsed", function()
	local ns = open(7261)
	WOW.Collapse("Blackrock Spire", true)
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.RunTimers()
	T.ok(ns.M.byId[4866] ~= nil, "still in our model")
	T.eq(ns.OpenQuest(4866), true)
	T.ok(rowFor(ns, 4866) ~= nil and visible(ns, 4866))
end)

T.test("search: the list goes to the top; clearing it reveals the selection", function()
	local ns = open(7261)
	ns.SelectQuest(5082)
	T.ok(ns.S.offset > 0)
	ns.F.search:SetText("the")
	T.eq(ns.S.offset, 0, "a search starts at the top")
	ns.F.search:SetText("")
	T.ok(visible(ns, 5082), "no search: the selected row is revealed")
	T.eq(#drawn(ns) > 0, true)
end)

T.test("draw order: every row and the thumb's area sit above the list art after ApplyLevels", function()
	local ns = open(6184)
	ns.ApplyLevels()
	local art = ns.F.listHolder:GetFrameLevel()
	T.ok(ns.F.listArea:GetFrameLevel() > art, "the scroll area above the art's frame")
	for _, row in ipairs(ns.F.rows) do
		T.ok(row:GetFrameLevel() > art, "each row above the art's frame")
	end
	T.ok(ns.F.pageContent:GetFrameLevel() > ns.F.page:GetFrameLevel(), "the page text above the parchment")
end)

T.test("the list header's tabs: Ready selects the first ready quest when the selected one isn't; All shows all again",
	function()
		local ns = open(6184)
		local M, F = ns.M, ns.F
		local notReady
		for _, q in ipairs(M.quests) do
			notReady = notReady or (not q.ready and q.id)
		end
		ns.SelectQuest(notReady)
		T.ok(F.all.on and not F.ready.on, "All chosen")
		T.eq(F.all.count:GetText(), M.count .. "/" .. M.max)
		T.eq(F.ready.count:GetText(), tostring(M.readyN))
		F.ready:Click()
		T.eq(ns.S.flt, "ready")
		T.ok(F.ready.on and not F.all.on, "Ready chosen")
		local first
		for _, z in ipairs(M.zones) do
			for _, q in ipairs(M.byZone[z]) do
				first = first or (q.ready and q.id)
			end
		end
		T.eq(ns.S.sel, first, "the first ready quest in log order")
		for _, id in ipairs(drawn(ns)) do
			T.ok(M.byId[id].ready, "only ready rows")
		end
		T.ok(rowFor(ns, first), "and it shows")
		-- a ready quest picked under Ready stays picked when going back to All
		F.all:Click()
		T.eq(ns.S.flt, "all")
		T.eq(ns.S.sel, first)
		T.ok(#drawn(ns) > M.readyN or #drawn(ns) >= 20, "all rows back")
		-- the selected quest already ready: Ready keeps it
		F.ready:Click()
		T.eq(ns.S.sel, first)
	end)

T.test("the list header's row: All, a rule, Ready, the search box, the fold button at the right end", function()
	local ns = open(6184)
	local F, L = ns.F, ns.Layout
	local function x0(r)
		local wl = WOW.AbsRect(ns.frame)
		local l, _, r2 = WOW.AbsRect(r)
		return l - wl, r2 - wl
	end
	local a0, a1 = x0(F.all)
	local r0, r1 = x0(F.ready)
	local s0 = x0(F.search)
	local f0, f1 = x0(F.fold)
	T.near(a0, L.listHead.tabX, 1e-6, "All at the tabs' start")
	T.near(r0, a1 + L.head.divider.w, 1e-6, "Ready after the rule")
	T.near(s0 - L.search.artL, r1 + L.listHead.searchGap, 1e-6, "the search box 6.67 after")
	T.near(f1, L.listHead.x + L.listHead.w - L.listHead.endGap, 1e-6, "the fold button at the right end")
	T.near(f1 - f0, 20, 1e-6)
	-- the fold button: minus while every zone is open, plus once one is shut
	T.eq(F.fold.glyph:GetTexture(), ns.MEDIA .. "GlyphMinus")
	F.fold:Click()
	T.eq(F.fold.glyph:GetTexture(), ns.MEDIA .. "GlyphPlus", "all shut: it opens them")
	F.fold:Click()
	T.eq(F.fold.glyph:GetTexture(), ns.MEDIA .. "GlyphMinus")
end)
