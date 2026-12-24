-- Clean Quest Log: the saved sizes of the quest list (Settings > Quest list > Spacing; round 66, 23 Dec 2026,
-- docs/decisions/settings.md), account-wide, in units: the zone headings' words, their height and the room between zones; the
-- quests' words, the room between them, over the first and under the last, and how far in they start. What they make of the
-- list's boxes: Core/Layout/ListSize.lua. Three sets of them are the settings' Compact, Standard and Roomy.
local _, ns = ...

local function size(min, max, default)
	return { min = min, max = max, step = 1, default = default, redraw = "ApplyListSize" }
end

ns.AddSettings({}, {
	headText = size(10, 16, 12), headHeight = size(-4, 10, 0), zoneGap = size(0, 16, 0),
	questText = size(10, 15, 12), listGap = size(0, 10, 0), questPad = size(0, 16, 9), questIndent = size(0, 20, 0),
})
ns.ListGap = ns.Getter("listGap")
ns.SetListGap = ns.Setter("listGap")

----------------------------------------
-- Compact, Standard, Roomy
----------------------------------------
ns.LIST_SIZES = {
	compact = { headText = 11, headHeight = -2, zoneGap = 0, questText = 11, listGap = 0, questPad = 5, questIndent = 0 },
	standard = { headText = 12, headHeight = 0, zoneGap = 0, questText = 12, listGap = 0, questPad = 9, questIndent = 0 },
	roomy = { headText = 14, headHeight = 4, zoneGap = 5, questText = 13, listGap = 4, questPad = 12, questIndent = 6 },
}

-- Every size in use, by its field; `simple`: the headings are bare names, a row each (Core/Layout/ListSize.lua).
function ns.ListSize()
	local s = { simple = ns.Tex("heads", "look") == "line" }
	for field in pairs(ns.LIST_SIZES.standard) do
		s[field] = ns.Setting(field)
	end
	return s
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
