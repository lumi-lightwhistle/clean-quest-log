-- Clean Quest Log: the list header's search (round 60, 23 Dec 2026, docs/decisions/header.md). The glass leads the header, a
-- square button as the pin and the sort button; clicking it (or anything that focuses the box) grows a field out of it, up to
-- the pin, over All and Ready, which fade where they stand. Typing filters the list (ns.SetSearch); a count and an X sit at the
-- right. Enter or a click elsewhere keeps the filter (the gold line goes quiet); Esc clears, a second Esc leaves; an empty box
-- or the X shuts it back to the glass (ns.DropSearch: at once). The edit box is F.search (CleanQuestLogSearchBox). How the
-- button and the field are drawn: HeadBox.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local A = ns.HeadBox
local U = ns.U
local GLASS, CLEAR = "GlassIcon", "ClearIcon" -- ours, in the sort icon's hand (tools/make_art.py)

local box, edit, btn, hint, ghost, tail, count, clear, glass, gild
local open = false
local out = false -- the field out in the glass's place, opening and closing too

----------------------------------------
-- What moves, each from 0 to 1: All and Ready, the field's gold line, its glass (0: as an unlit button's), the hint, the tail
-- (the words just cleared, the count, the X); and w, the field's width in units
----------------------------------------
local KEYS = { "tabs", "gold", "glass", "hint", "tail" }
local OPEN = { tabs = 0, gold = 1, glass = 1, hint = 1, tail = 1 }
local SHUT = { tabs = 1, gold = 0, glass = 0, hint = 0, tail = 0 }
local now = {}
local move = {}

local function fades(get)
	return function(v)
		local r = get()
		r:SetAlpha(v)
		r:SetShown(v > 0) -- hidden at 0: it takes no clicks
	end
end
move.tabs = fades(function() return F.listTabs end)
move.gold = fades(function() return gild end)
move.tail = fades(function() return tail end)
function move.glass(v)
	A.DimIcon(glass, 1 - v)
end
function move.hint(v)
	hint:SetAlpha(v)
end
function move.w(v)
	box:SetWidth(U(v))
end

local function put(key, v)
	now[key] = v
	move[key](v)
end

-- All as with the search shut.
local function atRest()
	for _, k in ipairs(KEYS) do
		put(k, SHUT[k])
	end
	put("w", L.head.ctl)
end

----------------------------------------
-- Motion: only the field's right end moves, on the page slide's curve, whole pixels at a time; the rest fades (one at a time)
----------------------------------------
local mover = CreateFrame("Frame")

