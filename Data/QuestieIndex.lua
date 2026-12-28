-- Clean Quest Log: Questie's data turned round (what a quest gives, what comes after it): an index read from every item or quest it has,
-- a slice a frame, once for each build of QuestieDB, and kept as text (ns.SaveQuestIndex). Extends ns.Questie.
local _, ns = ...
local Q = ns.Questie

----------------------------------------
-- An index
----------------------------------------
local BUDGET = 2 -- ms a frame
local all = {}

-- The build of QuestieDB an index is made from, and how (rev); nil when it doesn't say: then none is kept.
local function made(rev)
	local version = Q.Toc("QuestieDB", "Version")
	return version and version .. " " .. (Q.Toc("QuestieDB", "X-BUILD-COMMIT") or "") .. (rev or "")
end

-- spec: { name (of its errors), kind ("Item", "Quest"), save (its key in the settings), read(get, id, add), told(), rev (another
-- one once `read` reads otherwise: one kept from before is not used) }. read is given
-- each ID: get(id, field) reads one, add(key, id) puts an ID under a key. told: it is all read, or not to be had. Returns { For(key) ->
-- { id, ... } (maybe empty) once it is there, nil while it builds or can't be had; Pending() -> For may still answer; State() -> nil,
-- "building", "ready" or "none" (no such reader); Reset() }. For starts it. The text: ";key:id,id;" for each key, read as it is asked for.
function Q.NewIndex(spec)
	-- lists: the keys read so far; while it builds: ids, i, and gives, the text of each key
	local index, out = { lists = {} }, {}
	all[#all + 1] = out

	local function reader()
		local lib = Q.Lib()
		local e = lib and lib[spec.kind]
		if type(e) == "table" and type(e.Get) == "function" and type(e.GetAllIds) == "function" then
			return e
		end
		return nil
	end

	local function add(key, id)
		local gives = index.gives
		gives[key] = gives[key] and gives[key] .. "," .. id or tostring(id)
	end

	local function step()
		local e = reader()
		if not e then
			index.state = "none"
			return true
		end
		if not index.ids then
			local ok, ids = ns.CallOut("Questie", e.GetAllIds)
			if not ok or type(ids) ~= "table" then
				index.state = "none"
				return true
			end
			index.ids, index.i, index.gives = ids, 0, {}
		end
		local function get(id, field)
			return Q.Get(e, id, field)
		end
		local ids, n, t0 = index.ids, #index.ids, debugprofilestop()
		while index.i < n do
			index.i = index.i + 1
			spec.read(get, ids[index.i], add)
			if index.i % 50 == 0 and debugprofilestop() - t0 >= BUDGET then
				break
			end
		end
		if index.i < n then
			return false
		end
		local text = {}
		for key, list in pairs(index.gives) do
			text[#text + 1] = key .. ":" .. list
		end
		index.state, index.text, index.ids, index.gives = "ready", ";" .. table.concat(text, ";") .. ";", nil, nil
		ns.SaveQuestIndex(spec.save, made(spec.rev), index.text)
		return true
	end

	local building = ns.EachFrame(spec.name, function()
		if not step() then
			return true
		end
		spec.told()
	end, function() -- after an error (ST1): no index, as with no reader (one built kept: the draw failed)
		if index.state == "building" then
			index.state, index.ids = "none", nil
			spec.told()
		end
	end)

	-- The kept index, when this QuestieDB made it; else it is built.
	local function start()
		local kept, now = ns.db[spec.save], made(spec.rev)
		if kept and kept.made == now then
			index.state, index.text = "ready", kept.text
			return
		end
		index.state = "building"
		building:Go()
	end

	function out.For(key)
		if index.state == nil and Q.Ready() then
			if reader() then
				start()
			else
				index.state = "none"
			end
		end
		if index.state ~= "ready" then
			return nil
		end
		local list = index.lists[key]
		if not list then
			list = {}
			local _, at = index.text:find(";" .. key .. ":", 1, true)
			for id in (at and index.text:match("^[%d,]+", at + 1) or ""):gmatch("%d+") do
				list[#list + 1] = tonumber(id)
			end
			table.sort(list) -- (Questie names them in any order)
			index.lists[key] = list
		end
		return list
	end

	function out.Pending()
		return index.state == "building" or index.state == nil and Q.Loaded() and not Q.Ready()
	end

	function out.State()
		return index.state
	end

	function out.Reset()
		if index.state ~= "building" then
			index.state, index.text, index.ids, index.lists = nil, nil, nil, {}
		end
	end
	return out
end

-- Every index dropped: Questie's data is in, or may be another (Q.Forget).
function Q.ResetIndexes()
	for _, index in ipairs(all) do
		index.Reset()
	end
end
