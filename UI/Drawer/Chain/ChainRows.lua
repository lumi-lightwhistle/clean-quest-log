-- Clean Quest Log: the chain's rows (round 44 part 2, the approved picture, docs/decisions/chain-panel.md): a bead, the
-- step's "[lvl] Title" and, under a step not done yet, what to do. Your step stands on a warm band, up to two lines of it
-- shown; the step on the page (S.pick) is outlined; a row under the pointer lights up. A click shows the step on the page
-- (ns.PickStep). Settings: which rows have the second line and what it says, the XP number, the beads' look.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit

local U = ns.U
local min, max = math.min, math.max

----------------------------------------
-- The bands behind the rows: your step's, the picked one's, the one under the pointer (one of each, on the content)
----------------------------------------
-- A band's shade: from colour c at a0 to d at a1.
local function shade(c, a0, d, a1)
	return function(s)
		return c[1] + (d[1] - c[1]) * s, c[2] + (d[2] - c[2]) * s, c[3] + (d[3] - c[3]) * s, a0 + (a1 - a0) * s
	end
end

function K.BuildBands(content)
	F.chainBands = {}
	for i, key in ipairs({ "mine", "pick", "hot" }) do
		local b = { fill = ns.Round(content, "BACKGROUND", 2 * i - 1) }
		if key ~= "hot" then
			b.edge = ns.Round(content, "BACKGROUND", 2 * i, "BadgePillEdge")
		end
		F.chainBands[key] = b
	end
end

function K.HideBand(key)
	local b = F.chainBands[key]
	ns.HideRound(b.fill)
	ns.HideRound(b.edge)
	b.row = nil
end

-- The band's edge as the pointer is on its row or not.
local function edgeBand(key, hot)
	local b, a = F.chainBands[key], L.chainRow.a
	if key == "mine" then
		local c = hot and C.bandHot or C.bandEdge
		local v = hot and a.mine[4] or a.mine[3]
		ns.ShadeRound(b.edge, shade(c, v, c, v))
	elseif key == "pick" then
		local v = hot and a.mine[4] or a.pick[2]
		ns.ShadeRound(b.edge, shade(C.pickEdge, v, C.pickEdge, v))
	end
end

-- Lays band `key` behind a row at x, y (the content's units), w x h.
function K.PlaceBand(key, row, x, y, w, h)
	local b, R = F.chainBands[key], L.chainRow
	local a = R.a
	b.row = row
	ns.PlaceRound(b.fill, nil, x, y, w, h, R.round)
	if key == "mine" then
		ns.ShadeRound(b.fill, shade(C.bandTop, a.mine[1], C.bandFoot, a.mine[2]))
	else
		local c, v = key == "pick" and C.pickBand or C.rowBand, key == "pick" and a.pick[1] or a.hot
		ns.ShadeRound(b.fill, shade(c, v, c, v))
	end
	if b.edge then
		ns.PlaceRound(b.edge, nil, x, y, w, h, R.round)
		edgeBand(key, row.over)
	end
end

----------------------------------------
-- A row under the pointer
----------------------------------------
local function titleColour(row)
	local r = row.data
	if r.state == "done" then
		return row.over and C.rowHot.done or C.rowTitle.done
	elseif r.state == "current" then
		return C.rowTitle.current
	elseif row.over then
		return C.rowHot.ahead
	end
	return row.picked and C.pickTitle or C.rowTitle.ahead
end

local function lookRow(row)
	local c = titleColour(row)
	row.title:SetTextColor(c[1], c[2], c[3])
	if row.data.state == "current" then
		edgeBand("mine", row.over)
		return
	end
	local at = row.at
	if row.over then
		K.PlaceBand("hot", row, at[1], at[2], at[3], at[4])
	elseif F.chainBands.hot.row == row then
		K.HideBand("hot")
	end
	if row.picked then
		edgeBand("pick", row.over)
	end
end

local function rowEnter(row)
	row.over = true
	lookRow(row)
end

local function rowLeave(row)
	row.over = nil
	lookRow(row)
end

local function rowClick(row)
	ns.PickStep(row.index)
end

----------------------------------------
-- The party on a step: Clean Quest Tracker's icon and count, the names under the pointer
----------------------------------------
local function partyTip(hit)
	local pt, d = hit.party, C.trayLabel
	GameTooltip:SetOwner(hit, "ANCHOR_RIGHT")
	GameTooltip:AddLine("On this step", C.gold[1], C.gold[2], C.gold[3])
	for _, m in ipairs(pt.who) do
		local cc = m.file and RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.file]
		GameTooltip:AddDoubleLine(m.name, m.class or "", cc and cc.r or 1, cc and cc.g or 1, cc and cc.b or 1, d[1], d[2],
			d[3])
	end
	GameTooltip:AddLine(#pt.who >= pt.size and "The whole party" or (#pt.who .. " of " .. pt.size .. " in your party"),
		d[1], d[2], d[3])
	GameTooltip:Show()
