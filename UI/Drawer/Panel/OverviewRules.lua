-- Clean Quest Log: the chain panel's tabs, pure rules (no frames): where each step takes you, the route's legs and
-- places, rewards by step, and the Overview's number strip. TrayTabs.lua and TrayLists.lua draw them; tests check them.
local _, ns = ...
local Logic = ns.Logic

local DOT, NDASH = " \194\183 ", "\226\128\147"

local function has(list, v)
	for _, x in ipairs(list) do
		if x == v then
			return true
		end
	end
	return false
end

function Logic.Signed(n)
	return (n > 0 and "+" or "") .. Logic.Fmt(n)
end

function Logic.StepRange(list)
	local n = #list
	if n == 0 then
		return ""
	elseif n == 1 then
		return "Step " .. list[1]
	elseif list[n] - list[1] + 1 == n then
		return "Steps " .. list[1] .. NDASH .. list[n]
	end
	return "Steps " .. table.concat(list, ", ")
end

----------------------------------------
-- Where a step takes you
----------------------------------------
Logic.RAIDS = { [2717] = true, [2159] = true, [2677] = true, [1977] = true, [3429] = true, [3428] = true,
	[3456] = true }

-- The zone most of a step's objectives are in: counts { [zoneID] = weight } (a spawner's zone 1, an area to reach 3);
-- order is first seen (a tie goes to the first). nil with none.
function Logic.TopZone(counts, order)
	local best, bw
	for _, z in ipairs(order or {}) do
		local w = counts[z] or 0
		if w > 0 and (not bw or w > bw) then
			best, bw = z, w
		end
	end
	return best
end

-- Where a step takes you: its objectives' zone (obj), else the dungeon it is filed under (inst), where you hand it in
-- (to), pick it up (from), or its filed zone. Filed is a fallback only: The Missing Diplomat files all 17 steps
-- under Stormwind City.
function Logic.StepAt(c)
	return c.obj or c.inst or c.to or c.from or c.filed
end

----------------------------------------
-- The steps, their legs and places
----------------------------------------
-- Each row's step and its places: placesOf(row) -> { from, at, to } (each { name, k }: k 0 zone, 1 dungeon, 2 raid).
function Logic.ChainSteps(chain, placesOf)
	local out = {}
	for _, r in ipairs(chain and chain.rows or {}) do
		local p = placesOf(r) or {}
		out[#out + 1] = { n = r.step, id = r.id, title = r.title, level = r.level, xp = r.xp, from = p.from, at = p.at,
			to = p.to }
	end
	return out
end

