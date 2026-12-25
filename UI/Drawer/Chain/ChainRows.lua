-- Clean Quest Log: the chain's rows (round 49, the approved pictures, 23 Dec 2026, docs/decisions/chain-panel.md): a step's
-- "[60] Name", edge to edge, yours with what to do under it, from the level on (round 73),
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

----------------------------------------
-- A row's light and its words
----------------------------------------
local STATE = { done = "done", current = "current" } -- anything else is ahead
local function stateOf(r)
	return STATE[r.state] or "ahead"
end

-- "[60] Name" in the quest's own colours (Core/QuestColors.lua; the user, 25 Dec 2026: "everywhere there are quest names"), a finished step's
-- darker, a later one's a little, the level quieter; both brighter under the pointer and on the step shown on the page: yours paler.
local function words(row)
	local R, r, k = L.chainRow, row.data, (row.over or row.picked) and L.chainRow.lit or 1
	local s = stateOf(r)
	local dim, deep = R.dim[s] or 1, R.level
	local r1, g1, b1, no = ns.QuestInk(s == "current" and ns.M and ns.M.byId[r.id] or r)
	local name, level = { r1 * dim, g1 * dim, b1 * dim }, { no[1] * dim * deep, no[2] * dim * deep, no[3] * dim * deep }
	local c = s == "current" and Logic.Between(name, C.white, k - 1) or K.Lit(name, k)
	ns.Ink(row.title, c)
	return Logic.StepTitle(r, K.Code(K.Lit(level, k)))
end

local function lookRow(row)
	local R, c = L.chainRow, C.rowLight
	row.title:SetText(words(row))
	row.light:SetShown(row.over or row.picked or false)
	row.light:SetColorTexture(c[1], c[2], c[3], row.picked and R.pick or R.hot)
	for _, t in ipairs(row.edges) do
		t:SetShown(row.picked)
	end
end

-- Every row on show in the colours worn now.
function ns.InkChain()
	for _, row in ipairs(F.chainRows) do
		if row.data and row:IsVisible() then
			lookRow(row)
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
		if row.data then -- (none: folded away)
			lookRow(row)
		end
	end
end

local function rowClick(row)
	if not ns.LinkClick(row.data.id, true) then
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
		ns.PartyTip(self, "On this step", self.party)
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
-- True when row r has the second line (the setting chainRows).
local function twoLines(r, picked)
	local m = ns.Setting("chainRows")
	return r.state == "current" or picked or m == "all" or (m == "open" and r.state ~= "done")
end

-- Row r's second line: what to do, else where; your step ready to turn in: that.
local function subText(r)
	local q = r.state == "current" and ns.M and ns.M.byId[r.id]
	if q and q.ready then
		return "Ready to turn in", true
	end
	return Logic.ShortObjective(r.obj) or Logic.StepWhere(r)
end

-- Row r's height, and whether it has the second line.
function K.RowH(r, picked)
	local R, two = L.chainRow, twoLines(r, picked)
	return R.h + (two and R.sub.more + R.sub.lh or 0), two
end

----------------------------------------
-- Making and filling a row
----------------------------------------
local function makeSub(row)
	local fs = ns.Text(row, L.chainRow.sub.font, C.rowSub)
	fs:SetMaxLines(1) -- a line break in the text starts no second one
	fs:SetJustifyV("TOP")
	return fs
end

local function placeSub(row, fs, w)
	local R, S = L.chainRow, L.chainRow.sub
	fs:SetPoint("TOPLEFT", row, "TOPLEFT", U(R.x), -U(R.mid + S.y + (L.head.ink - 0.5) * S.font))
	fs:SetWidth(U(w))
end

-- What row's second line said, over the new one while it goes (ChainBlend.lua): q { words, _, r, g, b }.
function K.OldLine(row, q)
	row.was = row.was or makeSub(row)
	placeSub(row, row.was, L.wing.w - L.chainRow.x - L.chainRow.r)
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

-- Fills row r (index i of the chain) and places it at y in the content, w x h; two: with its second line; picked: it stands
-- on the page; pt: the party on it ({ who, size }) or nil. Returns where its words end.
function K.FillRow(row, r, i, y, w, h, two, picked, pt)
	local R = L.chainRow
	local mid = R.mid
	row.index, row.data, row.picked = i, r, picked
	ns.Place(row, F.drawerContent, 0, y, w, h)
	local room = fillParty(row, pt, w - R.r, mid) -- the party at the right of the name
	room = room > 0 and room + R.clear or 0
	row.title:SetPoint("LEFT", row, "TOPLEFT", U(R.x), -U(mid + L.head.ink * R.font))
	local far = R.x + K.Fit(row.title, words(row), w - R.x - R.r - room)
	far = room > 0 and w - R.r or far
	row.sub:SetShown(two)
	if two then
		local text, ready = subText(r)
		local c = ready and C.done or r.state == "current" and C.rowSub or r.state == "done" and C.placeName.done or C.rowTitle.ahead
		ns.Ink(row.sub, c)
		local most = w - R.x - R.r
		placeSub(row, row.sub, most)
		row.sub:SetText(text)
		far = math.max(far, R.x + math.min(most, row.sub:GetStringWidth() / L.k))
	end
	lookRow(row)
	row:Show()
	return far
end
