-- Clean Quest Log: the list's pure rules, no frames (Logic's list section, PLAN.md 4.1, 4.5): a port of the mock's
-- script (index.html: rowHTML 557, renderList 567, reveal 584, select 693, the list keys 714, All 722, search 727,
-- abandon 765), so the offline tests can check it exactly. ToggleZone / ToggleAll write the tables UI/List passes.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

local ceil, max, min = math.ceil, math.max, math.min
local format, ipairs, pairs = string.format, ipairs, pairs

------------------------------------------------------------------------------------------------------------------------
-- List (renderList 567, rowHTML 557)
------------------------------------------------------------------------------------------------------------------------
Logic.TYPE_ICON = { Dungeon = "dungeon", PvP = "pvp" } -- TAGI: tags drawn as an icon when the icons idea is on

local function hit(q, search)
	if search == "" then
		return true
	end
	return (q.title or ""):lower():find(search, 1, true) ~= nil or (q.zone or ""):lower():find(search, 1, true) ~= nil
end
Logic.SearchHit = hit

-- The visible rows. M: { zones = { name, ... } in log order, byZone = { [name] = { quest, ... } } }.
-- S: { q = lower-cased trimmed search, qRaw = trimmed search as typed, qShut = { [zone] = true }, flt = "ready" to
-- show only quests ready to turn in (the list header's Ready tab; zones with none drop out, like a search's) }.
-- closed: { [zone] = true } for zones the player closed (per character; also used under the Ready tab).
-- Returns rows ({ kind = "zone", zone, open, count } / { kind = "quest", q } / { kind = "none", text }) and allOn
-- (what the All tab's icon shows: minus when every zone shown is open).
function Logic.Rows(M, S, closed)
	local rows, shown, everyOpen = {}, 0, true
	local search = S.q or ""
	local ready = S.flt == "ready"
	for _, z in ipairs(M.zones) do
		local qs = {}
		for _, q in ipairs(M.byZone[z] or {}) do
			if hit(q, search) and (q.ready or not ready) then
				qs[#qs + 1] = q
			end
		end
		if (search == "" and not ready) or #qs > 0 then
			shown = shown + 1
			local on
			if search ~= "" then
				on = not S.qShut[z]
			else
				on = not closed[z]
			end
			if not on then
				everyOpen = false
			end
			rows[#rows + 1] = { kind = "zone", zone = z, open = on, count = #qs }
			if on then
				for _, q in ipairs(qs) do
					rows[#rows + 1] = { kind = "quest", q = q }
				end
			end
		end
	end
	local allOn
	if search ~= "" then
		allOn = shown > 0 and next(S.qShut) == nil
		if shown == 0 then
			rows = { { kind = "none", text = format('No quests match "%s"', S.qRaw or search) } }
		end
	else
		allOn = shown > 0 and everyOpen
		if #M.zones == 0 then
			rows = { { kind = "none", text = "Your quest log is empty" } }
		elseif shown == 0 then -- the Ready tab with nothing ready
			rows = { { kind = "none", text = "Nothing is ready to turn in" } }
		end
	end
	return rows, allOn
end

-- The All tab: during a search it opens or shuts every zone for this search; otherwise it opens every zone unless
-- all are open, then shuts them all. Changes S.qShut / closed in place.
function Logic.ToggleAll(M, S, closed, rows)
	if (S.q or "") ~= "" then
		if next(S.qShut) ~= nil then
			for z in pairs(S.qShut) do
				S.qShut[z] = nil
			end
		else
			for _, r in ipairs(rows) do
				if r.kind == "zone" then
					S.qShut[r.zone] = true
				end
			end
		end
		return
	end
	local all = #M.zones > 0
	for _, z in ipairs(M.zones) do
		if closed[z] then
			all = false
		end
	end
	for _, z in ipairs(M.zones) do
		closed[z] = all or nil
	end
end

-- A zone header click: during a search it toggles the zone for this search only.
function Logic.ToggleZone(S, closed, zone)
	if (S.q or "") ~= "" then
		S.qShut[zone] = not S.qShut[zone] or nil
	else
		closed[zone] = not closed[zone] or nil
	end
end

-- The right column of a quest row (rowHTML): "+XP" when ready with XP, else "n/m" for exactly one goal with m > 1,
-- else the tag word (or "Elite"), hidden when the icons idea draws it as an icon. Returns text, ready.
function Logic.RightText(q, iconsOn)
	local ready = q.ready and true or false
	local g = q.goals
	local r = ""
	if ready and (q.xp or 0) > 0 then
		r = "+" .. Logic.Fmt(q.xp)
	elseif g and #g == 1 and (g[1].need or 0) > 1 then
		r = g[1].have .. "/" .. g[1].need
	end
	if r ~= "" then
		return r, ready
	end
	local w = q.tag or (q.elite and "Elite") or ""
	local iconed = Logic.TYPE_ICON[q.tag or ""] or (not q.tag and q.elite)
	if w ~= "" and iconed and iconsOn then
		return "", ready
	end
	return w, ready
end

-- The type icons of a row, left to right (rowHTML): the tag's icon, elite, chain.
function Logic.RowIcons(q, hasChain)
	local out = {}
	local ti = Logic.TYPE_ICON[q.tag or ""]
	if ti then
		out[#out + 1] = ti
	end
	if q.elite then
		out[#out + 1] = "elite"
	end
	if hasChain then
		out[#out + 1] = "chain"
	end
	return out
end

-- The visible quest IDs in row order.
function Logic.Order(rows)
	local out = {}
	for _, r in ipairs(rows) do
		if r.kind == "quest" then
			out[#out + 1] = r.q.id
		end
	end
	return out
end

-- Up / Down (the list's keydown handler): one visible quest row, clamped at the ends.
function Logic.Move(rows, sel, dir)
	local order = Logic.Order(rows)
	if #order == 0 then
		return nil
	end
	local i = -1
	for n, id in ipairs(order) do
		if id == sel then
			i = n - 1
		end
	end
	i = max(0, min(#order - 1, i + dir))
	return order[i + 1]
end

-- reveal(): the whole-row offset that shows the selected row. H is the list's visible height in units.
function Logic.MaxOffset(nRows, H, rowH)
	rowH = rowH or 18
	return max(0, ceil((nRows * rowH - H) / rowH - 1e-9))
end

function Logic.Reveal(rows, sel, offset, H, rowH)
	rowH = rowH or 18
	local idx
	for n, r in ipairs(rows) do
		if r.kind == "quest" and r.q.id == sel then
			idx = n - 1
		end
	end
	if idx then
		local t, b = idx * rowH, (idx + 1) * rowH
		if t < offset * rowH then
			offset = idx
		elseif b > offset * rowH + H then
			offset = ceil((b - H) / rowH - 1e-9)
		end
	end
	return max(0, min(offset, Logic.MaxOffset(#rows, H, rowH)))
end

-- After an abandon (pyes): next visible, else previous, else the first visible, else the first quest left.
-- order: the visible quest IDs remembered at Accept; remaining: the quests still in the log, in log order.
function Logic.AfterAbandon(order, id, remaining)
	local i
	for n, x in ipairs(order) do
		if x == id then
			i = n
		end
	end
	local pick
	if i then
		pick = order[i + 1] or order[i - 1]
	else
		pick = order[1]
	end
	if pick == id then
		pick = nil
	end
	if pick == nil and remaining and remaining[1] then
		pick = remaining[1].id or remaining[1]
	end
	return pick
end
