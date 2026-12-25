-- Clean Quest Log: the quest list as the settings have it (round 66, 23 Dec 2026, docs/decisions/settings.md): which rows it draws, an
-- example's in place of the player's own (ListSample.lua), and the sizes picked (Settings/ListSize.lua). The list itself: ListPane.lua.
local _, ns = ...
local L, F = ns.Layout, ns.F
local K = ns.ListKit
local Logic = ns.Logic

----------------------------------------
-- The rows to draw
----------------------------------------
-- The list's own place, put by while an example is in it: it comes back with the player's rows, but not into a search, whose rows are
-- theirs and where they left them.
local place

function ns.PutListBy(on)
	local S = ns.S
	if on then
		place, S.listPos = place or S.listPos, 0
	elseif place then
		S.listPos, place = (S.q or "") == "" and place or S.listPos, nil
	end
end

-- Logic.Rows of what is shown; the player's own All / Ready state; how many rows are your zone's block.
function K.ShownRows(M)
	local out, allOn, held = Logic.Rows(M, ns.S, ns.cdb.closed, ns.Here(), ns.Sorting())
	local sample, pinned = K.SampleRows()
	if sample then
		return sample, allOn, pinned
	end
	return out, allOn, held
end

----------------------------------------
-- The sizes picked
----------------------------------------
-- The list's boxes in the sizes and the headings picked: its next draw has them. False: no list yet.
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
		ns.Redraw({ list = not ns.ListSampled() and "reveal" or true })
	end
end

function ns.ApplyHeads()
	if ns.SizeList() then
		ns.Redraw({ list = true })
	end
end
