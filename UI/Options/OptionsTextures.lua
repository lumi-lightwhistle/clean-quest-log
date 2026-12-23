-- Clean Quest Log: Settings > Textures (the textures round, the user's picks of 23 Dec 2026,
-- docs/decisions/panel-texture.md): the background of each part of the log. At the top the log in small with its parts to
-- click (OptionsLogPlan.lua); under it the picked part's own choices, as pictures of the real thing (OptionsTexture.lua), and
-- its own sliders. Each part's picks are its own (Settings/Textures.lua). Rows of the usual kinds, one panel a part, made
-- when it is first picked.
local _, ns = ...
local U = ns.U
local K = ns.Opt
local Logic = ns.Logic

----------------------------------------
-- A part's rows
----------------------------------------
-- A slider of a part: its own strength or darkness.
local function slider(part, what, label, note, gate, needs)
	local n = ns.NUMS[Logic.TEX_FIELDS[part.key][what]]
	return { kind = "slider", label = label, note = note, light = part.light, bare = true, unit = "%", min = n.min, max = n.max, step = n.step,
		gate = gate, needs = needs, get = function()
			return ns.Tex(part.key, what)
		end, set = function(v)
			ns.SetTex(part.key, what, v)
		end }
end

local function pictures(part, what, o, pic, gate, needs)
	return { kind = "textures", part = part.key, what = what, o = o, pic = pic, light = part.light, gate = gate, needs = needs }
end

-- Whether the part has a texture picked at all.
local function drawn(part)
	return function()
		return Logic.TexDraws(ns.Tex(part.key, "look"))
	end
end

local function panelRows(part)
	return { { rows = { pictures(part, "look", Logic.TEX_LOOKS, "panel"),
		slider(part, "strong", "Strength", "How clearly the texture shows", drawn(part), "Pick Collections or Deep book to use this"),
		slider(part, "dark", "Darker", "Darkens the background, never the words on it") } } }
end

local function footRows(part)
	local needs = "Pick a picture above to use this"
	return { { rows = { pictures(part, "look", Logic.TEX_FOOTS, "foot") } },
		{ t = "How it sits in the background", rows = { pictures(part, "finish", Logic.FOOT_FINISHES, "foot", drawn(part), needs) } },
		{ t = "Its colour", rows = { pictures(part, "shade", Logic.FOOT_SHADES, "foot", drawn(part), needs),
			slider(part, "strong", "Strength", "How clearly the picture shows", drawn(part), needs) } } }
end

----------------------------------------
-- The parts, from the top of the window down
----------------------------------------
-- key: Logic.TEX_FIELDS'; light: the part of the log lit (OptionsDock.lua); small: it lies on another part; note: beside its
-- name; says: what it has picked, in the list of names.
local function named(key, choices)
	return function()
		local v = ns.Tex(key, "look")
		for _, c in ipairs(choices) do
			if c[1] == v then
				return c[2]
			end
		end
	end
end

