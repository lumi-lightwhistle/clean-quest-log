-- Clean Quest Log: the chain's rows (round 49, the approved pictures, 23 Dec 2026, docs/decisions/chain-panel.md): a step's
-- "[60] Name", edge to edge, yours in the gold of its piece of the line with what to do under it, from the level on (round 73),
-- on one line, cut short (round 59: the page has it whole); the step on the page (S.panel.pick) is lit between two thin lines; a row under the pointer
-- lights up. A click shows the step on the page (ns.PickStep). Settings: which rows have the second line.
-- The bars beside them: ChainBar.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit

local U = ns.U
ns.DURING = "Opens during this quest" -- a quest you can take while yours is still in your log

----------------------------------------
-- A row's light and its words
----------------------------------------
local STATE = { done = "done", current = "current", log = "current" } -- anything else is ahead
local function stateOf(r)
	return r.again and r.state ~= "log" and "again" or STATE[r.state] or "ahead"
end

-- "[60] Name" in the chain's own colours, whatever the quest names wear in the list (the user, 25 Dec 2026, docs/decisions/colours.md): green
-- finished, gold yours, blue what you can do again and again (28 Dec 2026), off-white to come, the level quieter; both brighter under the pointer and on the step shown on the page: yours, a
-- gold as bright as it goes, paler.
local function words(row)
	local r, k = row.data, (row.over or row.picked) and L.chainRow.lit or 1
	local s = stateOf(r)
	local name, level = C.rowTitle[s], C.rowLevel[s]
	local c = s == "current" and Logic.Between(name, C.white, k - 1) or K.Lit(name, k)
	ns.Ink(row.title, c)
	return Logic.StepTitle(r, K.Code(K.Lit(level, k)))
end

-- row.words, row.click, row.who: its own, for a line that is no step (ChainMore.lua).
local function lookRow(row)
	local R, c = L.chainRow, C.rowLight
	row.title:SetText((row.words or words)(row))
	row.light:SetShown(row.over or row.picked or false)
	row.light:SetColorTexture(c[1], c[2], c[3], row.picked and R.pick or R.hot)
	for _, t in ipairs(row.edges) do
		t:SetShown(row.picked)
	end
end

-- Every row on show in the colours worn now.
function ns.InkChain()
	for _, rows in ipairs({ F.chainRows, F.chainMore }) do
		for _, row in ipairs(rows) do
			if (row.data or row.more) and row:IsVisible() then
				lookRow(row)
			end
		end
	end
end

local function rowEnter(row)
	row.over = true
	lookRow(row)
end

local function rowLeave(row) -- (or the row hidden: nothing to undo unless the pointer was on it)
	if row.over then
		row.over = nil
		if row.data or row.more then -- (none: folded away)
			lookRow(row)
		end
	end
end

local function rowClick(row)
	if row.click then
		row:click()
	elseif not ns.LinkClick(row.data.id, true) then
		ns.PickStep(row.index)
	end
end

----------------------------------------
-- The party on a step: the quest list's pill, the names under the pointer (UI/Frame/PartyPill.lua)
----------------------------------------
-- Made the first time a row has someone on it: most never do. It lies over the row, whose light and click it keeps.
local function makeParty(row)
	local p = ns.PartyPill(row)
	row.party = p
	p:SetScript("OnEnter", function(self)
		rowEnter(row)
		ns.PartyTip(self, row.who or row.data.under and "On this quest" or "On this step", self.party)
	end)
	p:SetScript("OnLeave", function()
		rowLeave(row)
		GameTooltip_Hide()
	end)
	p:SetScript("OnClick", function()
		rowClick(row)
	end)
	ns.LevelNew(p)
end

