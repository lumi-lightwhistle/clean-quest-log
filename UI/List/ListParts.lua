-- Clean Quest Log: where the parts of the quest list are, said by the list itself to who draws over it: the dark round what a setting changes
-- (UI/Options/OptionsDark.lua, docs/decisions/settings.md). Who builds a row another way changes what is said of it here.
local _, ns = ...
local F = ns.F
local K = ns.ListKit

----------------------------------------
-- By name: PARTS[name](put, what); put(frame [, last]) for each part on show, from one to the last of a run
----------------------------------------
local PARTS = {}

local function rows(kind, fn)
	K.EachRow(function(row)
		if row:IsVisible() and row.data and row.data.kind == kind then
			fn(row, row.data)
		end
	end)
end

-- The zones' bars; marks: a dungeon's, a raid's and a battleground's.
function PARTS.bars(put)
	rows("zone", function(row)
		put(row)
	end)
end

function PARTS.marks(put)
	rows("zone", function(row, r)
		if ns.HeadKind(r.zone) then
			put(row)
		end
	end)
end

-- Your own zone, held at the top.
function PARTS.yours(put)
	local first, last
	K.EachRow(function(row)
		if row:IsVisible() and row.data and row.data.here then
			first = first or row
			last = (not last or (row:GetBottom() or 0) < (last:GetBottom() or 0)) and row or last
		end
	end)
	if first then
		put(first, last)
	end
end

-- What lies behind an open zone's quests ("map"), an open dungeon's, raid's or battleground's ("pic").
function PARTS.open(put, what)
	for _, bed in ipairs(F.openBeds) do
		if bed:IsVisible() and (ns.HeadKind(bed.zone) ~= nil) == (what == "pic") then
			put(bed)
		end
	end
end

-- The quests; what: of one kind (Logic.QUEST_KINDS).
function PARTS.quests(put, what)
	rows("quest", function(row, r)
		if not what or ns.QuestKind(r.q) == what then
			put(row)
		end
	end)
end

function ns.ListParts(name, put, what)
	PARTS[name](put, what)
end