end

-- Made the first time a row has someone on it: most never do. It lies over the row, whose light and click it keeps.
local function makeParty(row)
	local P = L.chainRow.party
	row.party = ns.Text(row, P.font, C.party)
	row.party:SetJustifyH("RIGHT")
	row.partyIcon = row:CreateTexture(nil, "ARTWORK")
	ns.Media(row.partyIcon, K.PARTY_ICON)
	ns.PaintVertex(row.partyIcon, C.party) -- one colour whatever the count (decisions/party.md)
	local hit = CreateFrame("Button", nil, row)
	row.partyHit = hit
	hit:SetScript("OnEnter", function(self)
		rowEnter(row)
		partyTip(self)
	end)
	hit:SetScript("OnLeave", function()
		rowLeave(row)
		GameTooltip_Hide()
	end)
	hit:SetScript("OnClick", function()
		rowClick(row)
	end)
	ns.LevelNew(hit)
end

-- The count on the title's line (its middle at `mid`), ending at `right` in the row; returns the room it takes.
local function fillParty(row, pt, right, mid)
	if not pt and not row.party then
		return 0
	end
	if not row.party then
		makeParty(row)
	end
	row.party:SetShown(pt ~= nil)
	row.partyIcon:SetShown(pt ~= nil)
	row.partyHit:SetShown(pt ~= nil)
	if not pt then
		return 0
	end
	local P = L.chainRow.party
	row.party:SetText(tostring(#pt.who))
	row.party:ClearAllPoints()
	row.party:SetPoint("RIGHT", row, "TOPLEFT", U(right), -U(mid + L.head.ink * P.font))
	local w = row.party:GetStringWidth() / L.k
	ns.Place(row.partyIcon, row, right - w - P.gap - P.icon, mid - P.icon / 2, P.icon, P.icon)
	local room = w + P.gap + P.icon
	row.partyHit.party = pt
	ns.Place(row.partyHit, row, right - room - P.pad, mid - P.icon / 2 - P.pad, room + 2 * P.pad, P.icon + 2 * P.pad)
	return room
end

----------------------------------------
-- The second line, and the height it needs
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

-- How many lines `text` takes in w (at most R.sub.lines): laid out in a string nobody sees; kept, as every draw asks.
local measured, measuredFor = {}, nil
local function lines(text, w)
	local S = L.chainRow.sub
	local key = w .. "/" .. L.k
	if measuredFor ~= key then
		measured, measuredFor = {}, key
	end
	local n = measured[text]
	if n then
		return n
	end
	local fs = F.chainMeasure
	fs:SetWidth(U(w))
	fs:SetText(text)
	local lh = fs.GetLineHeight and fs:GetLineHeight() or 0
	n = max(lh > 0 and math.floor(fs:GetStringHeight() / lh + 0.5) or 1, fs:GetNumLines(), 1)
	n = min(S.lines, n)
	measured[text] = n
	return n
end

function K.BuildMeasure(content)
	local S = L.chainRow.sub
	local fs = ns.Text(content, S.font) -- no colour: another look's would bring its alpha back
	F.chainMeasure = fs
	fs:SetWordWrap(true)
	fs:SetMaxLines(S.lines)
	fs:SetPoint("TOPLEFT")
	fs:SetAlpha(0)
end

-- Row r's title: its font and line, by its kind (every step still to come is one kind: the user, 22 Dec 2026).
local function kind(r)
	local E = L.chainRow.each
	return E[r.state] or E.ahead
end

-- How far down a row its title's middle is, and its bead's.
function K.RowMid(r)
	local R = L.chainRow
	return (r.state == "current" and R.mine or R.pad).top + kind(r).lh / 2
end

-- Row r's height at width w, and its second line's lines (0: none).
function K.RowH(r, picked, w)
	local R = L.chainRow
	local mine = r.state == "current"
	local pad = mine and R.mine or R.pad
	local n = 0
	if twoLines(r, picked) then
		n = (mine or picked) and lines(subText(r), w - R.x - R.r) or 1
	end
	return pad.top + kind(r).lh + n * R.sub.lh + (n > 0 and pad.sub or pad.foot), n
end

----------------------------------------
-- Making and filling a row
----------------------------------------
function K.MakeRow(parent)
	local R = L.chainRow
	local row = CreateFrame("Button", nil, parent)
	row:RegisterForClicks("LeftButtonUp")
	row.bead = row:CreateTexture(nil, "ARTWORK")
	row.num = ns.Text(row, L.chainBeads.num.font, C.beadDigit.ahead, nil, "OVERLAY", false)
	row.num:SetJustifyH("CENTER")
	row.title = ns.Text(row, R.each.ahead.font, C.rowTitle.ahead)
	row.xp = ns.Text(row, R.xp.font, C.xpWhite)
	row.xp:SetJustifyH("RIGHT")
	row.xpIcon = row:CreateTexture(nil, "ARTWORK")
	row.xpIcon:SetTexture(K.XP_ICON)
	row.sub = ns.Text(row, R.sub.font, C.rowSub)
	row.sub:SetWordWrap(true)
	row.sub:SetJustifyV("TOP")
	row.sub:SetSpacing(U(R.sub.lh - R.sub.font))
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", rowLeave)
	row:SetScript("OnHide", rowLeave)
	row:SetScript("OnClick", rowClick)
	ns.LevelNew(row)
	return row
end

-- What stands at the right of the title, from its edge in: the XP (its setting; none on a done step), the party before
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

-- Fills row r (index i of the chain) and places it at x, y in the content, w x h; n: its second line's lines; picked: it
-- stands on the page; pt: the party on it ({ who, size }) or nil.
function K.FillRow(row, r, i, x, y, w, h, n, picked, pt)
	local R = L.chainRow
	local E = kind(r)
	local mine = r.state == "current"
	row.index, row.data, row.picked, row.at = i, r, picked, { x, y, w, h }
	ns.Place(row, F.drawerContent, x, y, w, h)
	local top = (mine and R.mine or R.pad).top
	local mid = K.RowMid(r)
	-- a numbered bead shows the step's number ("Step 3 of 10"; quests on one step share it), else the row's
	K.SetBead(row.bead, row.num, r.state, r.step and r.step < 999 and r.step or i, row, R.cx, mid)
	local room = fillRight(row, r, w, mid, pt)
	ns.SetFontSize(row.title, E.font)
	row.title:SetPoint("LEFT", row, "TOPLEFT", U(R.x), -U(mid + L.head.ink * E.font))
	K.Fit(row.title, Logic.StepTitle(r), w - R.x - R.r - room)
	row.sub:SetShown(n > 0)
	if n > 0 then
		local text, ready = subText(r)
		local c = ready and C.done or mine and C.rowSubMine or picked and C.rowSubPick
			or r.state == "done" and C.rowSubDone or C.rowSub
		row.sub:SetTextColor(c[1], c[2], c[3])
		row.sub:SetMaxLines(n)
		row.sub:SetPoint("TOPLEFT", row, "TOPLEFT", U(R.x), -U(top + E.lh + (R.sub.lh - R.sub.font) / 2))
		row.sub:SetWidth(U(w - R.x - R.r))
		row.sub:SetText(text)
	end
	if mine then
		K.PlaceBand("mine", row, x, y, w, h)
	elseif picked then
		K.PlaceBand("pick", row, x, y, w, h)
	end
	lookRow(row)
	row:Show()
end
