-- Clean Quest Log: the quest chain's header at the top of the page (round 44 part 2, the approved picture, 22 Dec 2026,
-- docs/decisions/chain-panel.md): the link icon, "Step 3 of 10", the progress bar (a notch between two steps, the
-- finished ones green) and an arrow. The whole bar shows or hides the chain over the map; open, it is one band with the
-- panel's title (UI/Frame/ChainBand.lua). It stands under the header's own foot line, over the page's scroll area, which
-- starts under it (F.pageBar). With a chain step on the page (UI/Page/PageStep.lua) it says that step, outlined on the bar. A quest with
-- no chain has none; nor have the Quest | Chain tabs (they say the same).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local K = ns.PageKit

local U = ns.U
local B = L.chainBar

----------------------------------------
-- Building
----------------------------------------
-- A step's fill: its colour, lit from the top, shaded at the foot (Core/Layout/Drawer.lua: gloss, foot).
local MID = 0.48 -- where the light ends and the shade starts
local function gloss(c)
	return function(share)
		local G, v = B.bar, nil
		if share < MID then
			v = G.gloss * (1 - share / MID)
			return c[1] + (1 - c[1]) * v, c[2] + (1 - c[2]) * v, c[3] + (1 - c[3]) * v, 1
		end
		v = 1 - G.foot * (share - MID) / (1 - MID)
		return c[1] * v, c[2] * v, c[3] * v, 1
	end
end

-- The steps to come: a faint light ground with a shade inside its top.
local function empty(share)
	local c, a = C.chainEmpty, B.bar.empty
	local k = B.bar.inset * math.max(0, 1 - 4 * share)
	local all = k + a * (1 - k)
	local v = a * (1 - k) / all
	return c[1] * v, c[2] * v, c[3] * v, all
end

-- The arrow's turn, 0 (shut, pointing at the map) to 1 (open): eased out over B.arrow.turn s.
local function turned(b)
	b.arrow:SetRotation(math.pi * b.turn)
end

local function turnTick(b, el)
	local r = b.run
	r.t = math.min(1, r.t + el / B.arrow.turn)
	b.turn = r.from + (r.to - r.from) * (1 - (1 - r.t) ^ 4)
	turned(b)
	if r.t >= 1 then
		b.run = nil
		b:SetScript("OnUpdate", nil)
	end
end

local function turnEnd(b)
	b.turn, b.run = b.run and b.run.to or b.turn, nil
	turned(b)
	b:SetScript("OnUpdate", nil)
end
local guardedTurn = ns.Guard("chain arrow", turnTick, turnEnd)

local function tip(b)
	ns.Tip(b, "Quest chain", { { key = (b.open and "Hide" or "Show") .. " the chain over the map", dim = true } })
end

