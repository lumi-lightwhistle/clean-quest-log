-- Clean Quest Log: Settings > Theme (round 66, 23 Dec 2026; made calmer 24 Dec, the user's pick "Small tiles, three plain rows",
-- docs/decisions/settings.md): ten small corners of the window, each in its theme (ThemeCorner.lua), its name under it; under
-- them three rows change the one in use: its quest names, its two greens, its buttons. Pointing at a theme or a choice shows it
-- on the whole log; a change is kept with its theme once it is saved (Save colours, there only while something is changed;
-- another theme asks first: ThemeKeep.lua).
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local T = O.theme
local X = O.x
local WHITE = C.white

local function whole(v)
	return math.floor(v + 0.5)
end

local MOODS = { classic = "Red, gold and charcoal", quiet = "Walnut and soft gold", midnight = "Night blue and bronze",
	slate = "Cool grey and pewter", pine = "Deep green and gold", wine = "Dark red and rose", dusk = "Violet and rose",
	ember = "Charcoal and amber", iron = "Grey, silver words", copper = "Warm brown, red buttons" }

----------------------------------------
-- A picture in a look: built the first time, then painted again when its picks change
----------------------------------------
-- Another theme changes fourteen of them, 7 ms' work in game (24 Dec 2026): a few a frame, from the one after the click's.
local due, waits = {}, nil

local function paint()
	waits = nil
	for _ = 1, O.pics do
		local b = table.remove(due, 1)
		if b then
			b.due = nil
			ns.InLook(b.picks, b.kept, ns.PaintAll)
		end
	end
	if due[1] then
		waits = ns.Wait(0, paint)
	end
end

-- now: at once (a page that opens).
local function draw(b, picks, build, now)
	if b.picks and Logic.SameLook(b.picks, picks) then
		return
	end
	local first = not b.picks
	b.picks, b.kept = picks, b.kept or {}
	if first or now then
		ns.InLook(picks, b.kept, first and build or ns.PaintAll)
		if first then
			ns.LevelNew(b.pic)
		end
	elseif not b.due then
		b.due, due[#due + 1] = true, b
		waits = waits or ns.Wait(0, paint)
	end
end

----------------------------------------
-- The ten
----------------------------------------
-- Its name under it, with a dot after it while the player changed something in it and it isn't the one in use (that one's
-- buttons say so).
local function corner(page, spec, i, key)
	local b = K.Tile(page, spec, key, nil, X + (i - 1) % T.cols * T.dx, T.y + math.floor((i - 1) / T.cols) * T.dy, T.w, T.h)
	b.name = K.Text(b, O.font.tile, Logic.LookName(key), 0, 0)
	b.name:ClearAllPoints()
	b.name:SetPoint("CENTER", b, "TOPLEFT", P(T.w / 2), -P(T.h + T.name))
	b.dot = K.Solid(b, "ARTWORK", OC.accent)
	b.dot:SetSize(P(O.tile.dot), P(O.tile.dot))
	b.dot:SetPoint("LEFT", b.name, "RIGHT", P(O.tile.dot), 0)
	K.Round(b.dot, b)
	function b.Draw(now)
		draw(b, ns.LookWorn(key), function()
			K.ThemeCorner(b.pic)
		end, now)
		b.dot:SetShown(ns.LookChanged(key) and not b.on)
	end
	function b.Name(on, hot)
		K.InkBetween(b.name, WHITE, OC.accent, on, ns.Mix(A.tileName + A.hover * hot, 1, on))
	end
	b:HookScript("OnEnter", function(self)
		K.Tip(self, Logic.LookName(key), MOODS[key] .. (self.dot:IsShown() and ", with your changes" or ""))
	end)
	return b
end

local function corners(page)
	local spec = { label = "Theme", get = ns.Look, set = function(key)
		K.PickTheme(page:GetParent(), key)
	end, waits = function(key) -- it asks first (UI/Options/ThemeKeep.lua)
		return key ~= ns.Look() and ns.LookUnsaved()
	end, try = function(key)
		return { look = key }
	end }
	local list = {}
	for i, l in ipairs(Logic.LOOKS) do
		list[i] = corner(page, spec, i, l[1])
	end
	K.Tiles(page, spec, list, T.cols)
end

----------------------------------------
-- The rows: a part of the one in use, its choices on the right; the row's note names the one pointed at
----------------------------------------
-- A part's setting: what it is now, picking one, trying one.
local function part(key, label)
	return { label = label, get = function()
		return Logic.LookPart(ns.LookWorn(), key)
	end, set = function(v)
		ns.SetLookPick(key, v)
	end, try = function(v)
		return { look = false, part = key, v = v }
	end }
end

local SHORT = { game = "By difficulty", soft = "Softer", level = "Level only", gold = "One colour" }

