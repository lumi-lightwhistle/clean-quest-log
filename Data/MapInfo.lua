-- Clean Quest Log: the game's maps, by ID: the one place that reads what a map is (C_Map.GetMapInfo) and climbs from it to the one it
-- lies on. Asked anew each time (the game keeps them).
local _, ns = ...

----------------------------------------
-- What a map is, and what it lies on
----------------------------------------
-- What the game says of map ui ({ name, mapType, parentMapID }); nil: none, or no map.
function ns.MapInfo(ui)
	local ok, info = pcall(C_Map.GetMapInfo, ui)
	return ok and type(info) == "table" and info or nil
end

-- The first map from ui up its parents that is(ui, info) says yes to: its ID and info (nil: the game says nothing of it); nil: none.
function ns.MapAbove(ui, is)
	for _ = 1, 8 do -- a map's parents: a few levels at most
		if not ui or ui == 0 then
			return nil
		end
		local info = ns.MapInfo(ui)
		if is(ui, info) then
			return ui, info
		end
		ui = info and info.parentMapID
	end
	return nil
end

-- The same by the map's type (Enum.UIMapType): its info; nil: none.
function ns.MapOfType(ui, kind)
	local _, info = ns.MapAbove(ui, function(_, i)
		return i and i.mapType == kind
	end)
	return info
end
