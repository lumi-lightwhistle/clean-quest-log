-- Clean Quest Log: Settings > Quest list (docs/decisions/settings.md), two tabs in its head. Appearance (round 67, 24 Dec 2026):
-- a section for each part of the list, its choices as named little pictures (ListTiles.lua) and the slider for them under those.
-- Size and order: the spacing, the zone headings' and the quests' apart, and whether your own zone comes first. Pointing at
-- a picture or a word shows it on the list; a control whose part is out of sight has the list show it (spec.peek).
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local T = O.list
local X = O.x
local WHITE = C.white

local function percent(v)
	return v .. "%"
end

-- A heading's height as it is drawn: what is saved is how much more than it comes with.
local function high(v)
	return math.floor(L.zone.base + v + 0.5)
end

-- A slider's spec: the field's own range.
local function num(field, label, show, peek)
	local n = ns.NUMS[field]
	return { field = field, label = label, min = n.min, max = n.max, step = n.step, show = show, peek = peek }
end

----------------------------------------
-- Appearance: a section for each part
----------------------------------------
-- From y down the page, h high, its name and note along its top.
local function section(page, y, h, name, note, peek)
	local r = K.Row(K.Box(page, X, y, O.wide, h), { peek = peek }, 0, O.wide, h)
	local title = K.Text(r, O.font.part, name, O.pad, T.name, OC.accent)
	K.Text(r, O.font.note, note, O.pad + K.WordsW(title) + T.note.gap, T.note.y, WHITE, A.note)
	return r
end

-- A slider with its name before it, the name at x and the value ending at `right`.
local function slider(r, spec, name, x, right, y, track)
	K.Text(r, O.font.words, name, x, y, WHITE, A.text)
	K.Slider(r, spec, right, y, track, T.value, T.valueGap)
end

-- The section's own, along its foot.
local function footSlider(r, spec, name)
	slider(r, spec, name, O.pad, O.wide - O.pad, r.h - T.foot, T.track)
end

-- Choice v's picture in section r, its name under it, lit with it.
local function picture(r, spec, v, name, x, y, w, h, paint)
	local b = K.Tile(r, spec, v, nil, x, y, w, h)
	paint(b, v, w, h)
	b.says = K.Text(b, O.font.note, name)
	b.says:ClearAllPoints()
	b.says:SetPoint("CENTER", b, "BOTTOM", 0, -P(T.says))
	local dress = b.Dress
	function b.Dress()
		dress()
		K.Ink(b.says, b.on and OC.accent or WHITE, b.on and 1 or b.hot and A.text or A.side)
	end
	return b
end

local function background(page, y)
	local B = T.back
	local r = section(page, y, B.h, "Background", "Behind the list", "empty")
	local spec, list, x = { field = "texList", label = "Background" }, {}, O.pad
	local each = #Logic.TEX_LOOKS / #Logic.TEX_SIDES
	for i, c in ipairs(Logic.TEX_LOOKS) do
		if (i - 1) % each == 0 then
			x = x + (i > 1 and B.group or 0)
			K.Text(r, O.font.cap, Logic.TEX_SIDES[(i - 1) / each + 1]:upper(), x + 2, B.cap, WHITE, A.cap)
		end
		list[i] = picture(r, spec, c[1], c[3], x, B.y, B.w, B.high, K.Paint.back)
		x = x + B.w + B.gap
	end
	K.Tiles(r, spec, list)
	footSlider(r, num("texListDark", "Background: darkness", percent), "Darkness")
end

local function headings(page, y)
	local H, many = T.heads, #Logic.TEX_HEADS
	local r = section(page, y, H.h, "Zone headings", "Zone name bars")
	local spec, list = { field = "texHeads", label = "Zone headings" }, {}
	local w = (O.wide - 2 * O.pad - (many - 1) * H.gap) / many
	for i, c in ipairs(Logic.TEX_HEADS) do
		list[i] = picture(r, spec, c[1], c[2], O.pad + (i - 1) * (w + H.gap), H.y, w, T.h, K.Paint.head)
	end
	K.Tiles(r, spec, list)
	footSlider(r, num("texHeadsStrong", "Zone headings: strength", percent), "Strength")
