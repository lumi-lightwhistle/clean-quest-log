-- Clean Quest Log: what the panels and the zone headings wear, as picked (Settings > Quest list, Quest page; the textures round, 23 Dec
-- 2026, docs/decisions/panel-texture.md). The rest of the window is the same for everyone (round 66, docs/decisions/settings.md):
-- Logic.TEX_FIXED. What there is to pick, and what the values mean: Core/TextureRules.lua.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- What each part wears
----------------------------------------
-- One of what panel `part` ("list", "chain", "plate", "title") wears: its look, how strong it is, how much darker ("look", "strong",
-- "dark"). As picked for the list; the others', and how strong the list's is, are everyone's.
local LIST = { look = "texList", dark = "texListDark" }
function ns.Tex(part, what)
	if part == "list" and LIST[what] then
		return ns.Setting(LIST[what])
	end
	return Logic.TexFixed(part, what)
end

-- Whether the zone headings picked have pictures: with none, neither has your card.
function ns.HeadPictures()
	return Logic.HEAD_PICTURES[ns.Setting("texHeads")] or false
end

-- How strong the picture behind heading `zone`'s quests is: 0 with its switch off (a dungeon's, a raid's and a battleground's have
-- one, every other zone's map the other). No zone: 0 with both off.
function ns.OpenStrong(zone)
	local maps, pics = ns.Setting("openMaps"), ns.Setting("openPics")
	local on = maps or pics
	if zone and ns.HeadKind(zone) then
		on = pics
	elseif zone then
		on = maps
	end
	return on and ns.Setting("texOpenStrong") or 0
end