-- From how things stand now to `to`, the field w wide: each part in its own seconds of T (L.search.open or .shut), then done.
local function play(T, to, w, done)
	local from = {}
	for k, v in pairs(now) do
		from[k] = v
	end
	local function set(t)
		for _, k in ipairs(KEYS) do
			local s = T[k]
			if s then
				put(k, from[k] + (to[k] - from[k]) * math.min(1, math.max(0, (t - s[1]) / (s[2] - s[1]))))
			end
		end
		put("w", t < T.dur and A.Whole(from.w + (w - from.w) * ns.SwapCurve(t / T.dur)) or w)
	end
	local t = 0
	mover:SetScript("OnUpdate", ns.Guard("search motion", function(_, e)
		t = math.min(T.dur, t + e)
		set(t)
		if t >= T.dur then
			mover:SetScript("OnUpdate", nil)
			done()
		end
	end, function() -- after an error (ST1): all at its end (tried: one that fails again can't stop the done)
		ns.Try("search motion", set, T.dur)
		done()
	end))
	ns.Try("search motion", set, 0) -- the first frame guarded as the rest
end

-- Typing: the gold line and its glow, the words light. A filter kept, no focus: the bronze line, the words bronze.
local function paint()
	local typing = edit:HasFocus()
	local ink = typing and C.searchInk or C.searchRest
	edit:SetTextColor(ink[1], ink[2], ink[3])
	local any = (edit:GetText() or "") ~= ""
	hint:SetShown(not any)
	if open then -- shutting, they fade as they stood
		clear:SetShown(any)
		count:SetShown(any)
		if not mover:GetScript("OnUpdate") then
			put("gold", typing and 1 or 0)
		end
	end
end

----------------------------------------
-- Opening and shutting
----------------------------------------
-- The field's full width: from the glass to the pin's gap.
local function fullW()
	return F.searchX[2] - F.searchX[1]
end

function ns.SearchOpen()
	return open
end

function ns.OpenSearch()
	if open then
		edit:SetFocus()
		return
	end
	open, out = true, true
	btn:Hide()
	box:Show()
	ghost:Hide()
	put("tail", 1)
	put("glass", 1)
	play(L.search.open, OPEN, fullW(), paint)
	edit:SetFocus()
	paint()
end

local function toGlass()
	out = false
	box:Hide()
	btn:Show()
	for _, r in ipairs({ ghost, clear, count }) do
		r:Hide()
	end
end

function ns.CloseSearch()
	if not open then
		return
	end
	open = false
	local text = edit:GetText() or ""
	if text ~= "" then -- the filter goes at once; its words fade
		ghost:SetText(text)
		ghost:SetTextColor(edit:GetTextColor())
		ghost:Show()
		put("hint", 0)
		edit:SetText("")
	end
	edit:ClearFocus()
	play(L.search.shut, SHUT, L.head.ctl, function()
		if not open then
			toGlass()
		end
	end)
end

-- Clears and shuts it at once, unseen (the user, 22 Dec 2026): the log shut, a quest's page in the list's place, Back.
-- A field still closing (the client takes the focus from a hidden box) is put at its end too.
function ns.DropSearch()
	if not out and ns.S.q == "" then
		return
	end
	open = false
	ns.ClearSearch()
	edit:ClearFocus()
	mover:SetScript("OnUpdate", nil)
	atRest()
	toGlass()
end

-- A click anywhere else ends typing (the client keeps the cursor in a box until Esc otherwise); the filter stays.
local watch = CreateFrame("Frame")
watch:SetScript("OnEvent", function()
	if edit:HasFocus() and not box:IsMouseOver() then
		edit:ClearFocus()
	end
end)
local function watchClicks(on)
	if on then
		pcall(watch.RegisterEvent, watch, "GLOBAL_MOUSE_DOWN")
	else
		pcall(watch.UnregisterEvent, watch, "GLOBAL_MOUSE_DOWN")
	end
end

----------------------------------------
-- Placing (ns.RenderToolbar sets F.searchX: from the glass's left to the pin's gap)
----------------------------------------
-- Glass and field at the room's left end; the count shown out of the quests the list filters (ready ones on Ready).
function ns.PlaceSearch()
	local h, X = F.listHead, F.searchX
	if not (btn and X) then
		return
	end
	ns.HeadAt(btn, h, X[1])
	ns.HeadAt(box, h, X[1])
	local room = U(math.max(1, fullW() - L.search.textL - L.search.textR))
	edit:SetWidth(room)
	ghost:SetWidth(room)
	if not open then
		return
	end
	if not mover:GetScript("OnUpdate") then
		put("w", fullW())
	end
	local M, n = ns.M, 0
	for _, r in ipairs(ns.rows or {}) do
		if r.kind == "quest" then
			n = n + 1
		end
	end
	count:SetText(n .. "/" .. (M and (ns.S.flt == "ready" and M.readyN or M.count) or 0))
	local c = n > 0 and C.headSec or C.searchNone
	count:SetTextColor(c[1], c[2], c[3])
end

----------------------------------------
-- Building (from ns.BuildToolbar's list header)
----------------------------------------
local function icon(on, name)
	local t = on:CreateTexture(nil, "ARTWORK")
	ns.Media(t, name)
	t:SetSize(U(L.sort.icon), U(L.sort.icon))
	return t
end

local function buildButton(h)
	btn = CreateFrame("Button", nil, h)
	F.searchBtn = btn
	A.Square(btn)
	btn.glass = icon(btn, GLASS)
	local function look(b, fresh)
		if A.PaintSquare(b, false, fresh) then
			A.PaintIcon(b, b.glass)
		end
	end
	A.Hover(btn, look, function(self)
		ns.Tip(self, "Search quests", { { key = "By", value = "title or zone" } })
	end)
	btn:SetScript("OnClick", ns.OpenSearch)
	ns.Paint(function()
		look(btn, true)
	end)
end

-- Words at x on the field's middle, a little lower so their capitals centre on it.
local function words(on, size, color, x, right)
	local t = ns.Text(on, size, color)
	local side = right and "RIGHT" or "LEFT"
	t:SetPoint(side, box, side, U(x), -U(L.head.ink * size))
	return t
end

-- The glass, the edit box with its hint, and the tail.
local function fieldText(clip)
	local H, S = L.head, L.search
	glass = icon(clip, GLASS)
	glass:SetPoint("CENTER", box, "LEFT", U(H.ctl / 2), 0)
	edit = CreateFrame("EditBox", "CleanQuestLogSearchBox", clip)
	F.search = edit
	edit:SetPoint("LEFT", box, "LEFT", U(S.textL), -U(H.ink * S.font))
	edit:SetHeight(U(S.h))
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(40)
	edit:SetFont(ns.FRIZ, U(S.font), "")
	edit:SetTextInsets(0, 0, 0, 0)
	hint = words(edit, S.font, nil, S.textL) -- no colour of the look's: a change of look would set its alpha too
	hint:SetTextColor(S.hint[1], S.hint[2], S.hint[3])
	hint:SetText("Search quests")
	tail = CreateFrame("Frame", nil, clip)
	tail:SetAllPoints(clip)
	ghost = words(tail, S.font, C.searchInk, S.textL)
	count = words(tail, S.count.font, C.headSec, -S.count.r, true)
	box.count = count
end

-- The X that clears and shuts the search: the field's last square.
local function fieldClear()
	local S = L.search
	clear = CreateFrame("Button", nil, tail)
	clear:SetSize(U(L.head.ctl), U(L.head.ctl))
	clear:SetPoint("RIGHT", box, "RIGHT", 0, 0)
	clear.tex = icon(clear, CLEAR)
	clear.tex:SetPoint("CENTER", clear, "CENTER", 0, 0)
	local function look(over)
		A.DimIcon(clear.tex, over and 0 or 1)
		clear.tex:SetAlpha(over and 1 or S.clear)
	end
	ns.Paint(look)
	clear:SetScript("OnEnter", function(self)
		look(true)
		ns.Tip(self, "Clear search")
	end)
	clear:SetScript("OnLeave", function()
		look()
		GameTooltip:Hide()
	end)
	clear:SetScript("OnClick", ns.CloseSearch)
	edit.clearButton = clear
end

-- The field: the header's dark well at any width, the gold that lights it, and what is in it, cut off at its right end.
local function buildField(h)
	box = CreateFrame("Frame", nil, h)
	F.searchWell = box
	box.raise = 4 -- over All and Ready
	box:SetHeight(U(L.head.ctl))
	box:EnableMouse(true)
	box:Hide()
	A.Field(box)
	gild = A.Lit(box)
	gild:SetAllPoints(box)
	local clip = CreateFrame("Frame", nil, box)
	clip.raise = 2 -- over the gold
	clip:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
	clip:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -U(L.search.inR), 0)
	clip:SetClipsChildren(true)
	fieldText(clip)
	fieldClear()
	ns.LevelNew(box)
	atRest()
end

function ns.BuildSearch(h)
	buildButton(h)
	buildField(h)
	edit:SetScript("OnTextChanged", function(self)
		if ns.SetSearch then
			ns.SetSearch(self:GetText())
		end
		paint()
	end)
	edit:SetScript("OnEscapePressed", function(self)
		if (self:GetText() or "") ~= "" then
			self:SetText("")
		else
			self:ClearFocus()
		end
	end)
	edit:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	edit:SetScript("OnEditFocusGained", function()
		if not open then
			ns.OpenSearch() -- focused from elsewhere (or clicked while shutting): open it
		end
		watchClicks(true)
		paint()
	end)
	edit:SetScript("OnEditFocusLost", function(self)
		watchClicks(false)
		if (self:GetText() or ""):match("^%s*$") then
			ns.CloseSearch()
		elseif open then
			paint()
		end
	end)
	ns.Paint(function()
		put("glass", now.glass)
		paint()
	end)
end