function K.BuildBar(pane)
	local b = CreateFrame("Button", nil, pane)
	F.chainBar = b
	b.raise = 6 -- over the page's text and its pinned rewards, under the press's wash (ns.SetTreeLevel)
	b:SetFrameLevel(pane:GetFrameLevel() + b.raise)
	b.band = ns.ChainBand(b, function(hot)
		local c = hot and C.chainInk or C.chainWord
		b.arrow:SetVertexColor(c[1], c[2], c[3])
	end)
	b.cast = b:CreateTexture(nil, "BACKGROUND") -- its shade on the page under it
	b.cast:SetTexture("Interface\\Buttons\\WHITE8X8")
	b.cast:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, 0)
	b.cast:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, 0)
	b.cast:SetHeight(U(B.cast.h))
	local s = C.rwPlateCast
	ns.Gradient(b.cast, "VERTICAL", s[1], s[2], s[3], 0, s[1], s[2], s[3], B.cast.a)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	ns.Media(b.icon, "ChainLink")
	ns.PaintGold(b.icon)
	b.word = ns.Text(b, B.word.font, C.chainWord)
	b.track = ns.Round(b, "BORDER", 0)
	b.past, b.now = ns.Round(b, "ARTWORK", 0), ns.Round(b, "ARTWORK", 0)
	b.notches, b.pick = {}, {}
	for i = 1, 4 do -- top, foot, left, right
		b.pick[i] = ns.PaintSolid(b:CreateTexture(nil, "OVERLAY"), C.chainPick)
	end
	b.arrow = b:CreateTexture(nil, "ARTWORK")
	ns.Media(b.arrow, "Chevron")
	b.turn = 0
	ns.Paint(function() -- another look: the bar is drawn again (its fills' shades, the figure in the words)
		b.key = nil
		local c = b.band.hot and C.chainInk or C.chainWord
		b.arrow:SetVertexColor(c[1], c[2], c[3])
	end)
	b:SetScript("OnClick", function(self)
		if ns.MapChainOpen() then
			ns.HideChain()
		else
			ns.ShowChain()
		end
		if self.band.over then
			tip(self)
		end
	end)
	b:HookScript("OnEnter", tip)
	b:HookScript("OnLeave", GameTooltip_Hide)
	b:HookScript("OnHide", turnEnd) -- nothing moves unseen
	ns.ArmRightBack(b) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
	b:Hide()
end

----------------------------------------
-- Drawing
----------------------------------------
-- The bar w wide from x: the steps behind you in the chain list's green; yours, gold until it is handed in; the rest; a
-- notch between two; the step on the page (shown) outlined.
local function drawSteps(b, x, w, n, cur, shown)
	local G = B.bar
	local mid = B.h / 2
	local y, px = mid - G.h / 2, ns.XPPixel()
	local function at(i) -- where step i ends, on a whole screen pixel
		return x + math.floor(w * i / n / px + 0.5) * px
	end
	ns.PlaceRound(b.track, b, x, y, w, G.h, G.round)
	ns.ShadeRound(b.track, empty)
	local past = cur - 1
	if past > 0 then
		ns.PlaceRound(b.past, b, x, y, at(past) - x, G.h, G.round, false, past < n)
		ns.ShadeRound(b.past, gloss(C.chainDone))
	else
		ns.HideRound(b.past)
	end
	ns.PlaceRound(b.now, b, at(cur - 1), y, at(cur) - at(cur - 1), G.h, G.round, cur > 1, cur < n)
	ns.ShadeRound(b.now, gloss(C.chainYou))
	local cut = w / n >= G.least and n - 1 or 0 -- too many steps for notches: none
	local nw = w / n >= G.wide and 2 * px or px
	for i = 1, math.max(cut, #b.notches) do
		local t = b.notches[i]
		if i <= cut then
			if not t then
				t = ns.PaintSolid(b:CreateTexture(nil, "ARTWORK", nil, 1), C.chainNotch, G.notch)
				b.notches[i] = t
			end
			ns.Place(t, b, at(i) - nw, y, nw, G.h)
		end
		if t then
			t:SetShown(i <= cut)
		end
	end
	for _, t in ipairs(b.pick) do
		t:SetShown(shown ~= nil)
	end
	if shown then
		local x0, x1, p = at(shown - 1), at(shown), G.pick
		ns.Place(b.pick[1], b, x0, y, x1 - x0, p)
		ns.Place(b.pick[2], b, x0, y + G.h - p, x1 - x0, p)
		ns.Place(b.pick[3], b, x0, y + p, p, G.h - 2 * p)
		ns.Place(b.pick[4], b, x1 - p, y + p, p, G.h - 2 * p)
	end
end

-- The header for the chain, as it is now: each part set only when what it shows changed (every drawer render calls it).
local function draw(b, chain)
	local S, W = ns.S, L.page.w
	local r = ns.StepOnPage()
	local shown = r and r.step <= chain.total and r.step or nil -- a step outside the count (a loop's): none
	local key = table.concat({ chain.current, chain.total, tostring(shown), W, L.k, ns.XPPixel() }, "|")
	ns.Place(b, F.page, 0, 0, W, B.h)
	if b.key ~= key then
		b.key = key
		local mid = B.h / 2
		ns.Place(b.icon, b, B.icon.x, mid - B.icon.size / 2, B.icon.size, B.icon.size)
		b.word:SetPoint("LEFT", b, "TOPLEFT", U(B.word.x), -U(mid + L.head.ink * B.word.font))
		b.word:SetText(("Step |cff%s%d|r of %d"):format(K.Hex(C.chainInk), shown or chain.current, chain.total))
		local x = B.word.x + b.word:GetStringWidth() / L.k + B.bar.gap
		drawSteps(b, x, math.max(B.bar.min, W - B.bar.r - x), chain.total, chain.current, shown)
		ns.Place(b.arrow, b, W - B.arrow.r - B.arrow.size / 2, mid - B.arrow.size / 2, B.arrow.size, B.arrow.size)
	end
	local open = ns.MapChainOpen()
	ns.OpenChainBand(b.band, open)
	local to = open and 1 or 0
	if b.open ~= open and b.sel == S.sel and b:IsVisible() then
		b.run = { t = 0, from = b.turn, to = to }
		b:SetScript("OnUpdate", guardedTurn)
	elseif not (b.run and b.run.to == to and b.sel == S.sel) then
		b.run, b.turn = nil, to
		turnEnd(b)
	end
	b.open, b.sel = open, S.sel
end

-- The header for the selected quest and the room it takes at the page's top (F.pageBar, units; 0: none).
function K.PlaceBar()
	local b = F.chainBar
	local chain = ns.MapChainPlace() ~= "tab" and ns.SelectedChain() or nil
	F.pageBar = chain and B.h or 0
	if chain then
		draw(b, chain)
	end
	b:SetShown(chain ~= nil)
end

-- The page after a drawer render (ns.SyncDrawer): the chain shown or hidden, a step picked or let go anywhere: another
-- step (or your quest again) drawn on it; else the header alone.
function ns.SyncChainPage()
	if not F.pageContent then
		return
	end
	local r = ns.StepOnPage()
	if (r and r.id) ~= F.pageStep then
		ns.RenderPage(true, "step")
		ns.RenderButtons()
	elseif (F.pageBar or 0) > 0 then
		K.PlaceBar()
	end
end
