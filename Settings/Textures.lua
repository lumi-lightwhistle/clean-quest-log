-- Clean Quest Log: the saved picks of what the quest list and the reward boxes wear (Settings > Quest list, Quest page; the
-- textures round, 23 Dec 2026, docs/decisions/panel-texture.md), account-wide: the look of each part, how strong and how much
-- darker. The rest of the window is the same for everyone (round 66, docs/decisions/settings.md): Logic.TEX_FIXED. What the
-- values mean, and which field is which part's: Core/TextureRules.lua.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- The picks and the sliders
----------------------------------------
-- The defaults are the user's own (24 Dec 2026): Old book, quite dark, each zone's map on its heading, an opened zone's light.
-- The sliders in percent; texListDark: at 25 Collections is a little darker than the game's stone; texOpenStrong 100 with
-- texOpenDark 50: the approved picture's (round 56); chooseStrong: the box round "Choose 1 of 2" on a quest's rewards.
-- fine: drawn between its steps too while it is in the hand.
ns.AddSettings({
	texList = { choices = { coll = true, book = true, smooth = true, lionTop = true, lionSide = true, lionBanner = true, signTop = true,
		signSide = true, signBanner = true }, default = "book", redraw = "RenderListArt", always = true },
	texHeads = { choices = { carve = true, line = true, map = true, paper = true }, default = "map", redraw = "ApplyHeads", always = true },
	-- A dungeon's, a raid's and a battleground's mark on its heading, whichever is picked: its icon or its word, by the name or at the
	-- right; and what lies behind their quests, and behind a zone's: a picture or none (round 74).
	headMark = { choices = { icon = true, word = true }, default = "icon", redraw = "RenderList" },
	headMarkAt = { choices = { name = true, right = true }, default = "right", redraw = "RenderList" },
	openMaps = { bool = true, redraw = "RenderOpenZones" },
	openPics = { bool = true, redraw = "RenderOpenZones" },
}, {
	texListDark = { min = 0, max = 100, step = 5, default = 65, redraw = "RenderListArt", fine = true },
	texHeadsStrong = { min = 10, max = 100, step = 5, default = 90, redraw = "RenderHeadMaps", fine = true },
	texOpenStrong = { min = 10, max = 200, step = 5, default = 100, redraw = "RenderOpenZones", fine = true },
	texOpenDark = { min = 0, max = 100, step = 5, default = 20, redraw = "RenderOpenZones", fine = true },
	chooseStrong = { min = 0, max = 300, step = 10, default = 120, redraw = "RenderChooseBox", fine = true },
})

----------------------------------------
-- By part
----------------------------------------
-- One of a part's values (what: "look", "strong", "dark"): as picked, or everyone's.
function ns.Tex(part, what)
	local field = (Logic.TEX_FIELDS[part] or {})[what]
	if field then
		return ns.Setting(field)
	end
	return Logic.TexFixed(part, what)
end

function ns.SetTex(part, what, v)
	ns.Setter(Logic.TEX_FIELDS[part][what])(v)
end

-- Whether the zone headings picked have pictures: with none, neither has your card.
function ns.HeadPictures()
	return Logic.HEAD_PICTURES[ns.Tex("heads", "look")] or false
end

-- How strong the picture behind heading `zone`'s quests is: 0 with its switch off (a dungeon's, a raid's and a battleground's have
-- one, every other zone's map the other). No zone: 0 with both off.
function ns.OpenStrong(zone)
	local maps, pics = ns.Tex("open", "maps"), ns.Tex("open", "pics")
	local on = maps or pics
	if zone and ns.HeadKind(zone) then
		on = pics
	elseif zone then
		on = maps
	end
	return on and ns.Tex("open", "strong") or 0
end