end

local function inside(page, y)
	local Z = T.zone
	local r = section(page, y, Z.h, "Inside a zone", "Behind its quests", "open")
	slider(r, num("texOpenDark", "Inside a zone: darkness", percent, "open"), "Darkness", O.pad, Z.right, Z.y, Z.track)
	slider(r, num("texOpenStrong", "Inside a zone: map strength", percent, "open"), "Map strength", Z.x, O.wide - O.pad, Z.y, Z.track)
	K.Text(r, O.font.note, "At 0% the list's background shows there instead", Z.x, Z.note, WHITE, A.note)
end

local function look(page)
	local y = T.top
	for _, part in ipairs({ { background, T.back.h }, { headings, T.heads.h }, { inside, T.zone.h } }) do
		part[1](page, y)
		y = y + part[2] + T.apart
	end
end

----------------------------------------
-- Size and order: three sets, and each size
----------------------------------------
local function sizes(page, x, name, rows)
	local S = T.sizes
	local box = K.Box(page, x, S.y, S.w, S.h)
	K.Text(box, O.font.part, name, O.pad, S.name, OC.accent)
	for i, spec in ipairs(rows) do
		local r = K.Row(box, { peek = spec.peek }, S.first + (i - 1) * S.row, S.w, S.row)
		K.Text(r, O.font.words, spec.label, O.pad, S.row / 2, WHITE, A.label)
		K.Slider(r, spec, S.w - O.pad, S.row / 2, S.track, S.value, T.valueGap)
	end
end

local function spacing(page)
	K.Cap(page, "Size and spacing", T.top, 40)
	K.Choice(page, { label = "Spacing", o = { { "compact", "Compact" }, { "standard", "Standard" }, { "roomy", "Roomy" } },
		get = ns.ListSizeName, values = function(v)
			return ns.LIST_SIZES[v]
		end }, X + O.wide, T.top + 20, { 134, 134, 118 }, T.segH)
	sizes(page, T.sizes.x[1], "Zone headings", { num("headText", "Text size"), num("headHeight", "Bar height", high),
		num("zoneGap", "Gap between zones") })
	sizes(page, T.sizes.x[2], "Quests", { num("questText", "Text size", nil, "open"), num("listGap", "Gap between quests", nil, "open"),
		num("questPad", "Gap to headings", nil, "open"), num("questIndent", "Indent", nil, "open") })
end

-- Your own zone (the rest of the order: the list's sort button).
local function order(page)
	local R = T.order
	K.Cap(page, "Order", R.cap, 40)
	local spec = { label = "Current zone", note = "The zone you're in now", o = {
		{ "off", "Normal order", "Sorted like any other zone" },
		{ "first", "At the top", "First, and it scrolls with the list" },
		{ "pin", "Pinned to the top", "First, and it stays as the list scrolls" } },
		get = function()
			if not ns.KeptSetting("zoneFirst") then
				return "off"
			end
			return ns.KeptSetting("zoneHold") and "pin" or "first"
		end, values = function(v)
			return { zoneFirst = v ~= "off", zoneHold = v ~= "first" }
		end }
	local r = K.Row(K.Box(page, X, R.y, O.wide, R.h), spec, 0, O.wide, R.h)
	K.Choice(r, spec, O.wide - O.pad, R.h / 2, { 174, 139, 214 })
end

----------------------------------------
-- The page: its two tabs, always opening on the first
----------------------------------------
function K.ListPage(page)
	local tabs, now = {}, 1
	for i = 1, 2 do
		tabs[i] = CreateFrame("Frame", nil, page)
		tabs[i]:SetAllPoints()
	end
	local function open(n)
		now = n
		for i, t in ipairs(tabs) do
			t:SetShown(i == n)
		end
	end
	look(tabs[1])
	spacing(tabs[2])
	order(tabs[2])
	K.Choice(page, { label = "Tab", o = { { 1, "Appearance" }, { 2, "Size and order" } }, get = function()
		return now
	end, set = open }, X + O.wide, O.head.mid, T.tabs, T.segH)
	page:SetScript("OnHide", function()
		open(1)
	end)
	page.Tab = open -- (ns.OpenOptions)
	open(1)
end
