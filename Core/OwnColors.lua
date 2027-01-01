-- Clean Quest Log: a player's own colours, pure (24 Dec 2026; round 82, 25 Dec 2026, docs/decisions/settings.md): eight kinds of thing,
-- each with a colour of its own, so one changes and nothing else does. Each is the theme's until it is changed; a changed one is kept with
-- its theme, beside its other changes (Logic.LOOK_TWEAKS, Core/LookRules.lua). What they make of ns.C's colours and the game's art:
-- Logic.WearOwn, after the theme's (Core/Paint.lua). A quest's number and name have theirs beside them, the same in every theme
-- (Core/QuestKinds.lua). Picked in Settings > Theme colours (UI/Options/PageColours.lua).
local _, ns = ...
local Logic = ns.Logic
local hex = Logic.HexRGB
local min, max = math.min, math.max

----------------------------------------
-- The eight (and the words on the buttons), in the page's order
----------------------------------------
-- key; name, note: what it is and where it is seen (alone: without Questie); keys: its colours in ns.C ("placeName.ahead": a table's inside), the first the one
-- the others are measured from, so what is dimmer than it stays dimmer; chip: the one shown for it, where that isn't the first;
-- swatches: what is offered; low, high: how dark and how light it can be and still be read (Oklab).
local ANY = Logic.QUEST_SWATCHES
Logic.OWN_COLORS = {
	{ key = "btn", name = "Buttons", note = "Like Back and Track" },
	{ key = "btnw", low = 0.6, keys = "btnWord", swatches = ANY },
	{ key = "zones", name = "Zone names", note = "In the list and in chains", alone = "In the list", low = 0.6, keys = "zone placeName.ahead placeName.done", swatches = ANY },
	{ key = "words", name = "Words in the window", note = "Titles, labels, numbers", low = 0.6,
		keys = [[chainInk titleText headLabel headHover headSec searchInk rwPlateText rwPlateCap trayText chainTabOn chainTab
			chainNext count right rowSub traySub trayLabel prizeSub hereNote]], swatches = ANY },
	{ key = "page", name = "Quest page words", note = "Headings, names you click", high = 0.46, chip = "title",
		keys = "turnin title head capInk", swatches = { "2a1a0a", "1d4378", "6e1c0c", "603a12", "86240a", "1f4a2a", "4b2560" } },
	{ key = "mark", name = "Arrows and icons", note = "Also buttons that are on", low = 0.6,
		keys = [[hereName gold searchRest foldArrow foldChain boxHot boxGlow boxTick chainYou chainGlow placeName.cur rwGroup.top
			rwGroup.foot rwGroup.edge]], swatches = { "ffd100", "efce80", "d8b066", "ebdcb6", "f4b04e", "dde1e6", "93d3ea" } },
	{ key = "path", name = "Place name on top", note = "The place the map shows", low = 0.5, high = 0.86, chip = "pathHereName",
		keys = "pathHere pathHereName pathName pathArrow pathArrowHot",
		swatches = { "dcb465", "c98f4c", "c8564a", "6c9fc4", "74ad82", "a685c2", "a8a49c" } },
	{ key = "line", name = "Frame and lines", note = "The window's edge", low = 0.4,
		keys = [[hereEdge scrollGold scrollWarm edgeTop edgeMid edgeFoot rwPlateRule rwPlateDiv chainLine chainRim chainPick chainEmpty pickLine
			zoneRule boxEdge seam capLine]], swatches = { "dcb465", "c98f4c", "a08456", "c08c74", "a9acb2", "66625c", "86b9d2" } },
	{ key = "panel", name = "Background tint", note = "Behind list and rewards", high = 0.3,
		keys = [[surfMid surfTop surfFoot stripTop stripBottom headTop headBottom mapBg chainShade surfGlow]],
		swatches = { "22160f", "1c1b19", "1a1f26", "151d30", "15231d", "28151a", "221a2c" } },
}

local OWN = {}
for _, p in ipairs(Logic.OWN_COLORS) do
	OWN[p.key] = p
end
-- A quest's number and its name: `kind`, theirs; part: 1 its number, 2 its name.
local function quest(key, kind, part)
	OWN[key] = { key = key, kind = kind, part = part, low = 0.6, swatches = Logic.QUEST_SWATCHES }
end
for _, k in ipairs(Logic.QUEST_KINDS) do
	quest(k.no, k, 1)
	quest(k.title, k, 2)
end

function Logic.OwnColor(key)
	return OWN[key]
end

----------------------------------------
-- One colour, as it is saved
----------------------------------------
function Logic.HexOf(c)
	local function byte(v)
		return math.floor(min(1, max(0, v)) * 255 + 0.5)
	end
	return ("%02x%02x%02x"):format(byte(c[1]), byte(c[2]), byte(c[3]))
end

-- `v` (anything) as kind `key`'s colour: six hex digits, made lighter or darker where it couldn't be read; nil: no colour.
function Logic.OwnHex(key, v)
	local p = OWN[key]
	if not (p and (p.keys or p.kind)) or type(v) ~= "string" or not v:match("^%x%x%x%x%x%x$") then
		return nil
	end
	local L, C, H = Logic.ToLCH(hex(v))
	local to = max(p.low or 0, min(p.high or 1, L))
	return math.abs(to - L) < 0.004 and v:lower() or Logic.HexOf(Logic.FromLCH(to, C, H))
end

-- What of `own` (saved: anything) is a colour of one of the eight (quests: of a quest's); nil: none is.
function Logic.OwnColors(own, quests)
	local out
	for key, v in pairs(type(own) == "table" and own or {}) do
		local h = Logic.OwnHex(key, v)
		if h and (OWN[key].kind ~= nil) == (quests or false) then
			out = out or {}
			out[key] = h
		end
	end
	return out
end

----------------------------------------
-- What they make of the window's colours
----------------------------------------
-- The path's names and arrows stay as light as they are, whatever the light in it.
local HOLD = { pathHereName = true, pathName = true, pathArrow = true, pathArrowHot = true }

-- One of the eight, its colour v.
local function wear(colors, art, key, v)
	local p, to = OWN[key], hex(v)
	if p.keys then
		local tL, tC, tH = Logic.ToLCH(to)
		local rL, rC
		for name in p.keys:gmatch("%S+") do
			local c = colors[name]
			local L, C = Logic.ToLCH(c)
			C = max(C, 0.01) -- (a grey one takes the whole colour)
			if not rL then
				rL, rC = max(L, 0.01), C
			end
			local new = to
			if key ~= "page" then -- on the parchment one ink for all of them
				new = Logic.FromLCH(HOLD[name] and L or min(0.97, tL * L / rL), tC * min(1.15, C / rC), tH)
			end
			colors[name] = { new[1], new[2], new[3], c[4] }
		end
	end
	if key == "mark" then
		art.gold = Logic.GoldTint(to)
	elseif key == "line" then
		art.metal, art.line = Logic.MetalTint(to)
	elseif key == "panel" then
		art.stone = Logic.StoneTint(to)
	end
end

-- colors: Logic.LookColors' answer, changed in place; art: Logic.LookArt's likewise. A quest's own are none of them:
-- Logic.KindColors.
function Logic.WearOwn(colors, art, own)
	for key, v in pairs(own) do
		wear(colors, art, key, v)
	end
	if own.page then
		local L, C, H = Logic.ToLCH(hex(own.page))
		colors.turninHot = Logic.FromLCH(L + 0.1, C * 1.25, H)
	end
end
