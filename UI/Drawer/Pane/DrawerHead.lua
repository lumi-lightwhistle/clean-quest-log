-- Clean Quest Log: the top of the chain's panel (round 44 part 2, docs/decisions/chain-panel.md): its title, "Quest chain"
-- with its steps' levels, one band with the page's chain header (UI/Frame/ChainBand.lua; a click on either shuts the
-- chain), and under it Steps | Rewards. The view shown is S.chainView ("steps" or "rewards", not saved; another quest
-- starts on Steps).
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
	return ns.S.chainView == "rewards"
end

-- Shows a view; the picked step is let go (it stands on the page while the steps show).
function ns.SetChainView(view)
	if (ns.S.chainView or "steps") == view then
		return
	end
	ns.S.chainView = view
	ns.DropStep()
	ns.RenderDrawer()
end

----------------------------------------
-- The title
----------------------------------------
local function subTip(self)
	ns.Tip(self, "Quest chain", { { key = ns.MapChainPlace() == "tab" and "Back to the quest" or
		"Hide the chain over the map", dim = true } })
end

local function buildSub(body)
	local B = L.wing.sub
	local sub = CreateFrame("Button", nil, body)
	F.chainSub = sub
	sub:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0)
	sub:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, 0)
	sub:SetHeight(U(B.h))
	sub.band = ns.ChainBand(sub)
	ns.OpenChainBand(sub.band, true)
	local mid = -U(B.h / 2)
	sub.label = ns.Text(sub, B.font, C.chainTitle)
	sub.label:SetText("Quest chain")
	sub.label:SetPoint("LEFT", sub, "TOPLEFT", U(B.padL), mid - U(L.head.ink * B.font))
	sub.levels = ns.Text(sub, B.sec, C.chainWord)
	sub.levels:SetJustifyH("RIGHT")
	sub.levels:SetPoint("RIGHT", sub, "TOPRIGHT", -U(B.padR), mid - U(L.head.ink * B.sec))
	sub:SetScript("OnClick", function()
		GameTooltip_Hide()
		ns.HideChain()
	end)
	sub:HookScript("OnEnter", subTip)
	sub:HookScript("OnLeave", GameTooltip_Hide)
	ns.LevelNew(sub)
end

-- "Level 54-60", or "Level 54" when every step is of one; nothing when none is known.
function K.RenderTitle(chain)
	local lv = ns.Logic.ChainLevels(chain)
	F.chainSub.levels:SetText(lv and "Level " .. (lv[1] == lv[2] and lv[1] or lv[1] .. "\226\128\147" .. lv[2]) or "")
end

----------------------------------------
-- Steps | Rewards
----------------------------------------
local TABS = { { "steps", "Steps" }, { "rewards", "Rewards" } }

local function look(b)
	local c = b.on and C.chainTabOn or (b.over and C.white or C.chainTab)
	b.label:SetTextColor(c[1], c[2], c[3])
	b.line:SetShown(b.on and true or false)
end

local function makeTab(row, view, text)
	local T = L.chainTabs
	local b = CreateFrame("Button", nil, row)
	b.view = view
	b.label = ns.Text(b, T.font, C.chainTab)
	b.label:SetText(text)
	b.line = ns.PaintSolid(b:CreateTexture(nil, "ARTWORK", nil, 1), C.chainTabOn)
	b:SetScript("OnClick", function(self)
		ns.SetChainView(self.view)
	end)
	b:SetScript("OnEnter", function(self)
		self.over = true
		look(self)
	end)
	b:SetScript("OnLeave", function(self)
		self.over = nil
		look(self)
	end)
	ns.Paint(function()
		look(b)
	end)
	return b
end

function K.BuildHead(body)
	buildSub(body)
	local row = CreateFrame("Frame", nil, body)
	F.chainTabs = row
	row.rule = K.MakeLine(row, C.chainRule)
	row.tabs = {}
	for i, t in ipairs(TABS) do
		row.tabs[i] = makeTab(row, t[1], t[2])
	end
	ns.LevelNew(row)
end

-- The row under the title: a tab's button is its whole cell, from the title to the rule and to the middle of the gap (the
-- first out to the panel's edge), its gold line its label's and `pad` each side.
function K.PlaceTabs()
	local T, row, W = L.chainTabs, F.chainTabs, L.wing.w
	local top = L.wing.sub.h
	ns.Place(row, F.drawerBody, 0, top, W, T.h)
	local x, from = T.x, 0
	for _, b in ipairs(row.tabs) do
		local w = K.Width(b.label) + 2 * T.pad
		local to = x + w + T.gap / 2
		ns.Place(b, row, from, 0, to - from, T.h)
		b.label:SetPoint("LEFT", b, "TOPLEFT", U(x + T.pad - from), -U(T.mid + L.head.ink * T.font))
		ns.Place(b.line, b, x - from, T.h - T.up - T.under, w, T.under)
		x, from = x + w + T.gap, to
	end
	local R = T.rule
	K.SetLine(row.rule, row, T.x, T.h - R.h, W - T.x - R.r, R.h, 0, R.a, R.fade)
end

function K.RenderTabs()
	local view = K.OnRewards() and "rewards" or "steps"
	for _, b in ipairs(F.chainTabs.tabs) do
		b.on = b.view == view
		look(b)
	end
end
