-- rows: every setting's one row (Settings/Rows.lua): it can be set somewhere, what it names is there to be done, a change of it is drawn
-- by what the row says, and a name no setting has fails at once.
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

-- { [a setting's name] = its controls' specs }: on the settings pages, in the sort panel.
local function set(ns)
	local at = {}
	local function has(spec)
		if spec.field then
			at[spec.field] = at[spec.field] or {}
			table.insert(at[spec.field], spec)
		end
	end
	ns.F.cog:Click()
	for _, P in ipairs(ns.OPTION_PAGES) do
		T.SettingsPage(ns, P.name)
	end
	for _, r in ipairs(ns.Opt.controls) do
		if r.spec then
			has(r.spec)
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

T.test("every setting with a name can be set: on a page or in the sort panel", function()
	local ns = open()
	local at = set(ns)
	for field, p in pairs(ns.SETTINGS) do
		T.ok(not p.label or at[field], field .. " (" .. tostring(p.label) .. ")")
	end
	T.eq(#ns.errors, 0)
end)
-- a size left off its page
T.catches('rows({ "headText", "headHeight", "zoneGap" })', 'rows({ "headText", "headHeight" })')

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