-- A leg each time the chain moves you: { name, k, steps, range, does, state ("done", "cur", "ahead"), only ("hand in",
-- "pick up" or both, for a stop where you only do that), line ("Steps 1-4") }. A step that moves you belongs to both
-- legs it joins. cur: your step. nil with no places.
function Logic.Legs(steps, cur)
	local legs, here, first = {}, nil, {}
	for _, s in ipairs(steps) do
		first[s.n] = first[s.n] or s
		for _, p in ipairs({ s.from or false, s.at or false, s.to or false }) do
			if p and p.name then
				if p.name ~= here then
					legs[#legs + 1] = { name = p.name, k = p.k or 0, steps = { s.n } }
					here = p.name
				elseif not has(legs[#legs].steps, s.n) then
					local l = legs[#legs]
					l.steps[#l.steps + 1] = s.n
				end
			end
		end
	end
	if #legs == 0 then
		return nil
	end
	local curAt = first[cur] and first[cur].at and first[cur].at.name
	local curSet = false
	for _, l in ipairs(legs) do
		local a, b = l.steps[1], l.steps[#l.steps]
		l.range = a == b and tostring(a) or (a .. NDASH .. b)
		l.does = {}
		for _, n in ipairs(l.steps) do
			for _, s in ipairs(steps) do
				if s.n == n and s.at and s.at.name == l.name and not has(l.does, n) then
					l.does[#l.does + 1] = n
				end
			end
		end
		local inCur = has(l.steps, cur)
		if not curSet and inCur and l.name == curAt then
			l.state, curSet = "cur", true
		elseif b < (cur or 0) or (inCur and not curSet) then
			l.state = "done"
		else
			l.state = "ahead"
		end
		if #l.does == 0 then
			local s = first[a]
			l.only = #l.steps > 1 and "hand in, pick up" or (s.to and s.to.name == l.name and "hand in" or "pick up")
		end
		l.line = (#l.steps > 1 and "Steps " or "Step ") .. l.range .. (l.only and DOT .. l.only or "")
	end
	return legs
end

function Logic.ChainPlaces(steps)
	local out, by = {}, {}
	for _, s in ipairs(steps) do
		for _, p in ipairs({ s.from or false, s.at or false, s.to or false }) do
			if p and p.name then
				local e = by[p.name]
				if not e then
					e = { name = p.name, k = p.k or 0, steps = {} }
					by[p.name] = e
					out[#out + 1] = e
				end
				if not has(e.steps, s.n) then
					e.steps[#e.steps + 1] = s.n
				end
			end
		end
	end
	return out
end

----------------------------------------
-- Rewards a step at a time
----------------------------------------
-- A group per row that gives items: { n, id, title, items, kind, nChoice, choice, state ("done", "cur", "ahead" against
-- cur) }. kind (Logic.GiveSplit): "one", "split" (one of the first nChoice, plus the rest), "some" (database items that
-- can't tell: one or more) or nil (one item, or all given). itemsOf(id) -> { items, choose, nChoice, guess } or nil
-- while unknown (Q.PanelItems). Returns the groups, the items' count and whether any step is unknown.
function Logic.RewardGroups(chain, itemsOf, cur)
	local out, count, pending = {}, 0, false
	for _, r in ipairs(chain and chain.rows or {}) do
		local it = itemsOf(r.id)
		if it == nil then
			pending = true
		elseif #(it.items or {}) > 0 then
			local n = r.step
			local choose, fixed = Logic.GiveSplit(it)
			local kind = #choose > 0 and (#fixed > 0 and "split" or "one") or (it.guess and #it.items > 1 and "some")
				or nil
			out[#out + 1] = { n = n, id = r.id, title = r.title, items = it.items, kind = kind, nChoice = #choose,
				choice = kind ~= nil,
				state = n < (cur or 0) and "done" or (n == cur and "cur" or "ahead") }
			count = count + #it.items
		end
	end
	return out, count, pending
end

function Logic.KindWords(g)
	local n = #(g.items or {})
	if g.kind == "one" then
		return "One of"
	elseif g.kind == "split" then
		return "One of " .. g.nChoice .. ", plus " .. (n - g.nChoice)
	elseif g.kind == "some" then
		return "One or more"
	end
end

-- The reward the Overview leads with (the last step's, else the last) and the ones before it. nil, {} if none.
function Logic.LeadReward(groups, total)
	local lead
	for _, g in ipairs(groups) do
		if g.n == total then
			lead = g
			break
		end
	end
	if not lead then
		for _, g in ipairs(groups) do
			if g.n ~= total then
				lead = g
			end
		end
	end
	local before = {}
	for _, g in ipairs(groups) do
		if g ~= lead and g.n ~= total then
			before[#before + 1] = g
		end
	end
	return lead, before
end

-- How many items the steps before the lead give (the Overview's "Earlier rewards" row).
function Logic.AlongCount(before)
	local n = 0
	for _, g in ipairs(before) do
		n = n + #g.items
	end
	return n
end

-- Where the Overview's content ends (tab body units): the steps line, the lead's block, or the Earlier rewards row
-- under it.
function Logic.OverviewLow(lead, along, TB)
	local O = TB.over
	if not lead then
		return TB.top + TB.adv
	end
	local low = TB.top + O.rowY + O.icon + O.foot
	if along > 0 then
		return low + O.after + O.before.icon
	end
	return low
end

-- The chain tabs' height: fitted to the Overview (the strip `lead` under it, its rule, the numbers `gap` from the rule
-- and the foot, room for a foot line `edge`); with Earlier rewards taller than T.h (round 42, 17 Dec 2026: the
-- playground's Showcase grew the panel, the steps list above it giving the room).
function Logic.TabsH(lead, along, T, edge)
	local TB = T.tabs
	local S = TB.over.strip
	return TB.body + Logic.OverviewLow(lead, along, TB) + S.lead + T.rule.h + 2 * S.gap + S.inkH + (edge or 0)
end

-- The lead's heading: "Final reward" when the end gives it, else "Step N reward" (round 42, 17 Dec 2026); no lead: the
-- steps line.
function Logic.LeadLine(lead, total, cur)
	if lead then
		return lead.n == total and "Final reward" or ("Step " .. tostring(lead.n) .. " reward")
	end
	return tostring(total) .. " steps" .. DOT .. "you're on " .. tostring(cur or "?")
end

-- The words beside a reward's icons (round 42, "Just the choice"): "Choose 1 of 3", "Choose 1 of 2, plus 1", "One or
-- more of 3" (the database can't tell), "All 2"; nil for one item.
function Logic.ChoiceWords(g)
	local n = #(g.items or {})
	if n < 2 then
		return nil
	elseif g.kind == "one" then
		return "Choose 1 of " .. n
	elseif g.kind == "split" then
		return "Choose 1 of " .. g.nChoice .. ", plus " .. (n - g.nChoice)
	elseif g.kind == "some" then
		return "One or more of " .. n
	end
	return "All " .. n
end

local SLOT = { INVTYPE_HEAD = "head", INVTYPE_SHOULDER = "shoulders", INVTYPE_CHEST = "chest", INVTYPE_ROBE = "chest",
	INVTYPE_WAIST = "waist", INVTYPE_LEGS = "legs", INVTYPE_FEET = "feet", INVTYPE_WRIST = "wrists",
	INVTYPE_HAND = "hands" }
local ALONE = { INVTYPE_NECK = "Neck", INVTYPE_FINGER = "Ring", INVTYPE_TRINKET = "Trinket", INVTYPE_CLOAK = "Cloak",
	INVTYPE_HOLDABLE = "Off-hand", INVTYPE_SHIELD = "Shield", INVTYPE_BODY = "Shirt", INVTYPE_TABARD = "Tabard",
	INVTYPE_RELIC = "Relic" }
local ONE = { Staves = "Staff", ["Fist Weapons"] = "Fist weapon", Miscellaneous = "Weapon" }

-- One item's type line under its name, from the game's item info (type, subtype, equip slot): "Leather legs",
-- "Ring", "One-handed sword", "Bag", "Ammo pouch"; nil when unknown.
function Logic.ItemKind(itype, sub, loc)
	local s
	if ALONE[loc or ""] then
		s = ALONE[loc]
	elseif itype == "Armor" and SLOT[loc or ""] then
		s = (sub and sub ~= "Miscellaneous") and (sub .. " " .. SLOT[loc]) or SLOT[loc]
	elseif itype == "Weapon" and sub then
		s = ONE[sub] or sub:gsub("([^s])s$", "%1")
	elseif itype == "Quest" or itype == "Recipe" then
		s = itype == "Quest" and "Quest item" or "Recipe"
	else
		s = (sub and sub ~= "" and sub ~= "Miscellaneous" and sub ~= "Junk" and sub ~= "Other") and sub or itype
	end
	if not s or s == "" then
		return nil
	end
	return s:sub(1, 1):upper() .. s:sub(2):lower()
end

----------------------------------------
-- The Overview's number strip
----------------------------------------
-- The boxes, at most 4: XP, Rep (every gain summed; the user, 21 Dec 2026: "a complete total"), Loss (every loss
-- summed, red; never netted off the gains), the dungeons (or zones), Levels. The factions are in the box's hover.
-- o: { xp, rep = { { name, amount } }, places = Logic.ChainPlaces, levels = { lo, hi } }. A box: { key, label, text,
-- icon ("xp", "rep", "Dungeon" or "Raid"), red }.
function Logic.OverviewStrip(o)
	local out = {}
	if o.xp and o.xp > 0 then
		out[#out + 1] = { key = "xp", label = "XP", text = Logic.Fmt(o.xp), icon = "xp" }
	end
	local gain, loss = 0, 0
	for _, e in ipairs(o.rep or {}) do
		gain, loss = gain + math.max(e.amount, 0), loss + math.min(e.amount, 0)
	end
	if gain > 0 then
		out[#out + 1] = { key = "rep", label = "Rep", text = Logic.Signed(gain), icon = "rep" }
	end
	if loss < 0 then
		out[#out + 1] = { key = "loss", label = "Loss", text = Logic.Signed(loss), icon = "rep", red = true }
	end
	local dungeons, zones, raid = {}, {}, false
	for _, p in ipairs(o.places or {}) do
		if (p.k or 0) > 0 then
			dungeons[#dungeons + 1] = p
			raid = raid or p.k == 2
		else
			zones[#zones + 1] = p
		end
	end
	if #dungeons > 0 then
		out[#out + 1] = { key = "dungeons", label = raid and "Instances" or (#dungeons == 1 and "Dungeon" or "Dungeons"),
			text = tostring(#dungeons), icon = "Dungeon", list = dungeons }
	elseif #zones > 0 then
		out[#out + 1] = { key = "zones", label = #zones == 1 and "Zone" or "Zones", text = tostring(#zones), list = zones }
	end
	local lv = o.levels
	if lv and lv[1] then
		out[#out + 1] = { key = "levels", label = "Levels",
			text = lv[1] == lv[2] and tostring(lv[1]) or (lv[1] .. NDASH .. lv[2]) }
	end
	while #out > 4 do
		table.remove(out)
	end
	return out
end

function Logic.ChainLevels(chain)
	local lo, hi
	for _, r in ipairs(chain and chain.rows or {}) do
		if r.level then
			lo = math.min(lo or r.level, r.level)
			hi = math.max(hi or r.level, r.level)
		end
	end
	return lo and { lo, hi } or nil
end

local function sum(widths)
	local tot = 0
	for _, w in ipairs(widths) do
		tot = tot + w
	end
	return tot
end

-- Whether boxes this wide leave less than `least` between them in `room`.
function Logic.StripTight(widths, room, least)
	return sum(widths) + least * (#widths - 1) > room
end

-- Where each box starts: widths[i] wide, `gutter` between, spare room shared by the boxes; too little room: the
-- gutters share what is left. Returns the left edges and the gutter.
function Logic.StripX(widths, room, gutter, x0)
	local n, tot = #widths, sum(widths)
	if n > 1 then
		gutter = math.max(0, math.min(gutter, (room - tot) / (n - 1)))
	end
	local extra = n > 0 and (room - tot - gutter * (n - 1)) / n or 0
	local xs, x = {}, x0 or 0
	for i, w in ipairs(widths) do
		xs[i] = x
		x = x + w + extra + gutter
	end
	return xs, gutter
end
