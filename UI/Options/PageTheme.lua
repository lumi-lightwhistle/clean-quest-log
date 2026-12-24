-- Clean Quest Log: Settings > Theme (round 66, the user's picks "Real corners" and "Under the themes", 23 Dec 2026,
-- docs/decisions/settings.md): ten corners of the window, each in its theme (ThemeCorner.lua); under them the one in use can be
-- changed: its quest names, its two greens or its buttons, each choice shown on the real thing. Pointing at a theme or a choice
-- shows it on the whole log; a change is kept with its theme once it is saved (Save colours; another theme asks first:
-- ThemeKeep.lua).
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local O, OC, A = L.opt, C.opt, C.optA
local U = ns.U
local K = ns.Opt
local P = K.P
local T = O.theme
local X = O.x

local MOODS = { classic = "Red, gold and charcoal", quiet = "Walnut and soft gold", midnight = "Night blue and bronze",
	slate = "Cool grey and pewter", pine = "Deep green and gold", wine = "Dark red and rose", dusk = "Violet and rose",
	ember = "Charcoal and amber", iron = "Grey, silver words", copper = "Warm brown, red buttons" }

----------------------------------------
-- A picture in a look: built the first time, then painted again when its picks change
----------------------------------------
local function draw(b, picks, build)
	if b.picks and Logic.SameLook(b.picks, picks) then
		return
	end
	local first = not b.picks
	b.picks, b.kept = picks, b.kept or {}
	ns.InLook(picks, b.kept, first and build or ns.PaintAll)
	if first then
		ns.LevelNew(b.pic)
	end
end

----------------------------------------
-- The ten
----------------------------------------
local function corner(page, spec, i, key)
	local x, y = X + (i - 1) % 2 * T.dx, T.y + math.floor((i - 1) / 2) * T.dy
	local b = K.Tile(page, spec, key, nil, x, y, T.w, T.h)
	local over = CreateFrame("Frame", nil, b) -- its words, over the picture
	over:SetAllPoints()
	over.raise = 19
	local U3 = T.used
	local tag = K.Frame("Frame", over, 0, 0, U3[1], U3[2])
	tag:ClearAllPoints()
	local fill = ns.Round(tag, "BACKGROUND", 0)
	ns.HangRound(fill, 0, ns.Px(U3[3]))
	ns.ShadeRound(fill, function()
		return OC.accent[1], OC.accent[2], OC.accent[3], 1
	end)
	local words = K.Text(tag, O.font.note, "In use", nil, nil, OC.tag)
	words:SetShadowOffset(0, 0)
	b.tag = tag
	function b.Draw()
		draw(b, ns.LookWorn(key), function()
			K.ThemeCorner(b.pic)
			b.name = ns.Text(over, O.font.label, C.foldArrow)
			b.name:SetPoint("LEFT", over, "TOPLEFT", P(T.nameX), -P(T.nameY))
			b.name:SetText(Logic.LookName(key))
			tag:SetPoint("LEFT", b.name, "RIGHT", P(T.changed), 0)
			b.gold = { C.foldArrow[1], C.foldArrow[2], C.foldArrow[3] }
			b.changed = K.Text(over, O.font.note, "changed", 0, 0, C.white, A.changed)
			b.changed:ClearAllPoints()
			b.changed:SetPoint("LEFT", b.name, "RIGHT", P(T.changed), 0)
		end)
		b.changed:SetShown(ns.LookChanged(key) and not b.on) -- the one in use says so under the ten ("Back to defaults")
		tag:SetShown(b.on)
	end
	b:HookScript("OnEnter", function(self)
		K.Tip(self, Logic.LookName(key), MOODS[key])
	end)
	return b
end

local function corners(page)
	local spec = { label = "Theme", get = ns.Look, set = function(key)
		K.PickTheme(page:GetParent(), key)
	end, try = function(key)
		return { look = key }
	end }
	local list, by = {}, {}
	for i, l in ipairs(Logic.LOOKS) do
		list[i] = corner(page, spec, i, l[1])
		by[l[1]] = list[i]
	end
	K.Tiles(page, spec, list)
	return by
end

----------------------------------------
-- The samples: a part's choice on the real thing
----------------------------------------
local SAMPLE = {}
local MID = T.sample / 2

-- Three quests at this character's level, over it and under it: a different colour of the game's each.
local QUESTS = { { 0, "Of Lost Honor" }, { 3, "The Archivist" }, { -3, "Rabine Saturna" } }

function SAMPLE.names(on)
	local mine = UnitLevel("player") or 1
	for i, d in ipairs(QUESTS) do
		local q = { level = math.max(1, mine + d[1]) }
		local level = K.Text(on, O.font.names, "[" .. q.level .. "]", T.names[1], MID + (i - 2) * T.names[3])
		local title, tag = ns.Text(on, O.font.names), ns.Text(on, O.font.names)
		title:SetPoint("LEFT", level, "RIGHT", P(T.names[2]), 0)
		title:SetText(d[2])
		ns.Paint(function()
			ns.InkTitle({ level = level, title = title, tag = tag }, q)
		end)
	end
end

-- A quest ready to hand in, as in the list; a step that is done, with its piece of the chain's bar.
function SAMPLE.green(on)
	local ready, done = K.Text(on, O.font.green, "Ready", 42, MID - 16), K.Text(on, O.font.green, "Finished", 42, MID + 16)
	for _, t in ipairs({ ns.ReadyMark(on) }) do
		t:SetPoint("CENTER", on, "TOPLEFT", P(21), -P(MID - 16))
	end
	local g = ns.Groove(on, "ARTWORK", 0, true)
	ns.PlaceGroove(g, ns.Px(MID + 5), ns.Px(MID + 29), ns.Px(22), ns.XPPixel())
	ns.Paint(function()
		ready:SetTextColor(ns.QuestTitleRGB({ ready = true }))
		local c = C.rowTitle.done
		done:SetTextColor(c[1], c[2], c[3])
		ns.GrooveStep(g, 1, ns.Px(MID + 7), ns.Px(MID + 27), C.chainDone, 1)
	end)
	ns.GrooveSteps(g, 1)
