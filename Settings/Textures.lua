-- Clean Quest Log: the saved picks of Settings > Textures (the textures round, 23 Dec 2026, docs/decisions/panel-texture.md),
-- account-wide: what each part of the window wears, how strong and how much darker. What the values mean, and which field
-- is which part's: Core/TextureRules.lua. Saved, checked and reset with Settings/Settings.lua's own.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- The picks and the sliders
----------------------------------------
-- The defaults are the user's own (23 Dec 2026): Deep book behind the list, Collections on the other panels, Sandstone on
-- the two bars, each zone's map on its heading, soft scrolls at the list's foot, nothing at the chain's.
local PICKS = {
	texList = { choices = { smooth = true, coll = true, book = true }, default = "book", redraw = "RenderPanelArt", always = true },
	texChain = { choices = { smooth = true, coll = true, book = true }, default = "coll", redraw = "RenderPanelArt", always = true },
	texPlate = { choices = { smooth = true, coll = true, book = true }, default = "coll", redraw = "RenderPanelArt", always = true },
	texHeads = { choices = { line = true, map = true, paper = true }, default = "map", redraw = "RenderHeads" },
	texOpen = { choices = { plain = true, faint = true }, default = "faint", redraw = "RenderOpenZones" },
	texTitle = { choices = { now = true, coll = true, sand = true }, default = "sand", redraw = "RenderBars", always = true },
	texPath = { choices = { coll = true, sand = true }, default = "sand", redraw = "RenderBars", always = true },
	footList = { choices = { none = true, scroll = true, roll = true, web = true, leaf = true, curl = true, fine = true,
		carve = true }, default = "roll", redraw = "RenderPanelArt", always = true },
	footListFinish = { choices = { sunk = true, raised = true, flat = true }, default = "sunk", redraw = "RenderPanelArt", always = true },
	footListShade = { choices = { nat = true, dark = true, gold = true, pale = true }, default = "nat", redraw = "RenderPanelArt",
		always = true },
	footListWebFinish = { choices = { sunk = true, raised = true, flat = true }, default = "flat", redraw = "RenderPanelArt",
		always = true },
	footListWebShade = { choices = { nat = true, dark = true, gold = true, pale = true }, default = "pale",
		redraw = "RenderPanelArt", always = true },
	footChain = { choices = { none = true, scroll = true, roll = true, web = true, leaf = true, curl = true, fine = true,
		carve = true }, default = "none", redraw = "RenderChainFoot", always = true },
	footChainFinish = { choices = { sunk = true, raised = true, flat = true }, default = "sunk", redraw = "RenderPanelArt",
		always = true },
	footChainShade = { choices = { nat = true, dark = true, gold = true, pale = true }, default = "nat", redraw = "RenderPanelArt",
		always = true },
	footChainWebFinish = { choices = { sunk = true, raised = true, flat = true }, default = "flat", redraw = "RenderPanelArt",
		always = true },
	footChainWebShade = { choices = { nat = true, dark = true, gold = true, pale = true }, default = "pale",
		redraw = "RenderPanelArt", always = true },
}

-- In percent. texOpenStrong, texOpenDark: 100 and 50 are the approved picture's (round 56). chooseStrong: the box round "Choose 1 of 2" on a quest's rewards; 100 is as it was before it had a slider, 110 the default.
local NUMS = {
	texListStrong = { min = 10, max = 100, step = 5, default = 100, redraw = "RenderPanelArt" },
	texListDark = { min = 0, max = 60, step = 5, default = 15, redraw = "RenderPanelArt" },
	texChainStrong = { min = 10, max = 100, step = 5, default = 100, redraw = "RenderPanelArt" },
	texChainDark = { min = 0, max = 60, step = 5, default = 20, redraw = "RenderPanelArt" },
	texPlateStrong = { min = 10, max = 100, step = 5, default = 100, redraw = "RenderPanelArt" },
	texPlateDark = { min = 0, max = 60, step = 5, default = 20, redraw = "RenderPanelArt" },
	texHeadsStrong = { min = 10, max = 100, step = 5, default = 90, redraw = "RenderHeadsStrong" },
	texOpenStrong = { min = 10, max = 200, step = 5, default = 100, redraw = "RenderOpenZones" },
	texOpenDark = { min = 0, max = 100, step = 5, default = 50, redraw = "RenderOpenZones" },
	texTitleStrong = { min = 10, max = 100, step = 5, default = 100, redraw = "RenderBars" },
	texTitleDark = { min = 0, max = 60, step = 5, default = 15, redraw = "RenderBars" },
	texPathStrong = { min = 10, max = 100, step = 5, default = 100, redraw = "RenderBars" },
	texPathDark = { min = 0, max = 60, step = 5, default = 20, redraw = "RenderBars" },
	footListStrong = { min = 10, max = 100, step = 5, default = 40, redraw = "RenderPanelArt" },
	footChainStrong = { min = 10, max = 100, step = 5, default = 100, redraw = "RenderPanelArt" },
	chooseStrong = { min = 0, max = 300, step = 10, default = 110, redraw = "RenderChooseBox" },
}

local getter, setter, number, setNumber = ns.AddSettings(PICKS, NUMS)
local get, set = {}, {}
for field in pairs(PICKS) do
	get[field], set[field] = getter(field), setter(field)
end
for field in pairs(NUMS) do
	get[field], set[field] = number(field), setNumber(field)
end

----------------------------------------
-- By part
----------------------------------------
-- One of a part's picks as saved (what: "look", "strong", "dark", and at a foot "finish" and "shade"), and saving it: the
-- cobwebs' finish and shade are kept apart from the other shapes'. look: with that one picked (else the one that is).
local function field(part, what, look)
	local f = Logic.TEX_FIELDS[part].look
	return Logic.TexField(part, what, look or f and get[f]())
end

function ns.Tex(part, what, look)
	return get[field(part, what, look)]()
end

function ns.SetTex(part, what, v)
	set[field(part, what)](v)
end
