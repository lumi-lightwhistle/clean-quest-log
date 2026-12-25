-- Clean Quest Log: Edit mode's card over the map (round 68, 24 Dec 2026, docs/decisions/edit-mode.md): it says the mode is on
-- ("Click any part"), shows the list, a quest or a chain to click in, and opens All colours. Drawn as the list's header is.
local _, ns = ...
local L, C = ns.Layout, ns.C
local A = ns.HeadBox
local E, K = ns.Edit, ns.Opt
local S = L.edit.card
local P = K.P

local card

----------------------------------------
-- Its parts: words in a well, the one that is on lit
----------------------------------------
local function look(b)
	local c = b.on and C.hereName or b.over and C.headHover or C.headLabel
	b.label:SetTextColor(c[1], c[2], c[3])
	b:SetAlpha(b.why and C.optA.dim or 1)
	A.PaintVeil(b)
end

local function part(on, text, click)
	local b = CreateFrame("Button", nil, on)
	b.raise = 2 -- over what lights it
	b.label = ns.Text(b, S.font, C.headLabel)
	b.label:SetText(text)
	ns.Press(b, look, function(self)
		if self.why then
			ns.Tip(self, text, { { key = self.why, dim = true } })
		end
	end)
	b:SetScript("OnClick", function(self)
		if not self.why then
			click()
		end
	end)
	return b
end

local function well(w)
	local f = CreateFrame("Frame", nil, card)
	A.Field(f)
	f.lit = A.Lit(f)
	f.w = w
	return f
end

local VIEWS = { { "list", "Quest list" }, { "page", "Quest page" }, { "steps", "Quest chain" } }

function E.BuildCard(parent)
	card = CreateFrame("Frame", nil, parent)
	card.raise = 30
	card:EnableMouse(true)
	K.Ground(card, 14)
	card.words = ns.Text(card, S.title, C.hereName)
	card.words:SetText("Click any part")
	local segs = well()
	card.segs, card.parts = segs, {}
	for i, v in ipairs(VIEWS) do
		local b = part(segs, v[2], function()
			E.Show(v[1])
		end)
		b.view = v[1]
		card.parts[i] = b
	end
	local all = well()
	card.all = all
	all.part = part(all, "All colours", function()
		E.OpenAll()
	end)
	all.chips = {}
	for i, h in ipairs(S.colors) do
		all.chips[i] = K.Solid(all.part, "ARTWORK", ns.Logic.HexRGB(h))
	end
	ns.Paint(function()
		for _, b in ipairs(card.parts) do
			look(b)
		end
		look(all.part)
	end)
	E.card = card
end

----------------------------------------
-- Laying it out (pixels), and what is on
----------------------------------------
local function width(b)
	return b.label:GetStringWidth() / P(1)
end

-- How wide it is; its words are the player's font's, so it is measured each time it is placed.
function E.LayCard()
	local top = (S.h - S.seg) / 2
	ns.Anchor(card.words, "LEFT", card, "TOPLEFT", P(S.pad), -P(S.h / 2) - ns.U(L.head.ink * S.title))
	local x = S.pad + card.words:GetStringWidth() / P(1) + S.first
	local from = x
	for _, b in ipairs(card.parts) do
		local w = math.ceil(width(b)) + 2 * S.segPad
		K.Put(b, card, x, top, w, S.seg)
		ns.Anchor(b.label, "CENTER", b, "CENTER", 0, -ns.U(L.head.ink * S.font))
		x = x + w
	end
	K.Put(card.segs, card, from, top, x - from, S.seg)
	x = x + S.gap
	local all, at = card.all, S.segPad
	for i, t in ipairs(all.chips) do
		K.Put(t, all.part, at, (S.seg - S.chip) / 2, S.chip, S.chip)
		at = at + S.chip + (i < #all.chips and S.chipGap or S.chipPad)
	end
	ns.Anchor(all.part.label, "LEFT", all.part, "LEFT", P(at), -ns.U(L.head.ink * S.font))
	local w = at + math.ceil(width(all.part)) + S.segPad
	K.Put(all, card, x, top, w, S.seg)
	K.Put(all.part, card, x, top, w, S.seg)
	card.lit = all.lit
	all.lit:SetAllPoints(all)
	return x + w + S.right
end

-- view: the one shown; all: All colours is open; why: what a chain needs that isn't there (nil: nothing).
function E.PaintCard(view, all, why)
	card.parts[3].why = why
	card.segs.lit:SetShown(false)
	for _, b in ipairs(card.parts) do
		b.on = b.view == view
		if b.on then
			card.segs.lit:SetAllPoints(b)
			card.segs.lit:SetShown(true)
		end
		look(b)
	end
	card.all.part.on = all
	card.all.lit:SetShown(all)
	look(card.all.part)
end
