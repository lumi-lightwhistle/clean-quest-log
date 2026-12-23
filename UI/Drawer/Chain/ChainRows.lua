-- Clean Quest Log: the chain's rows (round 49, the approved pictures, 23 Dec 2026, docs/decisions/chain-panel.md): a step's
-- "[60] Name", edge to edge, yours in the gold of its piece of the line with what to do under its name, on one line, cut short
-- (round 59: the page has it whole); the step on the page (S.pick) is lit between two thin lines; a row under the pointer
-- lights up. A click shows the step on the page (ns.PickStep). Settings: which rows have the second line and what it says, the
-- XP number. The line down them: ChainBar.lua.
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

-- "[60] Name", the level quieter; both brighter under the pointer and on the step shown on the page: yours, a gold as bright
-- as it goes, paler.
local function words(row)
	local r, k = row.data, (row.over or row.picked) and L.chainRow.lit or 1
	local s = stateOf(r)
	local c = s == "current" and Logic.Between(C.rowTitle[s], C.white, k - 1) or K.Lit(C.rowTitle[s], k)
	row.title:SetTextColor(c[1], c[2], c[3])
	return Logic.StepTitle(r, K.Code(K.Lit(C.rowLevel[s], k)))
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
-- True when row r has the second line (a setting, ns.ChainRows).
local function twoLines(r, picked)
	local m = ns.ChainRows()
	return r.state == "current" or picked or m == "all" or (m == "open" and r.state ~= "done")
end

-- Row r's second line: what to do or where (ns.ChainLine); your step ready to turn in: that.
local function subText(r)
	local q = r.state == "current" and ns.M and ns.M.byId[r.id]
	if q and q.ready then
		return "Ready to turn in", true
	end
	return Logic.StepLine(r, ns.ChainLine())
end

-- How far in row r's second line stands: under its name, past the "[60] ". Laid out as the names are, in a string nobody sees;
-- kept, as every draw asks.
local levels, levelsFor = {}, nil
local function subIn(r)
	if levelsFor ~= L.k then
		levels, levelsFor = {}, L.k
	end
	local n = levels[r.level or 0]
	if not n then
		local fs = F.chainMeasureLevel
		fs:SetText(Logic.StepTitle({ level = r.level, title = "A" }))
		n = fs:GetStringWidth()
		fs:SetText("A") -- (a space at a string's end has no width)
		n = (n - fs:GetStringWidth()) / L.k
		levels[r.level or 0] = n
	end
	return L.chainRow.x + n
end

function K.BuildMeasure(content)
	local level = ns.Text(content, L.chainRow.font) -- no colour: another look's would bring its alpha back
	F.chainMeasureLevel = level
	level:SetPoint("TOPLEFT")
	level:SetAlpha(0)
end

-- Row r's height, and whether it has the second line.
function K.RowH(r, picked)
	local R, two = L.chainRow, twoLines(r, picked)
	return R.h + (two and R.sub.more + R.sub.lh or 0), two
end

----------------------------------------
-- Making and filling a row
----------------------------------------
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
	row.xp = ns.Text(row, R.xp.font, C.xpWhite)
	row.xp:SetJustifyH("RIGHT")
	row.xpIcon = row:CreateTexture(nil, "ARTWORK")
	row.xpIcon:SetTexture(K.XP_ICON)
	row.sub = ns.Text(row, R.sub.font, C.rowSub)
	row.sub:SetMaxLines(1) -- a line break in the text starts no second one
	row.sub:SetJustifyV("TOP")
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", rowLeave)
	row:SetScript("OnHide", rowLeave)
	row:SetScript("OnClick", rowClick)
	ns.LevelNew(row)
	return row
end

-- What stands at the right of the name, from its edge in: the XP (its setting; none on a done step), the party before
-- it. Returns the room both take.
local function fillRight(row, r, w, mid, pt)
	local R = L.chainRow
	local X = R.xp
	local on, room = ns.ChainXP() and r.state ~= "done" and r.xp ~= nil, 0
	row.xp:SetShown(on)
	row.xpIcon:SetShown(on)
	if on then
		row.xp:SetText(Logic.Fmt(r.xp))
		row.xp:SetPoint("RIGHT", row, "TOPLEFT", U(w - R.r), -U(mid + L.head.ink * X.font))
		local tw = row.xp:GetStringWidth() / L.k
		ns.Place(row.xpIcon, row, w - R.r - tw - X.gap - X.icon, mid - X.icon / 2, X.icon, X.icon)
		room = tw + X.gap + X.icon + R.clear
	end
	local p = fillParty(row, pt, w - R.r - room, mid)
	return room + (p > 0 and p + R.clear or 0)
end

-- Fills row r (index i of the chain) and places it at y in the content, w x h; two: with its second line; picked: it stands
-- on the page; pt: the party on it ({ who, size }) or nil. Returns where its words end.
function K.FillRow(row, r, i, y, w, h, two, picked, pt)
	local R = L.chainRow
	local mid = R.mid
	row.index, row.data, row.picked = i, r, picked
	ns.Place(row, F.drawerContent, 0, y, w, h)
	local room = fillRight(row, r, w, mid, pt)
	row.title:SetPoint("LEFT", row, "TOPLEFT", U(R.x), -U(mid + L.head.ink * R.font))
	local far = R.x + K.Fit(row.title, words(row), w - R.x - R.r - room)
	far = room > 0 and w - R.r or far
	row.sub:SetShown(two)
	if two then
		local S = R.sub
		local text, ready = subText(r)
		local c = ready and C.done or r.state == "current" and C.rowSub or r.state == "done" and C.placeName.done or C.rowTitle.ahead
		row.sub:SetTextColor(c[1], c[2], c[3])
		local x = subIn(r)
		row.sub:SetPoint("TOPLEFT", row, "TOPLEFT", U(x), -U(mid + S.y + (L.head.ink - 0.5) * S.font))
		row.sub:SetWidth(U(w - x - R.r))
		row.sub:SetText(text)
		far = math.max(far, x + math.min(w - x - R.r, row.sub:GetStringWidth() / L.k))
	end
	lookRow(row)
	row:Show()
	return far
end