-- The pill on the name's line (its middle at `mid`), ending at `right` in the row; returns the room it takes.
local function fillParty(row, pt, right, mid)
	if pt and not row.party then
		makeParty(row)
	end
	if row.party then
		row.party:SetShown(pt ~= nil)
		row.party.party = pt
	end
	if not pt then
		return 0
	end
	local w = ns.PartyPillW()
	ns.SetPartyPill(row.party, #pt.who)
	row.party:SetPoint("LEFT", row, "TOPLEFT", U(right - w), -U(mid))
	return w
end

----------------------------------------
-- The second line
----------------------------------------
-- True when row r has the second line: what it needs, always; else as the setting chainRows says.
local function twoLines(r, picked)
	local m = ns.Setting("chainRows")
	return stateOf(r) == "current" or r.need or r.have or r.during or picked or m == "all" or (m == "open" and r.state ~= "done")
end

-- Row r's second line and its colour: what it needs (in green: you have it), that it opens during yours; else what to do, else where; your step ready to turn in: that.
local function subText(r)
	local need = Logic.NeedText(r, K.Code(C.note.past))
	if need or r.during then
		return need or ns.DURING, need and C.note.failed or C.rowSub
	end
	local q = stateOf(r) == "current" and ns.M and ns.M.byId[r.id]
	if q and q.ready then
		return "Ready to turn in", C.done
	end
	return Logic.ShortObjective(r.obj) or Logic.StepWhere(r),
		stateOf(r) == "current" and C.rowSub or r.state == "done" and C.placeName.done or C.rowTitle.ahead
end

local function makeSub(row)
	local fs = ns.Text(row, L.chainRow.sub.font, C.rowSub)
	fs:SetMaxLines(1) -- a line break in the text starts no second one
	fs:SetJustifyV("TOP")
	return fs
end

-- Where row r's words start: a side quest's further in.
local function startOf(r)
	return L.chainRow.x + (r.under and L.chainSide.x or 0)
end

-- What you haven't got is said whole: too long for its line it goes on under it (what you have is cut: its page has it). fs: a second line, made so.
local function subW(r)
	return L.wing.w - startOf(r) - L.chainRow.r
end
local function whole(fs, on)
	fs:SetWordWrap(on)
	fs:SetMaxLines(on and 2 or 1)
end

-- How much higher row r is for that.
local ruler
local function longer(r)
	if not r.need then
		return 0
	end
	if not ruler then
		ruler = makeSub(F.drawerContent)
		whole(ruler, true)
		ruler:Hide()
	end
	ruler:SetWidth(0)
	ruler:SetText((subText(r)))
	local w = K.Width(ruler)
	ruler:SetWidth(U(subW(r)))
	return w > subW(r) and ruler:GetStringHeight() / L.k / 2 or 0
end

-- Row r's height, and whether it has the second line.
function K.RowH(r, picked)
	local R, two = L.chainRow, twoLines(r, picked)
	return R.h + (two and R.sub.more + R.sub.lh + longer(r) or 0), two
end

----------------------------------------
-- Making and filling a row
----------------------------------------

local function placeSub(row, fs)
	local R, S = L.chainRow, L.chainRow.sub
	fs:SetPoint("TOPLEFT", row, "TOPLEFT", U(startOf(row.data)), -U(R.mid + S.y + (L.head.ink - 0.5) * S.font))
	fs:SetWidth(U(subW(row.data)))
end

-- What row's second line said, over the new one while it goes (ChainBlend.lua): q { words, _, r, g, b }.
function K.OldLine(row, q)
	row.was = row.was or makeSub(row)
	placeSub(row, row.was)
	row.was:SetText(q[1])
	ns.InkRGB(row.was, q[3], q[4], q[5])
	row.was:Show()
	return row.was
end

function K.MakeRow(parent)
	local R = L.chainRow
	local row = CreateFrame("Button", nil, parent)
	row:RegisterForClicks("LeftButtonUp")
	row.light = row:CreateTexture(nil, "BACKGROUND")
	row.light:SetAllPoints(row)
	row.edges = {}
	for i, at in ipairs({ "TOP", "BOTTOM" }) do
		local t = ns.PaintSolid(row:CreateTexture(nil, "BACKGROUND", nil, 1), C.pickLine, R.pickA)
		t:SetPoint(at .. "LEFT", row, at .. "LEFT", 0, 0)
		t:SetPoint(at .. "RIGHT", row, at .. "RIGHT", 0, 0)
		t:SetHeight(U(R.pickLine))
		row.edges[i] = t
	end
	row.title = ns.Text(row, R.font, C.rowTitle.ahead)
	row.sub = makeSub(row)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", rowLeave)
	row:SetScript("OnHide", rowLeave)
	row:SetScript("OnClick", rowClick)
	ns.LevelNew(row)
	return row
end

-- A line of the steps at y in the content, w x h, its words from x on; pt: the party on it ({ who, size }) or nil. Returns where its
-- words end.
function K.FillLine(row, y, w, h, x, pt)
	local R = L.chainRow
	ns.Place(row, F.drawerContent, 0, y, w, h)
	local room = fillParty(row, pt, w - R.r, R.mid) -- the party at the right of the name
	room = room > 0 and room + R.clear or 0
	row.title:SetPoint("LEFT", row, "TOPLEFT", U(x), -U(R.mid + L.head.ink * R.font))
	local far = x + K.Fit(row.title, (row.words or words)(row), w - x - R.r - room)
	lookRow(row)
	row:Show()
	return room > 0 and w - R.r or far
end

-- Fills row r (index i of the chain) and places it at y in the content, w x h; two: with its second line; picked: it stands
-- on the page; pt: as above. Returns where its words end.
function K.FillRow(row, r, i, y, w, h, two, picked, pt)
	row.index, row.data, row.picked = i, r, picked
	local x = startOf(r)
	local far = K.FillLine(row, y, w, h, x, pt)
	row.sub:SetShown(two)
	if two then
		local text, c = subText(r)
		ns.Ink(row.sub, c)
		local long = longer(r) > 0
		if long ~= (row.long or false) then
			row.long = long
			whole(row.sub, long)
		end
		placeSub(row, row.sub)
		row.sub:SetText(text)
		far = math.max(far, x + math.min(subW(r), row.sub:GetStringWidth() / L.k))
	end
	return far
end
