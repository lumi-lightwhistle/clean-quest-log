-- Clean Quest Log: what the panels and the zone headings wear, as picked (Settings > Background, Zone bars; the textures round, 23 Dec
-- 2026, docs/decisions/panel-texture.md). The rest of the window is the same for everyone (round 66, docs/decisions/settings.md):
-- Logic.TEX_FIXED. What there is to pick, and what the values mean: Core/TextureRules.lua.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- What each part wears
----------------------------------------
-- One of what panel `part` ("list", "chain", "plate", "title") wears: its look, how strong it is, how much darker ("look", "strong",
-- "dark"). As picked for the list; the others', and how strong the list's is, are everyone's.
function ns.Tex(part, what)
	if part == "list" and what == "look" then
		return ns.Setting("texList")
	elseif part == "list" and what == "dark" then
		return ns.ListDark()
	end
	return Logic.TexFixed(part, what)
end

-- How dark the list's ground is, and an open zone's on it: one brightness says both (Settings > Background).
function ns.ListDark()
	return 100 - ns.Setting("listLight")
end

function ns.ZoneDark()
	return Logic.ZoneDark(ns.ListDark())
end

-- Whether the zone headings picked have pictures: with none, neither has your card.
function ns.HeadPictures()
	return Logic.HEAD_PICTURES[ns.Setting("texHeads")] or false
end

-- How strong the picture behind heading `zone`'s quests is (100: the approved picture's): a dungeon's, a raid's and a battleground's have
-- one, every other zone's map the other. No zone: the stronger, 0 with neither.
function ns.OpenStrong(zone)
	local map, pic = ns.Setting("openMapStrong"), ns.Setting("openPicStrong")
	if zone then
		map, pic = ns.HeadKind(zone) and 0 or map, ns.HeadKind(zone) and pic or 0
	end
	return 2 * math.max(map, pic)
end
