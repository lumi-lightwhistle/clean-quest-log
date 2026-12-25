-- Clean Quest Log: the strip over the chain's panel (round 49, the user's pick "58" on "D", 23 Dec 2026,
-- docs/decisions/chain-panel.md): Quest chain | Rewards, two even halves of one band with the page's chain header
-- (UI/Frame/ChainBand.lua), which shuts the chain. The view shown is S.panel.view ("steps" or "rewards", not saved; another
-- quest starts on the steps).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local K = ns.DrawerKit

local U = ns.U

----------------------------------------
-- The view
----------------------------------------
function K.OnRewards()
	return ns.S.panel.view == "rewards"
end

-- Shows a view; the picked step is let go (it stands on the page while the steps show).
function ns.SetChainView(view)
	if ns.S.panel.view == view then
		return
	end
	ns.S.panel.view = view
	ns.DropStep()
	ns.Redraw({ chain = true })
end

----------------------------------------
-- The two halves
----------------------------------------
local TABS = { { "steps", "Quest chain" }, { "rewards", "Rewards" } }

local function look(b)
	local c = (b.on or b.band.hot) and C.chainTabOn or C.chainTab
	b.label:SetTextColor(c[1], c[2], c[3])
end

local function makeTab(row, view, text)
	local T = L.chainTabs
	local b = CreateFrame("Button", nil, row)
	b.view = view
	b.label = ns.Text(b, T.font, C.chainTab)
	b.label:SetText(text)
	b.label:SetPoint("CENTER", b, "TOP", 0, -U(L.chainBand.mid + L.head.ink * T.font))
	b.band = ns.ChainBand(b, T.hot, function()
		look(b)
	end)
	b:SetScript("OnClick", function(self)
		ns.SetChainView(self.view)
	end)
	return b
end

function K.BuildHead(body)
	local row = CreateFrame("Frame", nil, body)
	F.chainTabs = row
	row.tabs = {}
	for i, t in ipairs(TABS) do
		row.tabs[i] = makeTab(row, t[1], t[2])
	end
	row.line = ns.PaintSolid(row.tabs[2]:CreateTexture(nil, "BORDER"), C.chainLine) -- between the two
	ns.LevelNew(row)
	ns.Paint(function()
		row.key = nil -- another look: drawn again
	end)
end

function K.PlaceTabs()
	local T, row, W = L.chainTabs, F.chainTabs, L.wing.w
	ns.Place(row, F.drawerBody, 0, 0, W, T.h)
	for i, b in ipairs(row.tabs) do
		ns.Place(b, row, (i - 1) * W / 2, 0, W / 2, T.h)
	end
	ns.Place(row.line, row, W / 2, 0, T.div, T.h - L.chainBand.line)
end

function K.RenderTabs()
	local T, row, W = L.chainTabs, F.chainTabs, L.wing.w
	local view = K.OnRewards() and "rewards" or "steps"
	local key = table.concat({ view, W, L.k }, "|")
	if row.key == key then
		return
	end
	row.key = nil
	for i, b in ipairs(row.tabs) do
		b.on = b.view == view
		ns.DrawChainBand(b.band, W / 2, { T.ground[1] + (i - 1) * W / 2, T.ground[2] }, b.on and T.on or T.off)
		look(b)
	end
	row.key = key
end
