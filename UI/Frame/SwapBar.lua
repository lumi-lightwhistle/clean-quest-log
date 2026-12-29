-- Clean Quest Log: the rest of the quest page's Back bar (UI/Frame/Swap.lua makes the button and its "or [mouse]" hint;
-- the user's picks, 17 Dec 2026, docs/decisions/chain.md): the Auto-open chains tick box at the row's right end, and
-- the first-time help tip under the hint's mouse ("Right-click the quest page to close it.", once per account: its x
-- or a right-click on the quest's side puts it away for good; Back alone doesn't, so it shows again on the next page).
-- Both are the Back button's children, so they show and hide with it. The switch itself: UI/Drawer/Pane/MapChain.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local U = ns.U

-- Blizzard's help tip close.
local ART = { close = "common-icon-yellowx", closeDown = "common-icon-yellowx-down" }
local TIP = "Right-click the quest page to close it."
local WHITE = { 1, 1, 1 }

----------------------------------------
-- The Auto-open chains tick box
----------------------------------------
-- Checked while the switch is on; the label gold while on, white under the pointer, else the header's label colour.
local function look(a)
	local on = ns.Setting("autoChain")
	local key = (on and "on" or "off") .. (a.hot and "+" or "")
	if a.key == key then
		return
	end
	a.key = nil
	a.check:SetShown(on)
	a.checkShade:SetShown(on)
	a.box.glow:SetShown(a.hot or false)
	a.box.hot:SetShown(a.hot or false)
	local c = a.hot and WHITE or (on and C.gold or C.headLabel)
	ns.Ink(a.label, c)
	a.key = key
end

local function autoTip(self)
	ns.Tip(self, "Auto-open chains", { { key = "Every quest you open that has a chain shows it, until you turn this off",
		dim = true } })
end

local function buildAuto(b)
	local a = CreateFrame("Button", nil, b)
	F.swapAuto = a
	-- the list's own soft tick box (round 60, the user's pick "12"), alight with the pointer anywhere on the row: its hover's
	-- pieces out of the HIGHLIGHT layer, which would wait for the box itself
	local w = L.quest.box.w
	a.box = CreateFrame("Frame", nil, a)
	a.box:SetSize(U(w), U(w))
	a.box:SetPoint("LEFT", a, "LEFT", 0, 0)
	a.check, a.checkShade = ns.SoftBox(a.box, w)
	a.box.glow:SetDrawLayer("ARTWORK", -1)
	a.box.hot:SetDrawLayer("ARTWORK", 4)
	a.label = ns.Text(a, L.buttons.font, C.headLabel)
	a.label:SetText("Auto-open chains")
	a.label:SetPoint("LEFT", a.box, "RIGHT", U(L.mm.swap.auto.gap), -U(L.mm.swap.drop))
	a:SetScript("OnClick", function()
		local on = not ns.Setting("autoChain")
		ns.TickSound(on)
		ns.KeepSettings({ autoChain = on })
	end)
	a:SetScript("OnEnter", function(self)
		self.hot = true
		look(self)
		autoTip(self)
	end)
	a:SetScript("OnLeave", function(self)
		self.hot = nil
		look(self)
		GameTooltip_Hide()
	end)
	ns.ArmRightBack(a) -- on the quest's side: a right-click goes Back, as anywhere there
	a:SetShown(ns.Questie.Loaded()) -- no chains without it
	ns.Paint(function()
		a.key = nil
		look(a)
	end)
end

----------------------------------------
-- The first-time help tip: Blizzard's HelpTip look (GlowBoxTemplate, its arrow and its yellow x), made only for a
-- player who hasn't seen it, and only where the client has the template
----------------------------------------
-- The arrow points up at the mouse: GlowBoxArrowTemplate's down art turned over (Blizzard_HelpPlate.xml's
-- HelpPlateArrowUp and its glow's texcoords, top and bottom swapped; the glow reaching past the tip), as HelpTip does
-- for a tip below its target.
local function turnArrow(arrow)
	if arrow.Arrow then
		arrow.Arrow:SetTexCoord(0.78515625, 0.9921875, 0.58789063, 0.546875)
		arrow.Arrow:ClearAllPoints()
		arrow.Arrow:SetPoint("BOTTOM", arrow, "BOTTOM", 0, 0)
	end
	if arrow.Glow then
		arrow.Glow:SetTexCoord(0.40625, 0.66015625, 0.828125, 0.7734375)
		arrow.Glow:ClearAllPoints()
		arrow.Glow:SetPoint("BOTTOM", arrow, "BOTTOM", 0, 0)
	end
end

