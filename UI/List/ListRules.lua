-- Clean Quest Log: the list's pure rules, no frames (Logic's list section), so the offline tests can check it
-- exactly. ToggleZone / ToggleAll write the tables UI/List passes.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format, ipairs, pairs = string.format, ipairs, pairs

----------------------------------------
-- List
----------------------------------------
Logic.TYPE_ICON = { Dungeon = "dungeon", PvP = "pvp" } -- TAGI: tags drawn as an icon
-- The list's rows draw only PvP's (and elite's): the level's type letter says dungeon or raid.
local INSTANCE = { Dungeon = true, Raid = true }

local function hit(q, search)
	if search == "" then
		return true
	end
	return (q.title or ""):lower():find(search, 1, true) ~= nil or (q.zone or ""):lower():find(search, 1, true) ~= nil
end
Logic.SearchHit = hit

-- Your zone first (round 41, the user's picks of 21 Dec 2026; decisions/zone-first.md): the zones in the log's order with
-- the headings among `names` (the player's place, town before zone: ns.HereNames) moved to the front, in that order.
-- Returns the order and the set of those headings.
function Logic.HereOrder(zones, names)
	local isZone, pins, order = {}, {}, {}
	for _, z in ipairs(zones) do
		isZone[z] = true
	end
	for _, n in ipairs(names or {}) do
		if isZone[n] and not pins[n] then
			pins[n] = true
			order[#order + 1] = n
		end
	end
	for _, z in ipairs(zones) do
		if not pins[z] then
			order[#order + 1] = z
		end
	end
	return order, pins
end

-- The visible rows. M: { zones = { name, ... } in log order, byZone = { [name] = { quest, ... } } }.
-- S: { q = lower-cased trimmed search, qRaw = as typed, qShut = { [zone] = true }, flt = "ready" to show only quests
-- ready to turn in (zones with none drop out) }. closed: { [zone] = true } for zones the player closed (per character).
-- here (nil: the log's order, as before round 41): { names = the player's place, town first (Logic.HereOrder),
-- empty = the zone to name when none of them is a heading }.
-- Returns rows ({ kind = "zone", zone, open, count } / { kind = "quest", q } / { kind = "none", text }; a row of your
-- zone's block has here = true, and its heading with no quests empty = true and no count), allOn (every zone shown is
-- open: the fold button shows minus) and held (how many rows at the top are your zone's block: the panel, ListHere.lua).
function Logic.Rows(M, S, closed, here)
	local rows, shown, everyOpen = {}, 0, true
	local search = S.q or ""
	local ready = S.flt == "ready"
	local order, pins = M.zones, {}
	if here then
		order, pins = Logic.HereOrder(M.zones, here.names)
		-- nothing of yours in the log: its heading says so (not while searching or on Ready, nor in an empty log)
		local name = here.empty or ""
		if next(pins) == nil and name ~= "" and search == "" and not ready and #M.zones > 0 then
			local on = not closed[name]
			rows[1] = { kind = "zone", zone = name, open = on, here = true, empty = true }
			if on then
				rows[2] = { kind = "none", text = "No quests here", here = true }
			end
		end
	end
	for _, z in ipairs(order) do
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
			local mine = pins[z] or nil
			rows[#rows + 1] = { kind = "zone", zone = z, open = on, count = #qs, here = mine }
			if on then
				for _, q in ipairs(qs) do
					rows[#rows + 1] = { kind = "quest", q = q, here = mine }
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
	local held = 0
	while rows[held + 1] and rows[held + 1].here do
		held = held + 1
	end
	return rows, allOn, held
end

-- The All tab: during a search it opens or shuts every zone for this search; otherwise it opens every zone unless all
-- are open, then shuts them. Changes S.qShut / closed in place.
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

function Logic.ToggleZone(S, closed, zone)
	if (S.q or "") ~= "" then
		S.qShut[zone] = not S.qShut[zone] or nil
	else
		closed[zone] = not closed[zone] or nil
	end
end

-- The letter after a row's level, as CQT 0.10.1's T.TypeLetter (Tracker/Tracker.lua; Questie's style): D dungeon, R raid,
-- + group (Elite); other tags get none. Keyed on Enum.QuestTag; an untagged Elite quest is a group quest; a quest
-- without tagID (an old test fixture) falls back to its tag word.
local TYPE_LETTERS = { [81] = "D", [62] = "R", [88] = "R", [89] = "R", [1] = "+" }
local WORD_LETTERS = { Dungeon = "D", Raid = "R" }

function Logic.TypeLetter(q)
	local id = q.tagID
	if id and id ~= 0 then
		return TYPE_LETTERS[id] or ""
	elseif id == nil and q.tag then
		return WORD_LETTERS[q.tag] or ""
	end
	return q.elite and "+" or ""
end

-- A quest row's title: "[59] Name", with the type letter inside the brackets ("[59D] Name"), and a complete quest's
-- " (Complete)" after the name, as CQT's T.QuestName (`complete` is the game's COMPLETE string).
function Logic.RowTitle(q, complete)
	local name, tag = Logic.RowTitleParts(q, complete)
	return name .. tag
end

-- The same title in two parts, as Blizzard's quest log draws it (QuestLogFrame.lua: the tag is always shown, the name
-- is cut to make room): "[lvl] Name" and " (Complete)" ("" until ready).
function Logic.RowTitleParts(q, complete)
	local name = "[" .. (q.level or 0) .. Logic.TypeLetter(q) .. "] " .. (q.title or "")
	return name, q.ready and (" (" .. (complete or "Complete") .. ")") or ""
end

-- The right column of a quest row: the tag word, hidden where an icon draws it. Dungeon, raid and "Elite" words, the
-- objective count and the quest's XP (17 Dec 2026, decisions/list.md) are gone. Returns text, ready.
function Logic.RightText(q)
	local ready = q.ready and true or false
	local tag = q.tag
	if not tag or INSTANCE[tag] or Logic.TYPE_ICON[tag] then
		return "", ready
	end
	return tag, ready
end

-- The type icons at a row's right: PvP's only (the type letter replaces the instance and group icons; the chain icon
-- has the row's left slot).
function Logic.RowIcons(q)
	if Logic.TYPE_ICON[q.tag or ""] == "pvp" then
		return { "pvp" }
	end
	return {}
end

function Logic.Order(rows)
	local out = {}
	for _, r in ipairs(rows) do
		if r.kind == "quest" then
			out[#out + 1] = r.q.id
		end
	end
	return out
end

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

-- reveal(): the whole-row offset that shows the selected row, `clear` units in from either end (the fades). H is the
-- list's visible height in units.
function Logic.MaxOffset(nRows, H, rowH)
	rowH = rowH or 18
	return max(0, ceil((nRows * rowH - H) / rowH - 1e-9))
end

function Logic.Reveal(rows, sel, offset, H, rowH, clear)
	rowH, clear = rowH or 18, clear or 0
	local idx
	for n, r in ipairs(rows) do
		if r.kind == "quest" and r.q.id == sel then
			idx = n - 1
		end
	end
	if idx then
		local t, b = idx * rowH, (idx + 1) * rowH
		if t < offset * rowH + clear then
			offset = floor((t - clear) / rowH + 1e-9)
		elseif b > offset * rowH + H - clear then
			offset = min(idx, ceil((b - H + clear) / rowH - 1e-9))
		end
	end
	return max(0, min(offset, Logic.MaxOffset(#rows, H, rowH)))
end

-- After an abandon: the next visible quest, else the previous, else the first visible, else the first left.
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
