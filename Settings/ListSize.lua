-- Clean Quest Log: the quest list's sizes together (Settings > Quest list > Size and spacing; round 66, 23 Dec 2026,
-- docs/decisions/settings.md), in units: the zone headings' words, their height and the room between zones; the quests' words, the room
-- between them, over the first and under the last, and how far in they start. What they make of the list's boxes:
-- Core/Layout/ListSize.lua.
local _, ns = ...

----------------------------------------
-- Compact, Standard, Roomy
----------------------------------------
ns.LIST_SIZES = {
	compact = { headText = 11, headHeight = -2, zoneGap = 0, questText = 11, listGap = 0, questPad = 5, questIndent = 0 },
	standard = {}, -- as it comes: each one's own default
	roomy = { headText = 14, headHeight = 4, zoneGap = 5, questText = 13, listGap = 4, questPad = 12, questIndent = 6 },
}
for field in pairs(ns.LIST_SIZES.roomy) do
	ns.LIST_SIZES.standard[field] = ns.SETTINGS[field].default
end

----------------------------------------
-- The sizes in use
----------------------------------------
-- By field; `simple`: the headings are bare names, a row each (Core/Layout/ListSize.lua).
function ns.ListSize()
	local s = { simple = ns.Setting("texHeads") == "line" }
	for field in pairs(ns.LIST_SIZES.standard) do
		s[field] = ns.Setting(field)
	end
	return s
end

-- How high a zone heading is drawn at `more` (headHeight: how much more than it comes with).
function ns.HeadingHeight(more)
	local L = ns.Layout
	return math.floor((L.zone.simple and ns.Px(L.simple.h) or L.zone.base) + more + 0.5)
end

-- The set that is saved, or nil: sizes of the player's own.
function ns.ListSizeName()
	for name, s in pairs(ns.LIST_SIZES) do
		local same = true
		for field, v in pairs(s) do
			same = same and ns.KeptSetting(field) == v
		end
		if same then
			return name
		end
	end
end
