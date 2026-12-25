-- Clean Quest Log: the selection and the moves that change it: click, Up / Down, search, All,
-- OpenQuest's reveal, the saved selection, and the next quest after an abandon. The row menu: RowMenu.lua.
local _, ns = ...
local F = ns.F
local Logic = ns.Logic

----------------------------------------
-- Selection and the moves that change it
----------------------------------------
-- The page re-opens (top, faded in), the chain pane follows (picked step let go), the row is revealed. opened: the player opened or
-- stepped to this quest, so Auto-open chains, when on, opens its chain (UI/Drawer/Pane/ChainState.lua).
local function select(id, opened)
	local S = ns.S
	local changed = id ~= S.sel
	if changed then
		ns.Questie.Recheck(id)
	end
	S.sel = id
	ns.SetPick(nil, not changed and S.panel.obj or nil, nil) -- the same quest asked for again: its turn-in's mark stays
	ns.SaveSelected(id)
	if opened then
		ns.AutoOpenChain()
	end
	if ns.frame and ns.frame:IsShown() then
		ns.Redraw({ list = "reveal", page = changed and "new" or "top", chain = true, buttons = true })
	end
end

-- The player selects a quest: a view lent to the settings goes on as theirs. opened: they opened it (ns.PickQuest) or stepped to it, not
-- only had it selected on the way (the Ready tab, the menu's Abandon). Returns true when it is the selection afterwards.
function ns.SelectQuest(id, force, opened)
	local M, other = ns.M, id ~= ns.S.sel or ns.Lent("example") ~= nil
	if not (M and id and M.byId[id]) then
		return false
	end
	if other then
		ns.TakeView()
	end
	if other or force then
		select(id, opened)
	end
	return true
end

-- Quest `id` selected without a draw, nothing saved: a view lent (UI/Frame/Lend.lua).
function ns.ShowSelected(id)
	if id ~= ns.S.sel then
		ns.S.sel = id
		ns.Questie.Recheck(id)
	end
end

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

-- The saved selection, restored at login (App/Boot.lua).
function ns.RestoreSelection()
	ns.S.sel = ns.cdb.selected
end

function ns.RevealZone(zone)
	ns.cdb.closed[zone] = nil
end

-- Up / Down: the next quest among the rows shown; then a search goes, as when a quest is opened (the user, 22 Dec 2026).
function ns.MoveSelection(dir)
	local id = not ns.ListKit.Sampled() and Logic.Move(ns.rows or {}, ns.S.sel, dir)
	if id and id ~= ns.S.sel then
		ns.AsOne("up and down", function()
			ns.SelectQuest(id, nil, true)
			ns.CloseSearch()
		end)
	end
end

-- The search box: trimmed, lower-cased; a new search forgets the zones shut for the old one. With a search the list
-- goes to the top; without one the selected row is revealed.
function ns.SetSearch(text)
	local S = ns.S
	local raw = (text or ""):match("^%s*(.-)%s*$")
	if raw == "" and S.q == "" then
		return -- no search before or after: the list stays where it is scrolled
	end
	S.qRaw = raw
	S.q = Logic.Lower(raw)
	wipe(S.qShut)
	if S.q ~= "" then
		S.listPos = 0
	end
	ns.Redraw({ list = S.q ~= "" or "reveal" })
end

function ns.ClearSearch()
	if F.search and (F.search:GetText() or "") ~= "" then
		F.search:SetText("")
	end
	if (ns.S.q or "") ~= "" then
		ns.SetSearch("")
	end
end

-- The list header's tabs: "all" or "ready". Choosing Ready when the selected quest isn't ready selects the first ready one in the order
-- the list is sorted in, the game's or the player's (none ready: the selection stays and the list says so). The list goes to the top,
-- then reveals.
function ns.SetFilter(flt)
	local S, M = ns.S, ns.M
	flt = flt == "ready" and "ready" or "all"
	if (S.flt or "all") == flt then
		return
	end
	S.flt = flt
	S.listPos = 0
	local first -- in the order the list has them
	if flt == "ready" and M and not (S.sel and M.byId[S.sel] and M.byId[S.sel].ready) then
		for _, r in ipairs(Logic.Rows(M, { q = "", qShut = {}, flt = "ready" }, {}, nil, ns.Sorting())) do
			first = first or r.kind == "quest" and r.q.id
		end
	end
	if not (first and ns.SelectQuest(first)) then
		ns.Redraw({ list = "reveal" })
	end
end

-- Every zone opened (true) or shut (false); nil: the other of what the list shows, the fold button's. Not the settings' example's.
function ns.ToggleAll(open)
	local rows = ns.rows or {}
	if not ns.M or ns.ListKit.Sampled() then
		return
	elseif open == nil then
		open = not Logic.AllOpen(rows)
	end
	Logic.ToggleAll(ns.M, ns.S, ns.cdb.closed, rows, open)
	ns.Redraw({ list = "reveal" })
end

-- After a confirmed abandon: the next visible quest, else the previous, else the first visible, else the first left.
local function nextAfter(order, id)
	local Snap = ns.Snapshot
	if ns.frame and ns.frame:IsShown() and (Snap.dirty or (ns.M and ns.M.byId[id])) then
		Snap.Refresh()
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
		select(pick) -- (not their move: a view lent stays lent)
	else
		ns.S.sel = nil
		ns.EnsureSelection()
		ns.OnModel()
	end
end

function ns.AfterAbandon(order, id)
	ns.AsOne("abandon", nextAfter, order, id)
end
