-- cover: every pair of values of every setting (the picks, switches and sliders of Settings/, Questie there or not) in a
-- few rows, worked out below from the settings themselves; each row goes through one session as a user would: open, another
-- quest, the game's events, the wheel, a search, a chain step picked, the chain shut and opened, a pick and Back, OpenQuest, a
-- select in combat, each page of the settings window, Esc, open again and /cql check. A Lua error anywhere fails the row, and so
-- does a FAIL from /cql check or a setting that doesn't read back as the row set it.
local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }

----------------------------------------
-- The rows
----------------------------------------
-- { { name, its default, its other values ... } ... }: every setting's row (Settings/Rows.lua) but a list's, the player's own order, which
-- has no values to pair, and the one that isn't saved here; and Questie there or not.
local function settings()
	local ns, out = { Logic = {} }, { { "noQuestie", false, true } }
	for _, f in ipairs({ "Core/TextureRules.lua", "Settings/Rows.lua" }) do
		assert(loadfile(CQL_ROOT .. "/" .. f))("CleanQuestLog", ns)
	end
	for name, p in pairs(ns.SETTINGS) do
		local s = {}
		if p.bool ~= nil then
			s = { not p.bool }
		elseif p.min then
			for _, v in ipairs({ p.min, p.max }) do
				s[#s + 1] = v ~= p.default and v or nil
			end
		else
			for v in pairs(p.choices or {}) do
				s[#s + 1] = v ~= p.default and v or nil
			end
			table.sort(s)
		end
		local first = p.default
		if p.bool ~= nil then
			first = p.bool
		end
		table.insert(s, 1, first)
		table.insert(s, 1, name)
		out[#out + 1] = not (p.list or p.outside) and s or nil
	end
	table.sort(out, function(a, b)
		return a[1] < b[1]
	end)
	return out
end

-- The rows, { setting = value } (the defaults left out: the first is all defaults). Each next one starts from a pair no row
-- holds yet; every other setting then takes the value that adds the most new pairs.
local function cover(all)
	local n, left, count, rows, row = #all, {}, 0, {}, {}
	local function key(i, a, j, b)
		return i < j and ((i * 64 + a) * 64 + j) * 64 + b or ((j * 64 + b) * 64 + i) * 64 + a
	end
	local function each(fn) -- fn(a pair's key, its two settings and values) till it returns true
		for i = 1, n do
			for j = i + 1, n do
				for a = 2, #all[i] do
					for b = 2, #all[j] do
						if fn(key(i, a, j, b), i, a, j, b) then
							return
						end
					end
				end
			end
		end
	end
	each(function(k)
		left[k], count = true, count + 1
	end)
	for i = 1, n do
		row[i] = 2
	end
	while true do
		local out = {}
		for i = 1, n do
			if row[i] > 2 then
				out[all[i][1]] = all[i][row[i]]
			end
			for j = i + 1, n do
				local k = key(i, row[i], j, row[j])
				count, left[k] = count - (left[k] and 1 or 0), nil
			end
		end
		rows[#rows + 1] = out
		if count == 0 then
			return rows
		end
		row = {}
		each(function(k, i, a, j, b)
			if left[k] then
				row[i], row[j] = a, b
				return true
			end
		end)
		for t = 1, n do
			local i, best, most = (t + #rows * 7) % n + 1, nil, -1 -- a turn of 7 gives few rows (40 for 37 settings)
			for a = 2, #all[i] do
				local new = 0
				for j = 1, n do
					new = new + (row[j] and j ~= i and left[key(i, a, j, row[j])] and 1 or 0)
				end
				if new > most then
					best, most = a, new
				end
			end
			row[i] = row[i] or best
		end
	end
end
local ROWS = cover(settings())
local SMALL -- a row at the smallest Scale was made

----------------------------------------
-- The sessions
----------------------------------------
local function wheel(root)
	for _, f in ipairs(WOW.frames) do
		if f._scripts and f._scripts.OnMouseWheel and f:IsVisible() then
			local p = f
			while p do
				if p == root then
					return f
				end
				p = p._parent
			end
		end
	end
end

-- One session with a row's settings; returns /cql check's FAIL lines (none: "").
local function session(row)
	local db = { schema = 4 }
	for k, v in pairs(row) do
		if k ~= "noQuestie" then
			db[k] = v
		end
	end
	T.MockLog()
	if not row.noQuestie then
		T.FakeQuestie(TRAY)
	end
	WOW.items[5001] = { name = "Shadowmore's Ring", cached = true, icon = 134400, quality = 3 }
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local w = T.FakeMap()
	local ns = T.Load({ db = db, cdb = { selected = 6184, drawerWant = true } })
	local F = ns.F
	for k, v in pairs(row) do
		if k ~= "noQuestie" then
			T.eq(ns.Setting(k), v, k .. " reads back as set")
		end
	end
	T.eq(ns.MapAreas(), row.noQuestie and "bz" or row.mapAreas or "questie", "the game's areas without Questie")
	WOW.Advance(1.05) -- the warm-up, shut
	ns.Show()
	w.deliver()
	w.deliver()
	WOW.Advance(0.4)
	ns.SelectQuest(2741, true)
	WOW.Advance(0.4)
	if ns.SwapOpen() then
		ns.SwapBack()
		WOW.Advance(0.4)
	end
	ns.SelectQuest(6184, true)
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(0.55)
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.Fire("GET_ITEM_INFO_RECEIVED", 5002, true)
	WOW.Fire("UI_SCALE_CHANGED")
	WOW.NextFrame()
	for _, root in ipairs({ F.list, F.page }) do
		local f = wheel(root)
		if f then
			WOW.RunScript(f, "OnMouseWheel", -1)
		end
	end
	WOW.Advance(0.3)
	if F.search and F.search:IsVisible() then
		F.search._userInput = true
		F.search:SetText("the")
		F.search:SetText("")
		F.search._userInput = false
	end
	WOW.NextFrame()
	if F.chainRows[4] and F.chainRows[4]:IsVisible() then
		F.chainRows[4]:Click()
		WOW.Advance(0.4)
		ns.SetChainView("rewards")
		WOW.Advance(0.4)
		ns.SetChainView("steps")
	end
	if ns.HasChain() then
		ns.HideChain()
		WOW.Advance(0.4)
		ns.ShowChain()
		WOW.Advance(0.4)
	end
	ns.PickQuest(6184) -- its page in the list's place, then Back
	WOW.Advance(0.4)
	ns.SwapBack()
	WOW.Advance(0.4)
	ns.OpenQuest(2741)
	WOW.Advance(0.4)
	WOW.EnterCombat()
	ns.SelectQuest(6184, true)
	WOW.Advance(0.2)
	WOW.LeaveCombat()
	WOW.Advance(0.2)
	ns.ToggleOptions()
	for i = 1, #ns.OPTION_PAGES do
		F.options.nav[i]:Click()
		WOW.Advance(0.1)
	end
	WOW.PressEscape()
	WOW.Advance(0.2)
	T.eq(ns.frame:IsShown(), false, "Esc shut the window")
	ns.Show()
	w.deliver()
	WOW.Advance(0.4)
	T.eq(ns.S.sel, 6184, "open again on the quest selected in combat")
	T.eq(ns.lastError, nil, "no error inside the game's selection")
	local out, count = ns.CheckLines(6184)
	local fails = {}
	for _, l in ipairs(out) do
		l = l:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		if l:find("FAIL", 1, true) then -- every FAIL, at every Scale: the pixel line allows for it (App/Check.lua)
			fails[#fails + 1] = l
		end
	end
	WOW.PressEscape()
	WOW.Advance(0.2)
	return table.concat(fails, " / "), count
end

for i, row in ipairs(ROWS) do
	local set = {}
	for k, v in pairs(row) do
		set[#set + 1] = k .. " " .. tostring(v)
	end
	table.sort(set)
	T.test(("settings cover, row %d of %d: a whole session with no error, /cql check passing"):format(i, #ROWS),
		function()
		local ok, err, count = pcall(session, row)
		if not ok then
			error(tostring(err) .. " (the row: " .. (i == 1 and "the defaults" or table.concat(set, ", ")) .. ")", 0)
		end
		local with = i == 1 and "the defaults" or table.concat(set, ", ")
		T.eq(count, 0, "/cql check's fail count, with " .. with .. " (" .. err .. ")")
		T.eq(err, "", "/cql check, with " .. with)
	end)
	if row.scale == 80 and not SMALL then
		SMALL = true
		-- the window drawn at 100% with the Scale at 80%
		T.catches("return 1 / L.k * (v or", 'return 1 / L.k * (ns.Setting("scale") == 80 and 100 or')
	end
end

-- Every field Reset to defaults clears (ns.ResetSettings) is in the rows, but the look and its changes (colours alone, drawn in
-- every look by tests/test_colours.lua) and the groups' own order, a list (tests/test_sort.lua).
T.test("the rows hold every setting", function()
	local ns = T.Load()
	local db, fields = ns.db, {}
	ns.db = setmetatable({}, { __index = db, __newindex = function(_, k, v)
		if v == nil then
			fields[#fields + 1] = k
		end
		db[k] = v
	end })
	ns.ResetSettings()
	ns.db = db
	for i = #fields, 1, -1 do
		if fields[i] == "look" or fields[i] == "lookTweaks" or fields[i] == "questNames" or fields[i] == "questOwn" or fields[i] == "sortMine" then
			table.remove(fields, i)
		end
	end
	table.sort(fields)
	T.ok(#fields > 15, "fixture: the settings found")
	local missing = {}
	for _, name in ipairs(fields) do
		local found = false
		for _, row in ipairs(ROWS) do
			found = found or row[name] ~= nil
		end
		if not found then
			missing[#missing + 1] = name
		end
	end
	T.eq(table.concat(missing, ", "), "", "in no row")
end)
-- a setting that is reset with the others and in none of Settings/'s lists
T.catches("ns.ResetLook(page and page.look)", "ns.db.listBold = nil\n\t\t\tns.ResetLook(page and page.look)")
