-- Clean Quest Log: the map-icons question over the docked map (the user's plan and its prototype, 17 Dec 2026,
-- docs/decisions/app.md "Map icons: the first-open question"; the logic, App/MapChoice.lua). The map box dimmed, "How
-- should quests show on your map?" and two picture cards (UI/Map/MapAskArt.lua) at the first log open with Questie:
-- Questie only (recommended) and Blizzard only, with "Not now". A card picks; "Use <pick>" saves it (changed later in
-- Settings > Map, which has both sets together too). Over the docked map and the chain drawer (the window's strata): a frame
-- of UIParent's one strata higher at the window's scale (a child of the window never draws above the window's strata:
-- docs/agents/quirks/map.md), taking the map's clicks and wheel while it shows, shut with the window.
local _, ns = ...
local L, C = ns.Layout, ns.C
local U = ns.U
local F = ns.F

local CARDS = {
	{ kind = "questie", name = "Questie only", desc = "Every objective, from Questie", warn = "Questie's icons on: all characters" },
	{ kind = "bz", name = "Blizzard only", desc = "The game's own pins and areas", warn = "Questie's icons off: all characters",
		hot = true },
}
local HELP = "Questie shows every objective; the game marks only some quests."

local ask

----------------------------------------
-- Building (once, on first use)
----------------------------------------
local function rim(card)
	local P = L.mm.ask
	local on = ask.sel == card.kind
	local c = on and C.gold or (card.over and C.askRimHot or C.askRim)
	local w = U(on and P.rimOn or P.rim)
	card.rim:SetColorTexture(c[1], c[2], c[3], 1)
	card.rim:ClearAllPoints()
	card.rim:SetPoint("TOPLEFT", card.art, "TOPLEFT", -w, w)
	card.rim:SetPoint("BOTTOMRIGHT", card.art, "BOTTOMRIGHT", w, -w)
end

local function pick(kind)
	ask.sel = kind
	for _, card in ipairs(ask.cards) do
		rim(card)
		if card.kind == kind then
			ask.use.label:SetText("Use " .. card.name:GetText())
		end
	end
end

local function makeCard(i)
	local P = L.mm.ask
	local card = CreateFrame("Button", nil, ask.col)
	card.rim = card:CreateTexture(nil, "BACKGROUND")
	card.art = CreateFrame("Frame", nil, card)
	card.art:SetPoint("TOP")
	card.art:SetClipsChildren(true)
	ns.MapAskArt.MakeRing(card)
	card.name = ns.Text(card, P.name, C.gold)
	card.name:SetPoint("TOP", card.art, "BOTTOM", 0, -U(P.line + P.rimOn))
	card.desc = ns.Text(card, P.desc, C.askDesc)
	card.desc:SetPoint("TOP", card.name, "BOTTOM", 0, -U(P.line))
	card.warn = ns.Text(card, P.desc, C.askDesc)
	card.warn:SetPoint("TOP", card.desc, "BOTTOM", 0, -U(P.line))
	for _, fs in ipairs({ card.name, card.desc, card.warn }) do
		fs:SetJustifyH("CENTER")
	end
	-- Recommended, on the first card's top edge (over its picture)
	if i == 1 then
		local tag = CreateFrame("Frame", nil, card)
		tag:SetFrameLevel(card.art:GetFrameLevel() + 5)
		tag:SetPoint("CENTER", card.art, "TOP", 0, 0)
		tag:SetHeight(U(P.tagH))
		local fill = tag:CreateTexture(nil, "BACKGROUND")
		fill:SetAllPoints()
		ns.PaintSolid(fill, C.gold)
		tag.text = ns.Text(tag, P.tag, C.askTag, nil, nil, false)
		tag.text:SetPoint("CENTER")
		tag.text:SetText("Recommended")
		tag:SetWidth(tag.text:GetStringWidth() + U(2 * P.tagPad))
		card.tag = tag
	end
	card:SetScript("OnClick", function(self)
		pick(self.kind)
	end)
	ns.Press(card, rim)
	return card
end

local function build()
	local P = L.mm.ask
	ask = CreateFrame("Frame", nil, UIParent)
	F.mapAsk = ask
	ask:SetFrameStrata("HIGH")
	ask:EnableMouse(true)
	ask:EnableMouseWheel(true)
	ask:SetScript("OnMouseWheel", function() end)
	local dim = ask:CreateTexture(nil, "BACKGROUND")
	dim:SetAllPoints()
	local d = C.askDim
	dim:SetColorTexture(d[1], d[2], d[3], d[4])
	ask.col = CreateFrame("Frame", nil, ask)
	ask.title = ns.Text(ask.col, P.title, C.gold)
	ask.title:SetPoint("TOP")
	ask.title:SetText("How should quests show on your map?")
	ask.help = ns.Text(ask.col, P.help, C.askHelp)
	ask.help:SetPoint("TOP", ask.title, "BOTTOM", 0, -U(P.gap / 2))
	ask.help:SetText(HELP)
	ask.cards = {}
	for i in ipairs(CARDS) do
		ask.cards[i] = makeCard(i)
	end
	ask.use = ns.RedButton(ask.col, P.btnW, P.btnH, "", P.btnFont)
	ask.use:SetScript("OnClick", function()
		local kind = ask.sel
		ask:Hide()
		ns.MapIcons.Pick(kind)
	end)
	local later = CreateFrame("Button", nil, ask.col)
	later.label = ns.Text(later, P.btnFont, C.askLater)
	later.label:SetPoint("CENTER")
	later.label:SetText("Not now")
	later:SetHeight(U(P.btnH))
	later:SetScript("OnClick", function()
		ask:Hide()
	end)
	later:SetScript("OnEnter", function(self)
		ns.Ink(self.label, C.white)
	end)
	later:SetScript("OnLeave", function(self)
		local c = C.askLater
		ns.Ink(self.label, c)
	end)
	ask.later = later
	later.padSkip, ask.use.padSkip = true, true -- B and A
	ns.Paint(function()
		for _, card in ipairs(ask.cards) do
			rim(card)
		end
	end)
	ask:Hide()
end

----------------------------------------
-- Showing: the cards, laid out in a column centred on the map box
----------------------------------------
local function layout()
	local P = L.mm.ask
	local S = P.card
	local textH = P.rimOn + P.line + P.name + 2 * (P.line + P.desc)
	local cardH = S.h + textH
	local rowW = #CARDS * S.w + (#CARDS - 1) * P.cardGap
	local top = P.title + P.gap / 2 + P.help + P.gap + P.tagUp
	local h = top + cardH + P.gap + P.btnH
	ask.col:SetSize(U(rowW), U(h))
	ask.col:ClearAllPoints()
	ask.col:SetPoint("CENTER", ask, "CENTER", 0, 0)
	for i, card in ipairs(ask.cards) do
		local c = CARDS[i]
		card.kind = c.kind
		card:SetSize(U(S.w), U(cardH))
		card:ClearAllPoints()
		card:SetPoint("TOPLEFT", ask.col, "TOPLEFT", U((i - 1) * (S.w + P.cardGap)), -U(top))
		card.art:SetSize(U(S.w), U(S.h))
		card.name:SetText(c.name)
		card.desc:SetText(c.desc)
		card.warn:SetText(c.warn)
		local w = c.hot and C.askWarn or C.askDesc
		ns.Ink(card.warn, w)
		for _, fs in ipairs({ card.name, card.desc, card.warn }) do
			fs:SetWidth(U(S.w))
		end
	end
	ask.use:ClearAllPoints()
	ask.use:SetPoint("BOTTOMRIGHT", ask.col, "BOTTOM", -U(P.btnGap / 2), 0)
	ask.later:ClearAllPoints()
	ask.later:SetPoint("BOTTOMLEFT", ask.col, "BOTTOM", U(P.btnGap / 2), 0)
	ask.later:SetWidth(ask.later.label:GetStringWidth() + U(2 * P.btnGap))
end

-- Shows the question, Questie only picked.
function ns.ShowMapAsk()
	if not (ns.frame and ns.frame:IsShown()) then
		return false
	end
	if not ask then
		build()
	end
	ask:SetScale(ns.frame:GetScale())
	ns.PlaceBox(ask, ns.frame, L.mmBox.map)
	layout()
	for _, card in ipairs(ask.cards) do
		ns.MapAskArt.Draw(card, card.kind)
	end
	pick("questie")
	ask:Show()
	for _, card in ipairs(ask.cards) do
		ns.MapAskArt.Ring(card)
	end
	return true
end

-- Shut with the window (App/MapChoice.lua's hook): the next open asks afresh.
function ns.HideMapAsk()
	if ask then
		ask:Hide()
	end
end

-- The card that is picked.
function ns.MapAskCard()
	for _, card in ipairs(ask.cards) do
		if card.kind == ask.sel then
			return card
		end
	end
end

-- True while the question shows.
function ns.MapAskShown()
	return ask ~= nil and ask:IsShown()
end