end

-- The header's Back over a strip of the page's.
function SAMPLE.btn(on, w)
	local W = L.mm.swap.back
	for i, text in ipairs({ "Back", "Track" }) do
		local clip = K.Frame("Frame", on, 4, MID + (i == 1 and -34 or 4), w - 8, 30)
		clip:SetClipsChildren(true)
		local b = ns.RedButton(clip, i == 1 and math.min(W.w, ns.Px(w - 24)) or 110, i == 1 and W.h - 1 or 20, text, L.buttons.font)
		b:SetPoint("CENTER")
	end
end

----------------------------------------
-- Changing the one in use
----------------------------------------
local PARTS = { { "names", "Quest names" }, { "green", "Completed" }, { "btn", "Buttons" } }

-- A part's choices: "All one colour" only where the look's gold can be told from the cream of "Level number only", or it is picked.
local function choices(part, picks)
	local out, g, n = {}, C.gold, Logic.NAME_CREAM
	local far = math.abs(g[1] - n[1]) + math.abs(g[2] - n[2]) + math.abs(g[3] - n[3]) > T.apart
	for _, c in ipairs(Logic.LookChoices(part)) do
		if part ~= "names" or c[1] ~= "gold" or picks.names == "gold" or far then
			out[#out + 1] = c
		end
	end
	return out
end

-- One sample, made once for each part and choice, w wide.
local function sample(page, part, c, n, w)
	local spec = { label = part, get = function()
		return Logic.LookPart(ns.LookWorn(), part)
	end, set = function(v)
		ns.SetLookPick(part, v)
	end, try = function(v)
		return { look = false, part = part, v = v }
	end }
	local b = K.Tile(page, spec, c[1], nil, X + (n - 1) * (w + T.gap), T.y2, w, T.sample + O.tile.name)
	K.Put(b.pic, b, 0, 0, w, T.sample)
	b.name = K.Text(b, O.font.tile, c[2], 0, 0)
	b.dot = K.Solid(b, "ARTWORK", OC.accent)
	b.dot:SetSize(P(O.tile.dot), P(O.tile.dot))
	b.dot:SetPoint("LEFT", b.name, "RIGHT", P(O.tile.dot), 0)
	K.Round(b.dot, b)
	b.part, b.w = part, w
	return b
end

local function drawSample(b)
	local picks = Logic.LookPicks(ns.Look(), Logic.LookWith(ns.LookChanges(), b.part, b.value))
	draw(b, picks, function()
		b.surf = ns.Surface(b.pic, "BACKGROUND", -8, "list")
		b.surf.pick = { look = "coll", strong = 100, light = Logic.ListLight(L.opt.list.dark) * T.dim }
		ns.PlaceSurface(b.surf, L.list.w, L.list.h, ns.Px(120), ns.Px(b.w), ns.Px(200), ns.Px(200 + T.sample))
		local on = CreateFrame("Frame", nil, b.pic)
		on:SetAllPoints()
		SAMPLE[b.part](on, b.w)
		K.Quiet(on)
	end)
	local on = Logic.LookPart(ns.LookWorn(), b.part) == b.value
	local own = Logic.LookPicks(ns.Look())[b.part] == b.value
	b.on = on
	b.Dress()
	K.Ink(b.name, on and OC.accent or C.white, on and 1 or A.tileName)
	b.dot:SetShown(own)
	b.name:ClearAllPoints() -- it and its dot in the middle
	b.name:SetPoint("CENTER", b, "TOPLEFT", P(b.w / 2 - (own and O.tile.dot or 0)), -P(T.sample + O.tile.name / 2))
end

function K.ThemePage(page)
	local by = corners(page)
	local part, made = "names", {}
	local B = T.part
	local mid = B.y + B.h / 2
	local title = K.Text(page, O.font.label, "Customise", X + 2, mid, OC.accent)
	local seg = K.Choice(page, { label = "Customise", o = PARTS, get = function()
		return part
	end, set = function(v)
		part = v
	end }, X, mid, { 168.8, 142, 115.5 }, B.segH, true)
	local right = X + O.wide - 2 - B.reset
	local back = K.Defaults(K.Button(page, K.DEFAULTS, right, mid - B.back / 2, B.reset, B.back, false, O.font.back, A.back))
	page.save = K.SaveColours(page, right - B.between - B.save, mid - B.back / 2, B.save, B.back, O.font.back)
	local strip = CreateFrame("Frame", nil, page)
	strip:SetSize(1, 1)
	strip:SetPoint("TOPLEFT")
	page.samples, page.back = made, back
	function strip:Refresh()
		local key, picks = ns.Look(), ns.LookWorn()
		K.Ink(title, by[key].gold, 1)
		K.Put(seg, page, X + 2 + K.WordsW(title) + B.gap, mid - B.segH / 2, seg.w, B.segH)
		for _, b in pairs(made) do
			b:Hide()
		end
		local list = choices(part, picks)
		local w = math.floor((O.wide - 3 - (#list - 1) * T.gap) / #list)
		for n, c in ipairs(list) do
			local id = part .. c[1] .. #list
			if not made[id] then
				made[id] = sample(page, part, c, n, w)
				ns.LevelNew(made[id])
			end
			made[id]:Show()
			drawSample(made[id])
		end
	end
	K.Add(strip, { label = "Samples" })
end
