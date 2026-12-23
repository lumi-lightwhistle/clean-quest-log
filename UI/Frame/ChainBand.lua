-- Clean Quest Log: the band the quest chain's header on the page (UI/Page/PageChain.lua) and the two halves of its panel's
-- strip over the map (UI/Drawer/Pane/DrawerHead.lua) are made of, so an open chain reads as one bar across both (round 49,
-- the user's picks "32", "36" and "58", 23 Dec 2026, docs/decisions/chain-panel.md): the game's Collections stone, on the page
-- with the step's own map or painting in it and a shade under the words, lit from its top, a bronze line at its foot. Under
-- the pointer all of it brightens, eased, less while pressed. Sizes: L.chainBand.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local A = ns.ChainArt
local Logic = ns.Logic
local U = ns.U

local BLACK = { 0, 0, 0 }

----------------------------------------
-- The light under the pointer
----------------------------------------
local bands = {}
local driver

-- How lit it is to be: under the pointer, less while pressed.
local function want(b)
	return b.over and (b.down and L.chainBand.press or 1) or 0
end

local function show(b)
	local B = L.chainBand
	if b.w then
		A.Light(b.s, B.top * b.lit * (1 + (b.bright - 1) * b.at))
		local c, k = C.chainLine, 1 + B.lineHot * b.at
		b.line:SetColorTexture(math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), 1)
	end
end

local function tick(self, el)
	local d, busy = el / L.chainBand.fade, false
	for _, b in ipairs(bands) do
		local to = want(b)
		if b.at ~= to then
			b.at = b.at < to and math.min(to, b.at + d) or math.max(to, b.at - d)
			busy = busy or b.at ~= to
			show(b)
		end
	end
	if not busy then
		self:SetScript("OnUpdate", nil)
	end
end

local guarded = ns.Guard("chain light", tick, function()
	for _, b in ipairs(bands) do
		b.at = want(b)
	end
end)

local function relight(b)
	if b.hot ~= (b.over or false) then
		b.hot = b.over or false
		if b.onHot then
			b.onHot(b.hot)
		end
	end
	driver = driver or CreateFrame("Frame")
	driver:SetScript("OnUpdate", guarded)
end

----------------------------------------
-- A band
----------------------------------------
-- The band over a button of ours, all of it: `bright` times as bright under the pointer; onHot(over): the light came or went.
function ns.ChainBand(on, bright, onHot)
	local b = { on = on, s = A.Sheet(on), bright = bright, onHot = onHot, at = 0, lit = 1, hot = false }
	bands[#bands + 1] = b
	b.line = on:CreateTexture(nil, "BACKGROUND", nil, 7)
	b.line:SetPoint("BOTTOMLEFT", on, "BOTTOMLEFT", 0, 0)
	b.line:SetPoint("BOTTOMRIGHT", on, "BOTTOMRIGHT", 0, 0)
	b.line:SetHeight(U(L.chainBand.line))
	on:HookScript("OnEnter", function()
		b.over = true
		relight(b)
	end)
	local function gone()
		if b.over or b.down then
			b.over, b.down = nil, nil
			relight(b)
		end
	end
	on:HookScript("OnLeave", gone)
	on:HookScript("OnHide", gone)
	on:HookScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then
			b.down = true
			relight(b)
		end
	end)
	on:HookScript("OnMouseUp", function()
		b.down = nil
		relight(b)
	end)
	return b
end

-- The step's picture from the left, and the shade under the words from `words` (units) and the bar on: what is under them goes
-- quiet.
local function picture(b, w, h, place, words)
	local P = L.chainBand.pic
	local come = { { P.come[1] * w, 0 }, { P.come[2] * w, P.half }, { P.come[3] * w, 1 }, { w, 1 } }
	local shown = false
	if place and place.pic then
		local Q = P.paint
		local x0, x1 = P.at - Q.w / 2, P.at + Q.w / 2
		local stops = Logic.FadeOut(Logic.FadeUnder(come, x0, x0 + Q.come, x1), x1 - Q.go, x1)
		A.Painting(b.s, place, { sub = -6, x = x0, w = Q.w, size = Q.w, h = h, dim = Q.dim, stops = stops,
			grey = Q.grey, over = true })
		shown = true
	elseif place then
		shown = A.Map(b.s, place, { sub = -7, w = w, h = h, size = P.size, at = P.at, dim = P.dim, stops = come, over = true,
			out = P.out })
	end
	if shown then
		local S = P.shade
		A.Across(b.s, { sub = -1, h = h, rgb = C.chainShade, stops = { { S.from * w, 0 }, { S.to * w, 1 }, { w, 1 } } })
		A.Across(b.s, { sub = 0, h = h, rgb = C.chainShade, strong = S.a,
			stops = { { words - S.before, 0 }, { words + S.after, 1 }, { w, 1 } } })
	end
end

-- Draws band b, w wide: stone: where on it its own starts (units); lit: how bright it is beside the stone; place (ns.ChainPlace)
-- and words (where they start): the header's.
function ns.DrawChainBand(b, w, stone, lit, place, words)
	local B, s = L.chainBand, b.s
	local h = B.h
	b.w, b.lit = w, lit
	A.Begin(s)
	A.Stone(s, -8, 0, w, h, stone, 1)
	if words then
		picture(b, w, h, place, words)
		local E = B.pic.ends
		A.Across(s, { sub = 1, h = h, rgb = BLACK, still = true, strong = E.a, stops = { { E.from * w, 0 }, { w, 1 } } })
	end
	A.Down(s, 2, 0, 0, w, h, BLACK, 0, B.foot) -- lit from its top
	A.Down(s, 3, 0, 0, w, B.inset.h, BLACK, B.inset.a, 0) -- and dark just inside it
	A.Done(s)
	show(b)
end
