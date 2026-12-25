-- rows: every setting's one row (Settings/Rows.lua): it can be set somewhere, what it names is there to be done, a change of it is drawn
-- by what the row says, and a name no setting has fails at once; Edit mode's boxes and the settings pages say the same of it.
local SOON = 0.6

local function open(cdb, db)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = db, cdb = cdb or { selected = 6184, drawerWant = true } })
	ns.Show()
	WOW.RunTimers()
	WOW.Advance(1)
	return ns
end

-- { [a setting's name] = its controls' specs }: on the settings pages, in Edit mode's boxes, in the sort panel.
local function set(ns)
	local at = {}
	local function has(spec)
		if spec.field then
			at[spec.field] = at[spec.field] or {}
			table.insert(at[spec.field], spec)
		end
	end
	ns.F.cog:Click()
	for i in ipairs(ns.OPTION_PAGES) do
		ns.F.options.nav[i]:Click()
		WOW.Advance(SOON)
		for _, b in ipairs(ns.Opt.Win.body.box.leaves[i].parts or {}) do
			b:Click()
			WOW.Advance(SOON)
		end
	end
	for _, r in ipairs(ns.Opt.controls) do
		has(r.spec)
	end
	for _, def in pairs(ns.Edit.BOXES) do
		for _, one in ipairs(def.rows or {}) do
			has(ns.Opt.Spec(one))
		end
		if def.tiles then
			has(ns.Opt.Spec(def.tiles))
		end
	end
	ns.F.cog:Click()
	WOW.Advance(1)
	ns.F.sortButton:Click()
	for _, b in ipairs(ns.F.sortPanel.choices) do
		has(b.spec)
	end
	return at
end

T.test("every setting with a name can be set: on a page, in one of Edit mode's boxes or in the sort panel", function()
	local ns = open()
	local at = set(ns)
	for field, p in pairs(ns.SETTINGS) do
		T.ok(not p.label or at[field], field .. " (" .. tostring(p.label) .. ")")
	end
	T.eq(#ns.errors, 0)
end)
-- a size left off its page
T.catches('"headHeight", "zoneGap"', '"headHeight"')

-- The draws a part of the window is made by.
local PARTS = { list = "RenderList", page = "RenderPage", xp = "RenderXP", chain = "RenderDrawer", panel = "RenderChainPanel",
	gives = "RenderGives", buttons = "RenderButtons", rest = "RenderMapBand" }

-- Another value than the one it comes with.
local function another(p)
	if p.bool ~= nil then
		return not p.bool
	elseif p.min then
		return p.default == p.max and p.min or p.max
	elseif p.list then
		return { "raid", "dungeon", "zone", "battleground" }
	end
	for v in pairs(p.choices) do
		if v ~= p.default then
			return v
		end
	end
end

T.test("every setting changed is drawn by what its row names, once; how it goes over is one of the ways there are", function()
	for field, p in pairs(open().SETTINGS) do
		if not p.outside and p.redraw then
			local ns, n = open(), {}
			ns.ShowViewParts("both") -- the list and the page in sight
			for name in p.redraw:gmatch("%a+") do
				local fn = ns[name] and name or PARTS[name]
				T.ok(fn and ns[fn], field .. ": there is no " .. name)
				local real = ns[fn]
				ns[fn] = function(...)
					n[name] = (n[name] or 0) + 1
					return real(...)
				end
			end
			ns.KeepSettings({ [field] = another(p) })
			for name in p.redraw:gmatch("%a+") do
				T.eq(n[name], 1, field .. ": " .. name)
			end
			T.ok(({ lists = 1, chain = 1, steps = 1, medal = 1 })[p.over or "lists"], field .. " goes over by " .. tostring(p.over))
			T.eq(ns.errors[1] and ns.errors[1].msg, nil, field)
		end
	end
end)
-- a setting whose draw there isn't: nothing happens as it is picked
T.catches('dimOthers = { bool = true, redraw = "RenderMarks"', 'dimOthers = { bool = true, redraw = "RenderMark"')

T.test("what a setting comes with is one of its choices, or on its steps; a name no setting has fails at once", function()
	local ns = open()
	for field, p in pairs(ns.SETTINGS) do
		if p.min then
			T.eq(ns.SnapNumber(field, p.default), p.default, field)
		elseif p.choices and not p.outside then
			T.ok(p.choices[p.default], field)
		end
	end
	local ok, why = pcall(ns.Opt.Spec, "zoneHihg")
	T.ok(not ok and tostring(why):find("zoneHihg", 1, true), "it says which")
	T.ok(not pcall(ns.Setting, "zoneHihg"))
	T.eq(ns.Opt.Spec({ "scale", label = "Size" }).label, "Size", "said another way")
	T.eq(ns.SETTINGS.scale.label, "Window size", "there alone")
end)
-- a setting misspelt on a page is a control of nothing
T.catches("if field and not ns.SETTINGS[field] then", "if false then")

T.test("in a box every name is as bright as the next, one that needs something else first too; without it, faint", function()
	local ns = open({ selected = 6184 }, { texHeads = "line" })
	ns.ToggleEdit()
	WOW.Advance(1)
	local seen = {}
	for key, def in pairs(ns.Edit.BOXES) do
		if def.rows then
			local f = ns.Edit.BuildBox(ns.F.edit, def)
			f.was = ns.SettingsNow(f.out)
			f:SetPoint("TOPLEFT")
			f:Show()
			ns.Opt.Refresh()
			for _, r in ipairs(ns.Opt.controls) do
				local row = r:GetParent()
				if row:GetParent() == f and row.label then
					local off = r.cover and r.cover:IsShown()
					T.near(row.label:GetAlpha(), off and 0.45 or 0.9, 1e-6, key .. ": " .. row.label:GetText())
					seen[off and "faint" or r.cover and "can" or "plain"] = true
				end
			end
			f:Hide()
		end
	end
	T.ok(seen.faint and seen.can and seen.plain, "all three")
end)
-- a setting that could be faint stands out from its neighbours
T.catches("row.label:SetAlpha(ok and A.text or A.dim)", "row.label:SetAlpha(ok and 1 or A.dim)")

T.test("a choice pointed at says what it means, the same on its page and in its box", function()
	local ns = open()
	local r = T.Setting(ns, "Text under a step")
	local note = r:GetParent().note
	T.eq(note:GetText(), "What to do there, or which zone it is in")
	for _, w in ipairs({ { "Zone", "Which zone it is in" }, { "Objective", "What to do there" } }) do
		local b = T.Choice(r, w[1])
		WOW.RunScript(b, "OnEnter")
		T.eq(note:GetText(), w[2], w[1])
		WOW.RunScript(b, "OnLeave")
	end
	local box, there = ns.Opt.Spec(ns.Edit.BOXES.map.rows[1]), ns.Opt.Spec(ns.OPTION_PAGES[6].rows[1])
	T.eq(there.label, "Quest icons")
	for i, c in ipairs(there.o) do
		T.eq(box.o[i][3], c[3], c[2])
	end
end)
-- the chain's page says nothing of the choice pointed at
T.catches('{ "todo", "Objective", "What to do there" }', '{ "todo", "Objective" }')
