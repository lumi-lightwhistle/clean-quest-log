-- Clean Quest Log: the map-icons question over the docked map (the user's plan and its prototype, 17 Dec 2026,
-- docs/decisions/app.md "Map icons: the first-open question"; the logic, App/MapChoice.lua). The map box dimmed, "How
-- should quests show on your map?" and picture cards (UI/Frame/MapAskArt.lua): at the first log open with Questie,
-- two (Questie only, recommended; Blizzard only), with "Not now"; from Options > Map's "Choose again", three (Both
-- too), with "Cancel". A card picks; "Use <pick>" saves it. Over the docked map and the chain drawer (the window's
-- strata): a frame of UIParent's one strata higher at the window's scale (a child of the window never draws above the
-- window's strata: docs/agents/quirks.md), taking the map's clicks and wheel while it shows, shut with the window.
local _, ns = ...
local L, C = ns.Layout, ns.C
local U = ns.U
local F = ns.F

local CARDS = {
	questie = { name = "Questie only", desc = "Every objective, from Questie", warn = "Questie's icons on: all characters" },
	bz = { name = "Blizzard only", desc = "The game's own pins and areas", warn = "Questie's icons off: all characters",
		hot = true },
	both = { name = "Both", desc = "Both sets; pins can stack", warn = "Questie's icons on: all characters" },
}
local ORDER = { first = { "questie", "bz" }, again = { "questie", "bz", "both" } }
local HELP = "Questie shows every objective; the game marks only some quests."

local ask

----------------------------------------
-- Building (once, on first use)
----------------------------------------
local function rim(card)
	local P = L.mm.ask
	local on = ask.sel == card.kind
	local c = on and C.gold or (card.hover and C.askRimHot or C.askRim)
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
	end
	ask.use.label:SetText("Use " .. CARDS[kind].name)
end

local function makeCard(i)
	local P = L.mm.ask
	local card = CreateFrame("Button", nil, ask.col)
	card.rim = card:CreateTexture(nil, "BACKGROUND")
	card.art = CreateFrame("Frame", nil, card)
	card.art:SetPoint("TOP")
	card.art:SetClipsChildren(true)
	local back = card.art:CreateTexture(nil, "BACKGROUND", nil, -8)
	back:SetAllPoints()
	back:SetColorTexture(0, 0, 0, 1)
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
		fill:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
		tag.text = ns.Text(tag, P.tag, C.askTag, nil, nil, false)
		tag.text:SetPoint("CENTER")
		tag.text:SetText("Recommended")
		tag:SetWidth(tag.text:GetStringWidth() + U(2 * P.tagPad))
		card.tag = tag
	end
	card:SetScript("OnClick", function(self)
		pick(self.kind)
	end)
	card:SetScript("OnEnter", function(self)
		self.hover = true
		rim(self)
	end)
	card:SetScript("OnLeave", function(self)
		self.hover = false
		rim(self)
	end)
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
	for i = 1, 3 do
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
	later:SetHeight(U(P.btnH))
	later:SetScript("OnClick", function()
		ask:Hide()
	end)
	later:SetScript("OnEnter", function(self)
		self.label:SetTextColor(1, 1, 1, 1)
	end)
	later:SetScript("OnLeave", function(self)
		local c = C.askLater
		self.label:SetTextColor(c[1], c[2], c[3], 1)
	end)
	ask.later = later
	ask:Hide()
end

----------------------------------------
-- Showing: the cards for the mode, laid out in a column centred on the map box
----------------------------------------
local function layout(list)
	local P = L.mm.ask
	local S = #list == 2 and P.card2 or P.card3
	local textH = P.rimOn + P.line + P.name + 2 * (P.line + P.desc)
	local cardH = S.h + textH
	local rowW = #list * S.w + (#list - 1) * P.cardGap
	local top = P.title + P.gap / 2 + P.help + P.gap + P.tagUp
	local h = top + cardH + P.gap + P.btnH
	ask.col:SetSize(U(math.max(rowW, 1)), U(h))
	ask.col:ClearAllPoints()
	ask.col:SetPoint("CENTER", ask, "CENTER", 0, 0)
	for i, card in ipairs(ask.cards) do
		local kind = list[i]
		card:SetShown(kind ~= nil)
		if kind then
			local c = CARDS[kind]
			card.kind = kind
			card:SetSize(U(S.w), U(cardH))
			card:ClearAllPoints()
			card:SetPoint("TOPLEFT", ask.col, "TOPLEFT", U((i - 1) * (S.w + P.cardGap)), -U(top))
			card.art:SetSize(U(S.w), U(S.h))
			card.name:SetText(c.name)
			card.desc:SetText(c.desc)
			card.warn:SetText(c.warn)
			local w = c.hot and C.askWarn or C.askDesc
			card.warn:SetTextColor(w[1], w[2], w[3], 1)
			for _, fs in ipairs({ card.name, card.desc, card.warn }) do
				fs:SetWidth(U(S.w))
			end
		end
	end
	ask.use:ClearAllPoints()
	ask.use:SetPoint("BOTTOMRIGHT", ask.col, "BOTTOM", -U(P.btnGap / 2), 0)
	ask.later:ClearAllPoints()
	ask.later:SetPoint("BOTTOMLEFT", ask.col, "BOTTOM", U(P.btnGap / 2), 0)
	ask.later.label:SetText(ask.mode == "again" and "Cancel" or "Not now")
	ask.later:SetWidth(ask.later.label:GetStringWidth() + U(2 * P.btnGap))
end

-- The map the docked map shows (else the picked quest's), and the picked quest.
local function mapNow()
	local map = rawget(_G, "WorldMapFrame")
	local ui = map and map:IsShown() and map.GetMapID and map:GetMapID()
	if not ui then
		local ctx = ns.MapContext and ns.MapContext()
		ui = ctx and ctx.ui
	end
	return ui, ns.S.sel
end

-- Shows the question: "first" (two cards, Not now) or "again" (three, Cancel; the account's pick picked).
function ns.ShowMapAsk(mode)
	if not (ns.frame and ns.frame:IsShown()) then
		return false
	end
	if not ask then
		build()
	end
	ask.mode = mode
	local list = ORDER[mode] or ORDER.first
	ask:SetScale(ns.frame:GetScale())
	ns.PlaceBox(ask, ns.frame, L.mmBox.map)
	layout(list)
	local ui, sel = mapNow()
	local q, g = {}, {}
	q.list, q.mine = ns.MapAskArt.QuestieIcons(ui, sel)
	g.list, g.mine = ns.MapAskArt.GamePins(ui, sel)
	local S = #list == 2 and L.mm.ask.card2 or L.mm.ask.card3
	for i, kind in ipairs(list) do
		ns.MapAskArt.Draw(ask.cards[i], kind, ui, S.w, S.h, q, g)
	end
	local cur = mode == "again" and ns.MapChoice()
	pick(cur or "questie")
	ask:Show()
	for i = 1, #list do
		ns.MapAskArt.Ping(ask.cards[i])
	end
	return true
end

-- Shut with the window (App/MapChoice.lua's hook): the next open asks afresh.
function ns.HideMapAsk()
	if ask then
		ask:Hide()
	end
end

-- True while the question shows.
function ns.MapAskShown()
	return ask ~= nil and ask:IsShown()
end
