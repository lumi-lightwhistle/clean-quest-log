-- Clean Quest Log: the band the quest chain's header on the page (UI/Page/PageChain.lua) and its panel's title over the
-- map (UI/Drawer/Pane/DrawerHead.lua) share, so an open chain reads as one bar across both (round 44 part 2, 22 Dec 2026,
-- docs/decisions/chain-panel.md): the ground (shut, or open: warmer), the bronze foot line, and one light under the
-- pointer, edge to edge over the foot line: pointing at either lights both, eased (L.chainBar.fade), dimmer while pressed.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U

----------------------------------------
-- The one light
----------------------------------------
local bands = {}
local at = 0 -- how lit both are (0 to 1)
local driver

-- How lit they are to be: under the pointer, less while pressed.
local function want()
	for _, b in ipairs(bands) do
		if b.over then
			return b.down and L.chainBar.press or 1
		end
	end
	return 0
end

local function show()
	for _, b in ipairs(bands) do
		b.light:SetAlpha(at)
		b.light:SetShown(at > 0)
	end
end

local function tick(self, el)
	local to, d = want(), el / L.chainBar.fade
	at = at < to and math.min(to, at + d) or math.max(to, at - d)
	show()
	if at == to then
		self:SetScript("OnUpdate", nil)
	end
end

local guarded = ns.Guard("chain light", tick, function()
	at = want()
	show()
end)

local function relight()
	local over = want() > 0
	for _, b in ipairs(bands) do
		if b.hot ~= over then
			b.hot = over
			if b.onHot then
				b.onHot(over)
			end
		end
	end
	driver = driver or CreateFrame("Frame")
	driver:SetScript("OnUpdate", guarded)
end

----------------------------------------
-- A band
----------------------------------------
local function ground(b)
	ns.SetGradient(b.ground, b.open and C.chainOpenTop or C.chainTop, b.open and C.chainOpenFoot or C.chainFoot)
end

-- The band over a button of ours, all of it (the header's shape: L.chainBar); onHot(over): the light came or went.
function ns.ChainBand(on, onHot)
	local B = L.chainBar
	local b = { onHot = onHot }
	bands[#bands + 1] = b
	b.ground = on:CreateTexture(nil, "BACKGROUND")
	b.ground:SetTexture("Interface\\Buttons\\WHITE8X8")
	b.ground:SetAllPoints(on)
	b.light = on:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.light:SetTexture("Interface\\Buttons\\WHITE8X8")
	b.light:SetPoint("TOPLEFT", on, "TOPLEFT", 0, 0)
	b.light:SetPoint("BOTTOMRIGHT", on, "BOTTOMRIGHT", 0, U(B.line))
	b.light:Hide()
	b.line = ns.PaintSolid(on:CreateTexture(nil, "BACKGROUND", nil, 2), C.chainLine)
	b.line:SetPoint("BOTTOMLEFT", on, "BOTTOMLEFT", 0, 0)
	b.line:SetPoint("BOTTOMRIGHT", on, "BOTTOMRIGHT", 0, 0)
	b.line:SetHeight(U(B.line))
	ns.Paint(function()
		local c = C.chainLit
		ground(b)
		ns.Gradient(b.light, "VERTICAL", c[1], c[2], c[3], B.lit[2], c[1], c[2], c[3], B.lit[1])
	end)
	on:HookScript("OnEnter", function()
		b.over = true
		relight()
	end)
	local function gone()
		b.over, b.down = nil, nil
		relight()
	end
	on:HookScript("OnLeave", gone)
	on:HookScript("OnHide", gone)
	on:HookScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then
			b.down = true
			relight()
		end
	end)
	on:HookScript("OnMouseUp", function()
		b.down = nil
		relight()
	end)
	return b
end

-- The band's ground as the chain is: open (one with the other half) or shut.
function ns.OpenChainBand(b, open)
	open = open and true or false
	if b.open ~= open then
		b.open = open
		ground(b)
	end
end
