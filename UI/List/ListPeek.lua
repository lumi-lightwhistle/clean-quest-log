-- Clean Quest Log: the quest list while the settings window changes it (round 66, 23 Dec 2026, docs/decisions/settings.md): what it
-- shows for a setting pointed at, and the sizes picked. The list itself: ListPane.lua.
local _, ns = ...
local L, F = ns.Layout, ns.F
local K = ns.ListKit
local Logic = ns.Logic

----------------------------------------
-- The list's own place, put by while something else is in the list: a peek (below), the settings' example (ListSample.lua). It comes back
-- as the last of them goes, whichever that is; not into a search, whose rows are the player's and where they left them.
----------------------------------------
local place, by = nil, {}

-- what: "peek" or "sample"; at: where the list is to be scrolled to for it (nil: where it is).
function ns.PutListBy(what, on, at)
	local S = ns.S
	if on and not next(by) then
		place = S.listPos
	end
	by[what] = on or nil
	if on then
		S.listPos = at or S.listPos
	elseif place and not next(by) then
		S.listPos, place = (S.q or "") == "" and place or S.listPos, nil
	end
end

----------------------------------------
-- What it shows meanwhile
----------------------------------------
-- What the list has to show while the settings window points at something it changes (UI/Options/): "empty", its own ground:
-- every zone shut, unless there is ground to see already; "open", a zone's quests: the first one opened when all are shut.
-- Nothing of it is saved, and the scroll comes back after (nil). The caller draws.
function ns.PeekList(what)
	ns.PutListBy("peek", what ~= nil)
	ns.S.peek = what
end

-- The rows to draw: Logic.Rows of the player's own folds, or of those a peek needs; their All / Ready state, your zone's block.
function K.ShownRows(M)
	local S, shut = ns.S, ns.cdb.closed
	local function rows()
		return Logic.Rows(M, S, shut, ns.Here(), ns.Sorting())
	end
	local out, allOn, held = rows()
	local sample = K.SampleRows() -- the settings' example (ListSample.lua)
	if sample then
		return sample, allOn, 0
	end
	if not S.peek or (S.q or "") ~= "" then
		return out, allOn, held
	end
	K.Hold(out, held)
	local open = S.peek == "open"
	if open == (allOn or #out > #M.zones) or not open and K.ContentH() <= L.list.h - ns.Px(L.opt.peek) then
		return out, allOn, held -- it can be seen as it is
	end
	shut = {}
	for i, r in ipairs(out) do
		if r.kind == "zone" then
			shut[r.zone] = not (open and i == 1) or nil
		end
	end
	return rows()
end

----------------------------------------
-- The sizes picked
----------------------------------------
-- The list's boxes in the sizes and the headings picked (Settings/ListSize.lua): its next draw has them. False: no list yet.
function ns.SizeList()
	L.SetListSize(ns.ListSize())
	if not F.rows then
		return false
	end
	K.AddRows()
	return true
end

-- Another size picked: the list again with the picked quest in view; other headings: where it is.
function ns.ApplyListSize()
	if ns.SizeList() and ns.frame:IsShown() then
		ns.Redraw({ list = "reveal" })
	end
end

function ns.ApplyHeads()
	if ns.SizeList() then
		ns.Redraw({ list = true })
	end
end
