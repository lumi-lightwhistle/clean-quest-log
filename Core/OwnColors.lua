-- Clean Quest Log: a player's own colours, pure (Edit mode, round 68, 24 Dec 2026, docs/decisions/edit-mode.md): ten kinds of
-- thing, each with a colour of its own, so one changes and nothing else does. Each is the theme's until it is changed; a
-- changed one is kept with its theme, beside its other changes (Logic.LOOK_TWEAKS, Core/LookRules.lua). What they make of
-- ns.C's colours and the game's art: Logic.WearOwn, after the theme's (Core/Paint.lua). Edit mode's boxes: UI/Edit/.
local _, ns = ...
local Logic = ns.Logic
local hex = Logic.HexRGB
local min, max = math.min, math.max

----------------------------------------
-- The ten (and the words on the buttons), in the order of Edit mode's "All colours"
----------------------------------------
-- key, name; note: where it is seen; keys: its colours in ns.C ("rowTitle.done": a table's inside), the first the one the
-- others are measured from, so what is dimmer than it stays dimmer; look: the theme part whose choices are offered for it
-- (Logic.LOOK_PARTS); swatches: { colour, name }, offered beside the theme's own; low, high: how dark and how light it can
-- be and still be read (Oklab); least: the share of its strength a paler one keeps at least.
local GOLDS = { { "ffd100", "Game yellow" }, { "efce80", "Soft gold" }, { "d8b066", "Old gold" }, { "ebdcb6", "Champagne" },
	{ "f4b04e", "Amber" }, { "dde1e6", "Silver" }, { "93d3ea", "Ice" } }
local LIGHTS = { { "f4e8cb", "Cream" }, { "ffffff", "White" }, { "efce80", "Soft gold" }, { "dde1e6", "Silver" },
	{ "9fd0ea", "Ice" }, { "bfe0b4", "Sage" }, { "e8b9a4", "Rose" } }

Logic.OWN_COLORS = {
	{ key = "quests", group = "Words", name = "Quest names", note = "In the list and the quest chain", look = "names", low = 0.6,
		least = 0.62, keys = "rowTitle.current questName rowTitle.ahead rowLevel.current rowLevel.ahead chainName",
		swatches = { { "ffd100", "Game yellow" }, { "efce80", "Soft gold" }, { "e6dfcf", "Cream" }, { "dde1e6", "Silver" },
			{ "93d3ea", "Ice" } } },
	{ key = "done", name = "Completed", note = "Quests to turn in, and finished steps in the chain", look = "green", low = 0.6,
		keys = "done rowTitle.done rowLevel.done chainDone", swatches = {} },
	{ key = "zones", name = "Zone names", note = "In the list and the quest chain", low = 0.6,
		keys = "zone placeName.ahead placeName.done", swatches = LIGHTS },
	{ key = "words", name = "Titles and labels", note = "The window's title, headings and small words", low = 0.6,
		keys = [[chainInk titleText headLabel headHover headSec searchInk rwPlateText rwPlateCap trayText chainTabOn chainTab
			chainNext count right rowSub traySub trayLabel prizeSub hereNote]], swatches = LIGHTS },
	{ key = "page", name = "Quest page", note = "Headings, and names you can click", high = 0.46,
		keys = "turnin title head capInk", swatches = { { "1d4378", "Blue" }, { "6e1c0c", "Red" }, { "603a12", "Brown" },
			{ "86240a", "Rust" }, { "1f4a2a", "Green" }, { "4b2560", "Plum" }, { "2a1a0a", "Ink" } } },
	{ key = "mark", group = "Marks", name = "Highlight and icons", note = "What is on, where you are, arrows and icons", low = 0.6,
		keys = [[hereName gold searchRest foldArrow foldChain boxHot boxGlow boxTick chainYou chainGlow placeName.cur rwGroup.top
			rwGroup.foot rwGroup.edge]], swatches = GOLDS },
	{ key = "path", name = "Map path", note = "Over the map: the place it shows", low = 0.25, high = 0.62,
		keys = "pathHere pathStep pathHereName pathName pathArrow pathArrowHot", swatches = { { "a8781c", "Gold" },
			{ "8a4a1e", "Copper" }, { "7a2418", "Red" }, { "2f5878", "Steel blue" }, { "2f6240", "Forest" }, { "5e3f76", "Plum" },
			{ "56524c", "Grey" } } },
	{ key = "btn", name = "Buttons", note = "Back, World, Abandon, Track and Share", look = "btn" },
	{ key = "btnw", name = "Words", with = "btn", low = 0.6, keys = "btnWord pathWorldName", swatches = { { "ffd100", "Game yellow" },
		{ "efce80", "Soft gold" }, { "f4e8cb", "Cream" }, { "ffffff", "White" }, { "dde1e6", "Silver" }, { "93d3ea", "Ice" } } },
	{ key = "line", group = "Window", name = "Frame and lines", note = "The window's frame, and every thin line in it", low = 0.4,
		keys = [[hereEdge thumb edgeTop edgeMid edgeFoot rwPlateRule rwPlateDiv chainLine chainRim chainPick chainEmpty pickLine
			zoneRule boxEdge pathLine seam capLine]], swatches = { { "dcb465", "Gold" }, { "c98f4c", "Copper" },
			{ "a08456", "Old bronze" }, { "c08c74", "Rose copper" }, { "a9acb2", "Pewter" }, { "66625c", "Iron" }, { "86b9d2", "Ice" } } },
	{ key = "panel", name = "Backgrounds", note = "Behind the list, the chain and the rewards", high = 0.3,
		keys = [[surfMid surfTop surfFoot stripTop stripBottom headTop headBottom mapBg chainShade surfGlow]], swatches = {
			{ "22160f", "Warm brown" }, { "1c1b19", "Charcoal" }, { "1a1f26", "Slate" }, { "151d30", "Midnight" },
			{ "15231d", "Pine" }, { "28151a", "Wine" }, { "221a2c", "Dusk" } } },
}

local OWN = {}
for _, p in ipairs(Logic.OWN_COLORS) do
	OWN[p.key] = p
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
	if not (p and p.keys) or type(v) ~= "string" or not v:match("^%x%x%x%x%x%x$") then
		return nil
	end
	local L, C, H = Logic.ToLCH(hex(v))
	local to = max(p.low or 0, min(p.high or 1, L))
	return math.abs(to - L) < 0.004 and v:lower() or Logic.HexOf(Logic.FromLCH(to, C, H))
end

-- What of `own` (saved: anything) is a colour of one of the kinds; nil: none is.
function Logic.OwnColors(own)
	local out
	for key, v in pairs(type(own) == "table" and own or {}) do
		local h = Logic.OwnHex(key, v)
		if h then
			out = out or {}
			out[key] = h
		end
	end
	return out
end

----------------------------------------
-- What they make of the window's colours
----------------------------------------
-- The path's names and arrows stay as light as they are, whatever the colour behind them.
local HOLD = { pathStep = true, pathHereName = true, pathName = true, pathArrow = true, pathArrowHot = true }

-- colors: Logic.LookColors' answer, changed in place; art: Logic.LookArt's likewise.
function Logic.WearOwn(colors, art, own)
	for key, v in pairs(own or {}) do
		local p, to = OWN[key], hex(v)
		local tL, tC, tH = Logic.ToLCH(to)
		local rL, rC
		for name in p.keys:gmatch("%S+") do
			local c = colors[name]
			local L, C = Logic.ToLCH(c)
			if not rL then
				rL, rC = max(L, 0.01), max(C, 0.01)
			end
			local new = to
			if key ~= "page" then -- on the parchment one ink for all of them
				new = Logic.FromLCH(HOLD[name] and L or min(0.97, tL * L / rL), tC * max(p.least or 0, min(1.15, C / rC)), tH)
			end
			colors[name] = { new[1], new[2], new[3], c[4] }
		end
		if key == "mark" then
			art.gold = Logic.GoldTint(to)
		elseif key == "line" then
			art.metal, art.line = Logic.MetalTint(to)
		elseif key == "panel" then
			art.stone = Logic.StoneTint(to)
		end
	end
	if own and own.page then
		local L, C, H = Logic.ToLCH(hex(own.page))
		colors.turninHot = Logic.FromLCH(L + 0.1, C * 1.25, H)
	end
end