local PARTS = {
	{ key = "title", name = "Title bar", note = "The strip along the window's top", choices = Logic.TEX_TITLES, rows = function(p)
		return { { rows = { pictures(p, "look", Logic.TEX_TITLES, "bar"),
			slider(p, "strong", "Strength", "How clearly the stone shows", drawn(p), "Pick Collections or Sandstone to use this"),
			slider(p, "dark", "Darker", "Darkens the stone", drawn(p), "Pick Collections or Sandstone to use this") } } }
	end },
	{ key = "path", name = "Path and tabs", note = "The row with the map's path, the search and the tabs",
		choices = Logic.TEX_PATHS, rows = function(p)
			return { { rows = { pictures(p, "look", Logic.TEX_PATHS, "bar"),
				slider(p, "strong", "Strength", "How clearly the stone shows"), slider(p, "dark", "Darker", "Darkens the row") } } }
		end },
	{ key = "list", name = "Quest list", note = "Behind your quests", choices = Logic.TEX_LOOKS, rows = panelRows },
	{ key = "heads", name = "Zone headings", note = "Behind each zone's name in the list and the quest chain", small = true,
		choices = Logic.TEX_HEADS, rows = function(p)
			return { { rows = { pictures(p, "look", Logic.TEX_HEADS, "heads"),
				slider(p, "strong", "Strength", "How clearly the map shows", drawn(p), "Pick Zone map or Old paper to use this") } } }
		end },
	{ key = "open", name = "Opened zone", note = "Behind a zone's quests, so they stand together", small = true,
		choices = Logic.TEX_OPEN, rows = function(p)
			return { { rows = { pictures(p, "look", Logic.TEX_OPEN, "open"),
				slider(p, "strong", "Strength", "How clearly the map shows", drawn(p), "Pick Faint map to use this"),
				slider(p, "dark", "Darker", "How much darker than the rest of the list") } } }
		end },
	{ key = "listFoot", name = "Foot of the list", note = "A picture under your last quest", small = true,
		choices = Logic.TEX_FOOTS, rows = footRows },
	{ key = "chain", name = "Quest chain", note = "Behind a quest's steps", choices = Logic.TEX_LOOKS, rows = panelRows },
	{ key = "chainFoot", name = "Foot of the chain", note = "A picture under the last step", small = true,
		choices = Logic.TEX_FOOTS, rows = footRows },
	{ key = "plate", name = "Rewards", note = "Behind an open quest's rewards", choices = Logic.TEX_LOOKS, rows = panelRows },
	{ key = "choose", name = "Reward choice box", note = "The box round the rewards you pick one of", small = true,
		rows = function(p)
			return { { rows = { { kind = "chooseSample", light = p.key },
				slider(p, "strong", "Strength", "0% hides the box. 100% is how it has always looked") } } }
		end },
}
for _, p in ipairs(PARTS) do
	p.light = p.key == "plate" and "rewards" or p.key
	p.says = p.choices and named(p.key, p.choices) or function()
		return ns.Tex(p.key, "strong") .. "%"
	end
end
K.TEX_PARTS = PARTS

----------------------------------------
-- The page
----------------------------------------
local current = "list"

-- A part's panel under the picture, made when it is first picked.
local function panelFor(page, part)
	local f = page.parts[part.key]
	if f then
		return f
	end
	f = CreateFrame("Frame", nil, page)
	page.parts[part.key] = f
	f:SetPoint("TOPLEFT", 0, -U(page.planH))
	f:SetSize(U(K.pageW), U(1))
	f.y, f.sections = ns.Layout.opt.plan.under, {}
	K.Group(f, part.name, part.note, true)
	local first = #K.controls + 1
	for i, g in ipairs(part.rows(part)) do
		if i > 1 then
			K.Group(f, g.t, nil, true)
		end
		for _, spec in ipairs(g.rows) do
			K.Build(f, spec)
		end
	end
	f.fresh = first
	return f
end

local function build(page)
	page.parts, page.tail = {}, 0 -- as high as what it holds: a panel's choices fit with no scrolling
	local function show(key)
		current = key
		for _, part in ipairs(PARTS) do
			if part.key == key then
				local f = panelFor(page, part)
				if f.fresh then
					ns.LevelNew(f)
					for i = f.fresh, #K.controls do
						K.controls[i]:Refresh()
					end
					f.fresh = nil
				end
				page.y = page.planH + f.y
			end
		end
		for k, f in pairs(page.parts) do
			f:SetShown(k == key)
		end
		K.FitPage(page)
	end
	page.plan = K.LogPlan(page, PARTS, function()
		return current
	end, function(key)
		show(key)
		page.plan:Refresh()
	end)
	page.planH = page.y
	show(current)
end

function K.TexturesPage()
	return { name = "Textures", note = "Click a part of the log to change its background", group = "window", groups = {},
		build = build }
end