-- Quest names, in words: "One colour" only where the look's gold can be told from the cream of "Level only", or it is picked.
local function names(r, right, mid)
	local spec = part("names", r.spec.label)
	spec.o = {}
	for i, c in ipairs(Logic.LookChoices("names")) do
		spec.o[i] = { c[1], SHORT[c[1]], c[2] }
	end
	local f = K.Choice(r, spec, right, mid, T.row.w / #spec.o)
	local light = f.Refresh
	function f:Refresh(snap)
		local g, n = ns.GoalColor("gold"), Logic.NAME_CREAM
		local far = math.abs(g[1] - n[1]) + math.abs(g[2] - n[2]) + math.abs(g[3] - n[3]) > T.apart
		local all = far or spec.get() == "gold"
		local x, w = 0, T.row.w / (all and #self.segs or #self.segs - 1)
		for _, b in ipairs(self.segs) do
			b:SetShown(all or b.value ~= "gold")
			if b:IsShown() then
				b.x, b.w = whole(x), whole(x + w) - whole(x)
				K.Put(b, self, b.x, 0, b.w, O.seg.h)
				x = x + w
			end
		end
		light(self, snap)
	end
end

-- What a choice's small picture shows, w x h: a ready quest's green and a finished step's; a button.
local DRAW = {}

function DRAW.green(on, w, h)
	local R = T.ready
	local t = K.Text(on, O.font.tile, "Ready", 0, 0)
	t:SetPoint("LEFT", on, "TOPLEFT", P(w - K.WordsW(t) - R.gap - R.w) / 2, -P(h / 2))
	local bar = K.Solid(on, "ARTWORK", WHITE)
	bar:SetSize(P(R.w), P(R.h))
	bar:SetPoint("LEFT", t, "RIGHT", P(R.gap), 0)
	ns.Paint(function()
		t:SetTextColor(ns.QuestTitleRGB({ ready = true }))
		local c = C.rowTitle.done
		bar:SetColorTexture(c[1], c[2], c[3], 1)
	end)
end

function DRAW.btn(on, w, h)
	local B = T.button
	ns.RedButton(on, ns.Px(w - 2 * B[1]), ns.Px(h - 2 * B[2]), "", L.buttons.font):SetPoint("CENTER")
end

-- Completed, Buttons: a small picture each, from one end of the row's choices to the other.
local function pictures(r, key, right, mid)
	local spec, all, list = part(key, r.spec.label), Logic.LookChoices(key), {}
	local G, e = T.pic, O.tile.edge
	local each = (T.row.w - 2 * e + G.gap) / #all
	for n, c in ipairs(all) do
		local x = whole((n - 1) * each)
		local w = whole(n * each) - G.gap - x
		local b = K.Tile(r, spec, c[1], nil, right - T.row.w + e + x, mid - G.h / 2, w, G.h)
		function b.Draw(now)
			draw(b, Logic.LookPicks(ns.Look(), Logic.LookWith(ns.LookChanges(), key, c[1])), function()
				K.Fill(b.pic, K.BLACK, G.shade)
				DRAW[key](b.pic, w, G.h)
				K.Quiet(b.pic)
			end, now)
		end
		b:HookScript("OnEnter", function()
			K.Says(r, c[2])
		end)
		b:HookScript("OnLeave", function()
			K.Says(r)
		end)
		list[n] = b
	end
	K.Tiles(r, spec, list)
end

local ROWS = { { "names", "Quest names", "In the quest list" }, { "green", "Completed", "Ready and finished" },
	{ "btn", "Buttons", "Back, Track and others" } }

function K.ThemePage(page)
	corners(page)
	local B, H = T.cap, T.row.h
	local cap = K.Cap(page, "", B.y, B.h)
	local both = CreateFrame("Frame", nil, page) -- its name and the two buttons, drawn before they are (K.Refresh)
	both:SetSize(1, 1)
	both:SetPoint("TOPLEFT")
	K.Add(both, { label = "Change" })
	local right, y = X + O.wide - B.reset, B.y + (B.h - B.btnH) / 2
	local save = K.SaveColours(page, right - B.between - B.save, y, B.save, B.btnH, O.font.back)
	local back = K.Defaults(K.Button(page, K.DEFAULTS, right, y, B.reset, B.btnH, false, O.font.back, A.back))
	page.cap, page.save, page.back = cap, save, back
	function both:Refresh(snap)
		cap:SetText(("Change " .. Logic.LookName(ns.Look())):upper())
		local changed = ns.LookChanged(ns.Look())
		save.See(ns.LookUnsaved() or changed and save.said or false, snap)
		back.See(changed, snap)
	end
	local box = K.Box(page, X, B.y + B.h, O.wide, #ROWS * H)
	for i, R in ipairs(ROWS) do
		local r = K.Row(box, { label = R[2], note = R[3] }, (i - 1) * H, O.wide, H, i % 2 == 0)
		if R[1] == "names" then
			names(r, O.wide - O.pad, H / 2)
		else
			pictures(r, R[1], O.wide - O.pad, H / 2)
		end
	end
end
