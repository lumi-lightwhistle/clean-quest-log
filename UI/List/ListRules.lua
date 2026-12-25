-- Clean Quest Log: the list's pure rules, no frames (Logic's list section), so the offline tests can check it
-- exactly. ToggleZone / ToggleAll write the tables UI/List passes.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

local floor, max, min = math.floor, math.max, math.min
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
	return Logic.Lower(q.title):find(search, 1, true) ~= nil or Logic.Lower(q.zone):find(search, 1, true) ~= nil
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

local NONE_READY = "Nothing is ready to turn in"

-- What your zone's card says with nothing to list under its name: on Ready, that nothing is ready anywhere (`shown`
-- zones have something) or how many of its quests aren't yet.
local function nothingHere(M, pins, shown)
	local n = 0
	for z in pairs(pins) do
		n = n + #(M.byZone[z] or {})
	end
	if shown == 0 then
		return NONE_READY
	end
	return n > 0 and format("Nothing ready yet, %d in progress", n) or "No quests here right now"
end

-- The visible rows. M: { zones = { name, ... } in log order, byZone = { [name] = { quest, ... } } }.
-- S: { q = lower-cased trimmed search, qRaw = as typed, qShut = { [zone] = true }, flt = "ready" to show only quests
-- ready to turn in (zones with none drop out) }. closed: { [zone] = true } for zones the player closed (per character).
-- here (nil: the log's order, as before round 41): { names = the player's place, town first (Logic.HereOrder),
-- empty = the zone to name when none of them shows }: your zone's card always shows, bar in a search or an empty log.
-- Returns rows ({ kind = "zone", zone, open, count } / { kind = "quest", q } / { kind = "none", text, zone = your zone's name on its card }; a row of your
-- zone's block has here = true, and its heading with nothing to list empty = true and no count; a heading right under another
-- zone's quests: below = true), allOn (Logic.AllOpen) and held (how many rows at the top are your zone's block: the panel,
-- ListHere.lua).
-- sort (nil: the game's order): how the player sorts it, { groups, kind, hard, ready } (SortRules.lua); your zone's block goes
-- before any of it.
function Logic.Rows(M, S, closed, here, sort)
	local rows, shown = {}, 0
	local search = S.q or ""
	local ready = S.flt == "ready"
	local order, pins = sort and sort.groups and Logic.SortZones(M.zones, sort.groups, sort.kind) or M.zones, {}
	if here then
		order, pins = Logic.HereOrder(order, here.names)
	end
	for _, z in ipairs(order) do
		local qs = {}
		for _, q in ipairs(M.byZone[z] or {}) do
			if hit(q, search) and (q.ready or not ready) then
				qs[#qs + 1] = q
			end
		end
		if sort then
			Logic.SortHeading(qs, sort)
		end
		if (search == "" and not ready) or #qs > 0 then
			shown = shown + 1
			local on
			if search ~= "" then
				on = not S.qShut[z]
			else
				on = not closed[z]
			end
			local mine = pins[z] or nil
			local over = rows[#rows]
			local below = not mine and over and over.kind == "quest" and not over.here or nil
			rows[#rows + 1] = { kind = "zone", zone = z, open = on, count = #qs, here = mine, below = below }
			if on then
				for _, q in ipairs(qs) do
					rows[#rows + 1] = { kind = "quest", q = q, here = mine }
				end
			end
		end
	end
	local name = here and here.empty or ""
	if name ~= "" and search == "" and #M.zones > 0 and not (rows[1] and rows[1].here) then
		local on = not closed[name]
		if on then
			table.insert(rows, 1, { kind = "none", text = nothingHere(M, pins, shown), here = true, zone = name })
		end
		table.insert(rows, 1, { kind = "zone", zone = name, open = on, here = true, empty = true })
	end
	if #rows == 0 then -- (on Ready: with your zone's card off)
		rows[1] = { kind = "none", text = search ~= "" and format('No quests match "%s"', S.qRaw or search)
			or #M.zones == 0 and "Your quest log is empty" or NONE_READY }
	end
	local held = 0
	while rows[held + 1] and rows[held + 1].here do
		held = held + 1
	end
	if held > 0 then -- the headings your card starts with and, folded, ends with: their maps have its corners
		rows[1].cap, rows[held].foot = true, rows[held].kind == "zone" or nil
	end
	return rows, Logic.AllOpen(rows), held
end

-- Whether every heading shown is open: the fold button shows a minus, and shuts them. No heading: no.
function Logic.AllOpen(rows)
	local any = false
	for _, r in ipairs(rows) do
		if r.kind == "zone" then
			if not r.open then
				return false
			end
			any = true
		end
	end
	return any
end

-- Every zone opened (open) or shut: the ones shown (your card's with no quests too), for this search alone while there is one; else
-- all of the log's with them. Changes S.qShut / closed in place.
function Logic.ToggleAll(M, S, closed, rows, open)
	local search = (S.q or "") ~= ""
	local shut = search and S.qShut or closed
	for _, r in ipairs(rows) do
		if r.kind == "zone" then
			shut[r.zone] = not open or nil
		end
	end
	for _, z in ipairs(search and {} or M.zones) do
		shut[z] = not open or nil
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

-- A quest row's title whole, for its tooltips: "[59] Name", with the type letter inside the brackets ("[59D] Name"), and
-- a complete quest's " (Complete)" after the name, as CQT's T.QuestName (`complete` is the game's COMPLETE string).
function Logic.RowTitle(q, complete)
	local level, name, tag = Logic.RowTitleParts(q, complete)
	return level .. " " .. name .. tag
end

-- The same in the row's three parts: "[lvl]" (its own column), "Name" and " (Complete)" ("" until ready); as in
-- Blizzard's quest log (QuestLogFrame.lua) the tag is always shown and the name cut to make room.
function Logic.RowTitleParts(q, complete)
	local level = "[" .. (q.level or 0) .. Logic.TypeLetter(q) .. "]"
	return level, q.title or "", q.ready and (" (" .. (complete or "Complete") .. ")") or ""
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

-- What a row stands for, as a key: its kind and quest or zone.
function Logic.RowKey(r)
	return r and (r.kind .. ":" .. tostring(r.q and r.q.id or r.zone or r.text)) or nil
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

-- A row's height: a zone's heading G.h (one in a picture or the sort panel its own, r.h), any other `rowH`.
function Logic.RowH(r, G, rowH)
	return r.kind == "zone" and (r.h or G.h) or rowH
end

-- v on the nearest whole `snap` (nil: as it is).
function Logic.Snap(v, snap)
	return snap and floor(v / snap + 0.5) * snap or v
end

-- Where each row starts, in units down the list, and where the last one ends: `lead` over the first; `G.above` over
-- a heading after a folded one, `G.after` over one after a quest and `G.below` under each before its first quest, but `gap` over the one after the first `n` rows (your zone's block: its line has that room).
-- G.snap: each heading starts on a whole one, so its name and the lines round it are drawn alike however many quests are over it.
function Logic.RowTops(rows, G, rowH, lead, n, gap)
	local tops, y = {}, lead
	for i, r in ipairs(rows) do
		if i > 1 and i == n + 1 then
			y = y + gap
		elseif i > 1 then
			local folded = rows[i - 1].kind == "zone"
			y = y + (r.kind == "zone" and (folded and G.above or G.after) or folded and G.below or 0)
		end
		if r.kind == "zone" then
			y = Logic.Snap(y, G.snap)
		end
		tops[i] = y
		y = y + Logic.RowH(r, G, rowH)
	end
	return tops, y
end

-- The first row in view at `pos`: the last one that starts at or over it (its foot, or the room under it, shows).
function Logic.FirstRow(tops, pos)
	local lo, hi = 1, max(1, #tops)
	while lo < hi do
		local mid = floor((lo + hi + 1) / 2)
		if tops[mid] <= pos then
			lo = mid
		else
			hi = mid - 1
		end
	end
	return lo
end

-- reveal(): the scroll `pos` moved as little as shows the row from top to foot, `clear` units in from either end (the
-- fades); `H` the list's visible height, `last` the furthest it goes.
function Logic.Reveal(pos, top, foot, H, clear, last)
	if top < pos + clear then
		pos = top - clear
	elseif foot > pos + H - clear then
		pos = foot - H + clear
	end
	return max(0, min(pos, last))
end

-- Where the list goes as a zone opens (its heading's top, its last quest's foot): as little as shows all of it `clear` in
-- from either end, as above; one too tall for that: from its heading on.
function Logic.RevealZone(pos, top, foot, H, clear, last)
	return max(0, min(max(pos, foot - H + clear), top - clear, last))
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
