-- Clean Quest Log: the finished steps in one line (round 49, the user's pick "64 From above", 23 Dec 2026,
-- docs/decisions/chain-panel.md): a chain longer than the map is high opens with the places behind you folded into "9 steps
-- done", under the strip, the chain's line coming down out of it. A click on it slides them down from above over the rest,
-- another one back up; it stays there while the steps scroll under it. Shut each time the chain opens (ns.JumpChain). One pill
-- for everyone of your party on a folded step. Which steps fold: ChainRender.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local A = ns.ChainArt
local K = ns.DrawerKit

local U = ns.U
local BLACK = { 0, 0, 0 }
local SHUT = math.pi / 2 -- the arrow's art points down; a quarter turn: right

local fold = { open = false } -- run: it is opening or shutting ({ t, open, from, to (the steps' scroll) })
F.chainFold = fold

----------------------------------------
-- Its line
----------------------------------------
local function look()
	local row, V = fold.row, L.chainFold
	local k = row.over and L.chainRow.lit or 1
	local c = K.Lit(C.rowTitle.done, k)
	row.label:SetTextColor(c[1], c[2], c[3])
	c = K.Lit(C.placeName.done, row.over and L.chainFold.lit or 1)
	row.where:SetTextColor(c[1], c[2], c[3])
	row.light:SetColorTexture(C.rowLight[1], C.rowLight[2], C.rowLight[3], V.hot)
	row.light:SetShown(row.over or false)
end

local function turned(open)
	fold.row.arrow:SetRotation(open and 0 or SHUT)
	fold.row.shade:SetRotation(open and 0 or SHUT)
end

local function setOver(on)
	fold.row.over = on
	look()
end

local function pill(row)
	local p = ns.PartyPill(row)
	row.pill = p
	p:SetScript("OnEnter", function(self)
		setOver(true)
		ns.PartyTip(self, "On these steps", self.party)
	end)
	p:SetScript("OnLeave", function()
		setOver(false)
		GameTooltip_Hide()
	end)
	p:SetScript("OnClick", function()
		ns.TurnChainFold()
	end)
	ns.LevelNew(p)
end

function K.BuildFold(body)
	local V = L.chainFold
	local row = CreateFrame("Button", nil, body)
	fold.row = row
	row.base = ns.Solid(row, "BACKGROUND", 0, 0, 0, V.base, -8)
	row.base:SetAllPoints(row)
	row.light = row:CreateTexture(nil, "BACKGROUND", nil, -7)
	row.light:SetAllPoints(row)
	row.sheet = A.Sheet(row)
	for i, key in ipairs({ "shade", "arrow" }) do
		local t = row:CreateTexture(nil, "ARTWORK", nil, i - 1)
		ns.Media(t, "FoldArrow")
		t:SetSize(U(V.size), U(V.size))
		t:SetPoint("CENTER", row, "TOPLEFT", U(V.arrow), -U(V.mid + V.low) - (i == 1 and U(L.softBox.shade) or 0))
		row[key] = t
	end
	row.shade:SetVertexColor(0, 0, 0, L.softBox.shadeA)
	ns.PaintVertex(row.arrow, C.foldChain)
	row.label = ns.Text(row, V.font, C.rowTitle.done)
	row.label:SetPoint("LEFT", row, "TOPLEFT", U(V.x), -U(V.mid + L.head.ink * V.font))
	row.where = ns.Text(row, V.font, C.placeName.done)
	row.where:SetJustifyH("RIGHT")
	local slot = CreateFrame("Frame", nil, row) -- the chain's line, cut off at this one's foot: it goes on in the steps
	slot:SetAllPoints(row)
	slot:SetClipsChildren(true)
	row.groove = ns.Groove(slot, "ARTWORK", 0, true)
	row:SetScript("OnEnter", function()
		setOver(true)
	end)
	row:SetScript("OnLeave", function()
		setOver(false)
	end)
	row:SetScript("OnClick", function()
		ns.TurnChainFold()
	end)
	row.raise = 9 -- over the steps' soft ends
	ns.LevelNew(row)
	row:Hide()
	ns.Paint(function()
		fold.key = nil
	end)
end

-- Whether there is one: fp, or nil.
function K.SetFold(fp)
	fold.on = fp ~= nil
	fold.open = fold.open and fold.on
end

function K.FoldOpen()
	return fold.open
end

-- How high it is over the steps: 0 with nothing folded.
function K.FoldH()
	return fold.on and not K.OnRewards() and L.chainFold.h or 0
end

-- fp: { n (steps), names (their places), party ({ who, size } on them, or nil) }, or nil: no finished steps to fold.
function K.RenderFold(fp)
	local V, row, w = L.chainFold, fold.row, L.wing.w
	row:SetShown(K.FoldH() > 0)
	if K.FoldH() == 0 then
		return
	end
	local open = fold.open
	ns.Place(row, F.drawerBody, 0, L.chainTabs.h, w, V.h)
	row.label:SetText(fp.n == 1 and "1 step done" or fp.n .. " steps done")
	turned(open)
	local pt = not open and fp.party or nil
	if pt and not row.pill then
		pill(row)
	end
	local right = w - V.r
	if row.pill then
		row.pill:SetShown(pt ~= nil)
		row.pill.party = pt
		if pt then
			ns.SetPartyPill(row.pill, #pt.who)
			right = w - L.chainRow.r - ns.PartyPillW()
			row.pill:SetPoint("LEFT", row, "TOPLEFT", U(right), -U(V.mid))
			right = right - V.clear
		end
	end
	row.where:SetShown(not open)
	row.where:SetPoint("RIGHT", row, "TOPLEFT", U(right), -U(V.mid + L.head.ink * V.font))
	K.Fit(row.where, #fp.names == 1 and fp.names[1] or "in " .. #fp.names .. " places",
		right - V.x - K.Width(row.label) - V.clear)
	look()
	local key = w .. "|" .. L.k
	if fold.key ~= key then
		fold.key = key
		local s, N, B = row.sheet, L.chainLine, L.chainPlace.line
		A.Begin(s)
		A.Line(s, 3, V.h - B.h, B.h, C.chainLine, { { 0, B.from }, { 0.25 * w, V.line * B.share }, { w, V.line } })
		A.Done(s)
		ns.PlaceGroove(row.groove, N.from, V.h + L.groove.art, N.x, N.rise)
		ns.GrooveStep(row.groove, 1, N.from, V.h + L.groove.art, C.chainDone, 1, nil, N.rise)
		ns.GrooveSteps(row.groove, 1)
	end
end

-- The ground behind the finished steps slid out, `h` high (0: none): darker, shaded at both ends, a line under it.
function K.DrawFoldGround(h)
	local V, w = L.chainFold, L.wing.w
	local s = fold.sheet or A.Sheet(F.drawerContent)
	fold.sheet = s
	local key = h > 0 and table.concat({ h, w, L.k }, "|") or "none"
	if s.key == key then
		return
	end
	s.key = key
	A.Begin(s)
	if h > 0 then
		A.Across(s, { sub = -8, h = h, rgb = BLACK, still = true, strong = V.drawer, stops = { { 0, 1 }, { w, 1 } } })
		A.Down(s, -7, 0, 0, w, V.shade.top, BLACK, V.shade.a, 0)
		A.Down(s, -7, 0, h - V.shade.foot, w, V.shade.foot, BLACK, 0, V.shade.b)
		local B = L.chainPlace.line
		A.Line(s, -6, h - B.h, B.h, C.chainLine, { { 0, B.from }, { 0.25 * w, V.line * B.share }, { w, V.line } })
	end
	A.Done(s)
end

----------------------------------------
-- Opening and shutting it
----------------------------------------
-- Shut at once, not drawn (the chain opens; another quest).
function K.ShutFold()
	fold.open, fold.run = false, nil
end

-- Its slide over, before the steps are drawn: as they are to be.
function K.EndFold()
	local run = fold.run
	if run then
		fold.run, fold.open = nil, run.open
		ns.S.drawerOff = run.open and run.to or 0
	end
end

-- The steps slid `off` past the view's top, the panel as high as what of them is under it.
local function slide(off)
	ns.PlaceMapChain(F.chainNeed - off)
	K.StepsView.place(off)
end

local function settle()
	K.EndFold()
	ns.RenderTray()
end

local function step(self, el)
	local run = fold.run
	if run and fold.row:IsVisible() then
		run.t = math.min(1, run.t + el / L.chainFold.time)
		slide(run.from + (run.to - run.from) * (1 - (1 - run.t) ^ 3)) -- eased out
		if run.t < 1 then
			return
		end
	end
	self:SetScript("OnUpdate", nil)
	if run then
		settle()
	end
end

local guarded = ns.Guard("chain fold", step, settle)

-- The click: the finished steps slid down from above (laid out over the rest, out of sight), or back up.
function ns.TurnChainFold()
	K.EndFold()
	ns.StopGlide("chain")
	local open, off = not fold.open, K.StepsView.off()
	fold.open = true -- laid out open for the way there and back
	ns.RenderTray()
	local high = F.chainPlan.high -- the finished steps' height
	if not open and off >= high then -- scrolled past them already: nothing to slide
		fold.open, ns.S.drawerOff = false, off - high
		ns.RenderTray()
		return
	end
	fold.run = { t = 0, open = open, from = open and high or off, to = open and 0 or high }
	turned(open)
	slide(fold.run.from)
	fold.driver = fold.driver or CreateFrame("Frame")
	fold.driver:SetScript("OnUpdate", guarded)
end