-- T: `close`, `closeIn`: the x's size and how far in it is.
local function buildClose(tip, T, shut)
	local x = CreateFrame("Button", nil, tip)
	x:SetSize(U(T.close), U(T.close))
	x:SetPoint("TOPRIGHT", tip, "TOPRIGHT", -U(T.closeIn), -U(T.closeIn))
	local up, down = x:CreateTexture(nil, "ARTWORK"), x:CreateTexture(nil, "ARTWORK")
	ns.Atlas(up, ART.close, "Interface\\Buttons\\UI-StopButton")
	ns.Atlas(down, ART.closeDown, "Interface\\Buttons\\UI-StopButton")
	up:SetAllPoints(x)
	down:SetAllPoints(x)
	x:SetNormalTexture(up)
	x:SetPushedTexture(down)
	x:SetScript("OnClick", function()
		ns.TickSound(true)
		shut()
	end)
	tip.close = x
end

-- A help tip on `on`: its .arrow, `drop` under the middle of `target`, its .text and its .close (shut()). nil: a client without the template.
function ns.HelpTip(on, target, T, shut)
	local ok, tip = pcall(CreateFrame, "Frame", nil, on, "GlowBoxTemplate")
	local ok2, arrow = false, nil
	if ok and tip then
		ok2, arrow = pcall(CreateFrame, "Frame", nil, tip, "GlowBoxArrowTemplate")
	end
	if not (ok2 and arrow and arrow.Arrow and arrow.Glow) then -- a missing template makes a bare frame, no error
		if ok and tip then
			tip:Hide()
		end
		return nil
	end
	tip:EnableMouse(true)
	tip.text = tip:CreateFontString(nil, "OVERLAY", "GameFontHighlightLeft")
	tip.text:SetJustifyH("LEFT")
	arrow:SetSize(U(T.arrowW), U(T.arrowH))
	arrow:SetPoint("TOP", target, "BOTTOM", 0, -U(T.drop))
	turnArrow(arrow)
	tip.arrow = arrow
	buildClose(tip, T, shut)
	return tip
end

local function buildTip(b)
	if ns.TipRightBackSeen() or not F.swapMouse then
		return
	end
	local T = L.mm.swap.tip
	local tip = ns.HelpTip(b, F.swapMouse, T, ns.LearnRightBack)
	if not tip then
		return
	end
	F.swapTip = tip
	tip.raise = 30 -- over the page below the header (its scroll and blocks sit a few levels deep)
	tip.text:SetWordWrap(true)
	tip.text:SetWidth(U(T.text))
	tip.text:SetText(TIP)
	tip.text:SetPoint("LEFT", tip, "LEFT", U(T.textX), U(1))
	tip:SetSize(U(T.w), U(T.pad) + tip.text:GetStringHeight())
	ns.ArmRightBack(tip) -- a right-click on it goes Back (and puts it away), as anywhere on the quest's side
end

-- The help tip put away for good (its x, or a right-click on the quest's side, UI/Frame/Swap.lua).
function ns.LearnRightBack()
	if not ns.TipRightBackSeen() and ns.db then
		ns.SaveTipRightBack()
	end
	if F.swapTip then
		F.swapTip:Hide()
	end
end

----------------------------------------
-- Building, placing, drawing
----------------------------------------
-- Once, with the Back button (UI/Frame/Swap.lua), before its levels are set.
function ns.BuildSwapBar(b)
	buildAuto(b)
	buildTip(b)
end

-- The tick box's look (the switch flipped here or in Options, or reset).
function ns.RenderSwapBar()
	if F.swapAuto then
		look(F.swapAuto)
	end
end

-- Where the page's view comes in: the tick box and its label right-aligned on the fold button's right edge, on the
-- Back button's centre line; the tip under the mouse, its box kept inside the panel.
function ns.PlaceSwapBar()
	local a = F.swapAuto
	if not a then
		return
	end
	local A, W, H, LH = L.mm.swap.auto, L.mm.swap.back, L.head, L.listHead
	local size, left = ns.ListHeadFold()
	local w = L.quest.box.w + A.gap + a.label:GetStringWidth() / L.k
	a.at = LH.x + left + size - w
	ns.Place(a, ns.frame, a.at, H.y + (H.cap - W.h) / 2, w, W.h)
	look(a)
	local tip = F.swapTip
	if not tip then
		return
	end
	local T, Hn = L.mm.swap.tip, L.mm.swap.hint
	local mouseX = LH.tabX + W.w + Hn.gap + F.swapOr:GetStringWidth() / L.k + Hn.word + Hn.glyph / 2
	local boxL = mouseX - T.w / 2
	local dx = math.max(0, LH.x + T.inset - boxL)
	dx = math.min(dx, LH.x + LH.w - T.inset - T.w - boxL)
	tip:ClearAllPoints()
	tip:SetPoint("TOP", tip.arrow, "BOTTOM", U(dx), U(T.overlap))
	tip:SetShown(not ns.TipRightBackSeen())
end

-- The Back button and the tick box x units over (Swap's motion, UI/Frame/SwapGlide.lua); the rest hangs on them.
function ns.ShiftSwapBar(x)
	if F.swapBack then
		ns.Move(F.swapBack, L.listHead.tabX + x)
		ns.Move(F.swapAuto, F.swapAuto.at + x)
	end
end
