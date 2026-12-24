-- Clean Quest Log: Settings > Theme > Quest names (the user's pick, 24 Dec 2026, docs/decisions/settings.md), one question at a time.
-- First which look the names have, four samples of every kind of quest; then, for who wants it, one kind at a time its number's and
-- its name's colour, that kind lit in the list beside it (UI/List/KindLight.lua). A quest clicked in the list picks its kind here.
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local N, W = O.looks, O.kinds
local WHITE = C.white

local part -- the part's leaf, once it is built
local picked = "normal" -- the kind whose colours are open

-- That kind's colours: "Choose colours", a quest clicked in the list.
local function show(kind)
	picked = kind
	K.Rest()
	part.box.Open(2, not part:IsVisible())
	K.Refresh()
end

local function player()
	return ns.M and ns.M.player and ns.M.player.level or 1
end

----------------------------------------
-- A quest's words, "[61] Hard", as its kind wears them
----------------------------------------
-- `size` high on f, their left at x and middle at y; Say(k, text): kind k, called text; Ink(): in its colours as they are worn.
local function words(f, size, x, y)
	local w = { no = K.Text(f, size, "", x, y), name = K.Text(f, size, "") }
	w.name:ClearAllPoints()
	w.name:SetPoint("LEFT", w.no, "RIGHT", P(math.floor(size * 0.6)), 0)
	function w.Ink()
		if w.k then
			local r, g, b = ns.KindRGB(w.k.key, 1)
			local r2, g2, b2 = ns.KindRGB(w.k.key, 2)
			w.no:SetTextColor(r, g, b, ns.LevelAlpha(r, g, b, r2, g2, b2))
			w.name:SetTextColor(r2, g2, b2)
		end
	end
	function w.Say(k, text)
		w.k = k
		w.no:SetText("[" .. Logic.KindLevel(k, player()) .. "]")
		w.name:SetText(text)
	end
	return w
end

----------------------------------------
-- First: which look
----------------------------------------
local function look(p, spec, i, c)
	local w = (O.wide - 3 * N.gap) / 4
	local h = #Logic.QUEST_KINDS * N.line + 2 * N.pad
	local b = K.Tile(p, spec, c[1], nil, (i - 1) * (w + N.gap), N.y, w, h)
	K.Named(b, c[2], O.font.tile, N.name)
	b.what = K.Text(b, O.font.small, c.note, 0, 0, WHITE, A.say)
	b.what:ClearAllPoints()
	b.what:SetPoint("CENTER", b, "BOTTOM", 0, -P(N.note))
	b.lines = {}
	local function build()
		K.Fill(b.pic, K.BLACK, O.theme.shade)
		for n, k in ipairs(Logic.QUEST_KINDS) do
			local one = words(b.pic, O.font.label, N.x, N.pad + (n - 0.5) * N.line)
			one.Say(k, k.short)
			b.lines[n] = one
		end
		ns.Paint(function()
			for _, one in ipairs(b.lines) do
				one.Ink()
			end
		end)
	end
	function b.Draw(now)
		K.DrawIn(b, Logic.LookPicks(ns.Look(), Logic.LookWith(ns.LookChanges(), not b.on and "names" or nil, c[1])), build, now)
		for n, k in ipairs(Logic.QUEST_KINDS) do
			b.lines[n].Say(k, k.short) -- (a level more, meanwhile)
		end
		b.what:SetText(b.on and next(Logic.KindColors(ns.LookWorn().own)) and "With your changes" or c.note)
	end
	return b
end

local function looks(p)
	K.Head(p, 0, N.head, "Pick a look", "The colours show how hard each quest is for you.")
	local function get()
		return ns.LookWorn().names
	end
	local spec, list = { label = "Quest names", get = get, set = function(v)
		if v ~= get() then -- (the one in use keeps its changes)
			ns.SetLookPick("names", v)
		end
	end, try = function(v)
		return v ~= get() and { look = false, part = "names", v = v } or nil
	end }, {}
	for i, c in ipairs(Logic.LookChoices("names")) do
		list[i] = look(p, spec, i, c)
	end
	K.Tiles(p, spec, list)
	K.Across(p, N.rule)
	local r = K.Setting(p, N.row, { label = "Your own colours", note = "Click a quest in your list, or choose from every kind" }, true)
	p.choose = K.Button(r, "Choose colours", r.w - N.btn[1], r.mid - N.btn[2] / 2, N.btn[1], N.btn[2], true, O.font.seg, 1, function()
		show(picked)
	end)
	K.PassHover(r, p.choose)
	K.Hint(p, K.KeepHint(K.TRY))
end

----------------------------------------
-- Then: one kind's two colours
----------------------------------------
-- A kind on the left, lit while it is the one picked.
local function kindRow(p, i, k, pick)
	local h, w = O.set.h, W.w + W.rule
	local b = K.Frame("Button", p, 0, W.y + (i - 1) * h, w, h)
	b.k = k
	local wash = K.Put(K.Solid(b, "BACKGROUND", OC.accent, 1, 1), b, O.edge - O.x, 0, w + O.x - O.edge, h)
	local bar = K.Put(K.Solid(b, "ARTWORK", OC.accent), b, w - W.bar, 0, W.bar, h)
	b.words = words(b, W.font, 0, h / 2 - W.up)
	b.words.Say(k, k.name)
	b.note = K.Text(b, O.font.say, k.note, 0, h / 2 + W.down, WHITE, A.say)
	b.changed = K.RightWords(b, O.font.small, W.w - W.clear, h / 2 - W.up, OC.accent, A.mid)
	b.changed:SetText("Changed")
	if i < #Logic.QUEST_KINDS then
		K.Put(K.Solid(b, "BORDER", OC.sideLine), b, 0, h - O.set.line, w, O.set.line)
	end
	local on
	local function draw()
		wash:SetAlpha(ns.Mix(A.row * b.hot.x, A.navOn * W.wash, on.x))
		bar:SetAlpha(on.x)
		K.Ink(b.note, WHITE, ns.Mix(A.say, A.back, on.x))
	end
	b.hot = K.Hot(b, draw)
	on = ns.Spring(0, draw, 0.01, 1, b)
	local function go()
		pick(k.key)
	end
	K.Presses(b, go, go)
	K.Reach(b, O.x - O.edge, 0, 0, 0)
	function b.Dress(is, snap)
		b.on = is
		on:Go(is and 1 or 0, snap)
		draw()
	end
	return b
end

-- One of its two colours on the right, from y: a line, its name, which it is now, the swatches.
local function block(e, y, name, note, p)
	K.Put(K.Solid(e, "BORDER", OC.sideLine), e, 0, y, W.right, O.set.line)
	K.Head(e, 0, y + W.head, name, note)
	return K.Swatches(e, p, 0, y + W.swatch, W.right, O.swatch, K.RightWords(e, O.font.say, W.right, y + W.head + 1, WHITE, A.back))
end

local function count(kind)
	local n = 0
	for _, q in ipairs(ns.M and ns.M.quests or {}) do
		n = n + (ns.QuestKind(q) == kind and 1 or 0)
	end
	return n
end

local function kinds(p)
	p.back = K.Button(p, "Back to looks", 0, W.back[1], W.back[2], W.back[3], false, O.font.back, A.back, function()
		K.Rest()
		part.box.Open(1)
		K.Refresh()
	end)
	K.Head(p, W.back[2] + W.after, W.title, "Your own colours", "Pick a kind here, or click a quest in your list.")
	K.Put(K.Solid(p, "BORDER", OC.sideLine), p, W.w + W.rule, W.y, 1, #Logic.QUEST_KINDS * O.set.h)
	local function pick(kind)
		if picked ~= kind then
			picked = kind
			K.ShutWheel()
			K.Refresh()
		end
	end
	p.rows = {}
	for i, k in ipairs(Logic.QUEST_KINDS) do
		p.rows[i] = kindRow(p, i, k, pick)
	end
	local e = K.Frame("Frame", p, W.x, W.y, W.right, #Logic.QUEST_KINDS * O.set.h)
	local big, many = words(e, W.big, 0, W.bigY), K.Text(e, O.font.say, "", 0, W.many, WHITE, A.headNote)
	local function inks()
		big.Ink()
		for _, b in ipairs(p.rows) do
			b.words.Ink()
		end
	end
	ns.Paint(inks)
	local first = Logic.QuestKind(picked)
	p.number = block(e, W.blocks, "Number", "The quest's level", Logic.OwnColor(first.no))
	p.name = block(e, W.blocks + W.apart, "Name", "The quest's title", Logic.OwnColor(first.title))
	p.big, p.many = big, many
	local at = K.Live(p, "Kind", function(snap)
		local k, own = Logic.QuestKind(picked), Logic.KindColors(ns.LookWorn().own)
		local n = count(picked)
		big.Say(k, k.name)
		many:SetText(n == 0 and "You have none of these right now." or n == 1 and "You have 1 of these. It is lit in your list."
			or "You have " .. n .. " of these. They are lit in your list.")
		p.number.Of(Logic.OwnColor(k.no))
		p.name.Of(Logic.OwnColor(k.title))
		p.number:Refresh(snap)
		p.name:Refresh(snap)
		for _, b in ipairs(p.rows) do
			b.words.Say(b.k, b.k.name)
			b.Dress(b.k.key == picked, snap)
			b.changed:SetShown(own[b.k.key] ~= nil)
		end
		inks()
		ns.LightKind(n > 0 and picked or nil)
	end)
	at:HookScript("OnHide", function()
		ns.LightKind(nil)
	end)
	K.Hint(p, K.KeepHint("Quicker next time: turn on Edit mode, then click any quest."))
end

----------------------------------------
-- The part
----------------------------------------
function K.NamesPart(p)
	part = p
	K.KeepColours(p, K.EachTheme)
	K.Stack(p, { { build = looks }, { build = kinds } }).Open(1, true)
	p.At = show -- Edit mode's "More settings" (ns.OpenOptions)
end

-- A quest clicked in the list while this part is on show picks its kind; true: it did.
function K.PicksKind(q)
	if not (part and part:IsVisible()) then
		return false
	end
	show(ns.QuestKind(q))
	return true
end
