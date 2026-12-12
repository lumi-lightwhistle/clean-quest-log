-- Clean Quest Log: the selection and the moves that change it (PLAN.md 4.5): click, Up / Down, search, All,
-- OpenQuest's reveal, the saved selection, and the next quest after an abandon.
local _, ns = ...
local F = ns.F
local Logic = ns.Logic

------------------------------------------------------------------------------------------------------------------------
-- Selection and the moves that change it
------------------------------------------------------------------------------------------------------------------------
-- Select a quest in the model: the page re-opens (scroll to top, fade with `light`), the chain pane follows (its
-- picked step let go), and the row is revealed. Returns true when it is the selection afterwards.
function ns.SelectQuest(id, force)
	local M, S = ns.M, ns.S
	if not (M and id and M.byId[id]) then
		return false
	end
	if id == S.sel and not force then
		return true
	end
	local changed = id ~= S.sel
	S.sel = id
	ns.ResetStep()
	ns.SaveSelected(id)
	if ns.frame and ns.frame:IsShown() then
		ns.RenderList()
		ns.Reveal()
		ns.RenderPage(true, changed)
		ns.RenderXP()
		ns.RenderDrawer()
		ns.RenderButtons()
	end
	return true
end

-- The selection when the model has none: the saved quest when it is in the log, else the first quest.
function ns.EnsureSelection()
	local M, S = ns.M, ns.S
	if not M then
		return
	end
	if S.sel and M.byId[S.sel] then
		return
	end
	local saved = ns.cdb.selected
	if saved and M.byId[saved] then
		S.sel = saved
	else
		S.sel = M.quests[1] and M.quests[1].id or nil
	end
end

-- The saved selection, restored at login (App/Boot.lua) before anything renders.
function ns.RestoreSelection()
	ns.S.sel = ns.cdb.selected
end

-- OpenQuest's zone reveal: the quest's zone opens for the search when one is on, else for good.
function ns.RevealZone(zone)
	local S = ns.S
	if (S.q or "") ~= "" then
		S.qShut[zone] = nil
	else
		ns.cdb.closed[zone] = nil
	end
end

function ns.MoveSelection(dir)
	local id = Logic.Move(ns.rows or {}, ns.S.sel, dir)
	if id and id ~= ns.S.sel then
		ns.SelectQuest(id)
	end
end

-- The search box (setSearch): trimmed, lower-cased; a new search forgets the zones shut for the old one. With a
-- search the list goes to the top; without one the selected row is revealed.
function ns.SetSearch(text)
	local S = ns.S
	local raw = (text or ""):match("^%s*(.-)%s*$")
	S.qRaw = raw
	S.q = raw:lower()
	wipe(S.qShut)
	ns.RenderList()
	if S.q ~= "" then
		S.offset = 0
		ns.DrawRows()
	else
		ns.Reveal()
	end
end

function ns.ClearSearch()
	if F.search and (F.search:GetText() or "") ~= "" then
		F.search:SetText("")
	end
	if (ns.S.q or "") ~= "" then
		ns.SetSearch("")
	end
end

-- The list header's tabs (header-ux round 2): "all" or "ready" (only quests ready to turn in). Choosing Ready when
-- the selected quest isn't ready selects the first ready one in log order (the mock's rule); with none ready the
-- selection stays and the list says so. The list goes to the top, then reveals the selection.
function ns.SetFilter(flt)
	local S, M = ns.S, ns.M
	flt = flt == "ready" and "ready" or "all"
	if (S.flt or "all") == flt then
		return
	end
	S.flt = flt
	S.offset = 0
	if flt == "ready" and M then
		local q = S.sel and M.byId[S.sel]
		local first
		for _, z in ipairs(M.zones) do
			for _, r in ipairs(M.byZone[z] or {}) do
				first = first or (r.ready and r.id)
			end
		end
		if first and not (q and q.ready) then
			ns.SelectQuest(first)
		end
	end
	if ns.frame and ns.frame:IsShown() then
		ns.RenderList()
		ns.Reveal()
	end
end

function ns.ToggleAll()
	if not ns.M then
		return
	end
	Logic.ToggleAll(ns.M, ns.S, ns.cdb.closed, ns.rows or {})
	ns.RenderList()
	ns.Reveal()
end

-- After a confirmed abandon: next visible, else previous, else the first visible, else the first quest left.
function ns.AfterAbandon(order, id)
	local Snap = ns.Snapshot
	if ns.frame and ns.frame:IsShown() and (Snap.dirty or (ns.M and ns.M.byId[id])) then
		Snap.Rebuild()
	end
	local M = ns.M
	if not M then
		return
	end
	local left = {}
	for _, q in ipairs(M.quests) do
		if q.id ~= id then
			left[#left + 1] = q
		end
	end
	local pick = Logic.AfterAbandon(order or {}, id, left)
	if pick and M.byId[pick] then
		ns.SelectQuest(pick)
	else
		ns.S.sel = nil
		ns.EnsureSelection()
		ns.OnModel()
	end
end
