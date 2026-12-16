-- Clean Quest Log: the list header's search, after Clean Quest Tracker's search box. The glass leads the header;
-- clicking it (or anything that focuses the box) grows a well over the All | Ready tabs, which fade and slip right,
-- while the header goes dark. Typing filters the list (ns.SetSearch); a count and an X sit at the right. Enter or a
-- click elsewhere keeps the filter (resting); Esc clears, a second Esc leaves; an empty box or the X shuts it back to
-- the glass. The edit box is F.search (CleanQuestLogSearchBox).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local U = ns.U
local GLASS = "Search" -- CQT's Media/Search.tga (tools/make_art.py)
local CLEAR = "Interface\\FriendsFrame\\ClearBroadcastIcon"

local box, edit, btn, hint, count, clear, glass, band
local open = false

----------------------------------------
-- Motion: the well's width, eased out over L.search.dur (one at a time)
----------------------------------------
local mover = CreateFrame("Frame")
local function tween(from, to, set, done)
	local dur, t = L.search.dur, 0
	mover:SetScript("OnUpdate", ns.Guard("search motion", function(_, e)
		t = t + e
		local p = math.min(1, t / dur)
		set(from + (to - from) * (1 - (1 - p) ^ 3))
		if p >= 1 then
			mover:SetScript("OnUpdate", nil)
			if done then
				done()
			end
		end
	end, function() -- after an error (ST1): the well at its end (tried: one that fails again can't stop the done)
		ns.Try("search motion", set, to)
		if done then
			done()
		end
	end))
	ns.Try("search motion", set, from) -- the first frame guarded as the rest
end

----------------------------------------
-- Painting
----------------------------------------
local function hfade(tex, rgb, a, b)
	tex:SetTexture("Interface\\Buttons\\WHITE8X8")
	local ok = false
	if CreateColor then
		ok = pcall(tex.SetGradient, tex, "HORIZONTAL", CreateColor(rgb[1], rgb[2], rgb[3], a),
			CreateColor(rgb[1], rgb[2], rgb[3], b))
	end
	if not ok and tex.SetGradientAlpha then
		pcall(tex.SetGradientAlpha, tex, "HORIZONTAL", rgb[1], rgb[2], rgb[3], a, rgb[1], rgb[2], rgb[3], b)
	end
end

-- The lit line's pieces, chained edge to edge (L.search.stops: share of the width, alpha).
local function layLine(w)
	local st = L.search.stops
	for i, piece in ipairs(box.line) do
		piece:SetWidth(U(math.max(0.01, (st[i + 1][1] - st[i][1]) * w)))
	end
end

-- Typing: well deep, line gold, text light. Resting (a filter kept, no focus): well faded, line and text bronze.
local function paint()
	local S = L.search
	local typing = edit:HasFocus()
	local text = edit:GetText() or ""
	local a = typing and 1 or S.well.rest
	box.fill:SetAlpha(a)
	for _, e in ipairs(box.edges) do
		e:SetAlpha(a)
	end
	if box.typing ~= typing then
		box.typing = typing
		local rgb = typing and C.gold or C.searchRest
		for i, piece in ipairs(box.line) do
			hfade(piece, rgb, S.stops[i][2], S.stops[i + 1][2])
		end
	end
	local ink = typing and C.searchInk or C.searchRest
	edit:SetTextColor(ink[1], ink[2], ink[3])
	local g = typing and C.gold or C.searchRest
	glass:SetVertexColor(g[1], g[2], g[3])
	hint:SetShown(typing and text == "")
	clear:SetShown(text ~= "")
	count:SetShown(text ~= "")
end

-- The header under the well, q of the way open (0 shut, 1 open): the tabs faded by L.search.tabsGone (hidden at 0, so
-- they take no clicks) and slipped right; the band dark in step.
local function underWell(q)
	local S, h = L.search, F.listHead
	local a = math.max(0, 1 - q / S.tabsGone)
	for _, r in ipairs({ F.all, F.ready, h.divider }) do
		r:SetAlpha(a)
		r:SetShown(a > 0)
	end
	F.listTabsDX = S.slip * q
	ns.PlaceListTabs()
	band:SetAlpha(q)
	band:SetShown(q > 0)
end

----------------------------------------
-- Opening and shutting
----------------------------------------
-- The well's full width: from the glass to the tabs' end.
local function fullW()
	return F.searchX[2] - F.searchX[1]
end

local function setW(w)
	box:SetWidth(U(w))
	layLine(w)
	local shut = L.head.ctl
	underWell(math.min(1, math.max(0, (w - shut) / math.max(1, fullW() - shut))))
end

function ns.SearchOpen()
	return open
end

function ns.OpenSearch()
	if open then
		edit:SetFocus()
		return
	end
	open = true
	btn:Hide()
	box:Show()
	tween(L.head.ctl, fullW(), setW)
	edit:SetFocus()
	paint()
end

function ns.CloseSearch()
	if not open then
		return
	end
	open = false
	if (edit:GetText() or "") ~= "" then
		edit:SetText("")
	end
	edit:ClearFocus()
	tween(box:GetWidth() / L.k, L.head.ctl, setW, function()
		if not open then
			box:Hide()
			btn:SetShown(ns.Idea("search"))
		end
	end)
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
-- Placing (ns.RenderToolbar sets F.searchX: from the glass's left to the tabs' end)
----------------------------------------
-- Glass and well at the room's left end; the count shown out of the quests the list filters (ready ones on Ready).
function ns.PlaceSearch()
	local h, X = F.listHead, F.searchX
	if not (btn and X) then
		return
	end
	local S = L.search
	ns.HeadAt(btn, h, X[1])
	box:ClearAllPoints()
	box:SetPoint("TOPLEFT", h, "TOPLEFT", U(X[1]), 0)
	edit:SetWidth(U(math.max(1, fullW() - S.textL - S.textR)))
	if open and not mover:GetScript("OnUpdate") then
		setW(fullW())
	end
	local M, n = ns.M, 0
	for _, r in ipairs(ns.rows or {}) do
		if r.kind == "quest" then
			n = n + 1
		end
	end
	local total = M and (ns.S.flt == "ready" and M.readyN or M.count) or 0
	count:SetText(n .. "/" .. total)
end

----------------------------------------
-- Building (from ns.BuildToolbar's list header)
----------------------------------------
-- The glass button: the header's tab look, the glass in the labels' colour.
local function buildButton(h)
	local H, S = L.head, L.search
	btn = CreateFrame("Button", nil, h)
	F.searchBtn = btn
	btn:SetSize(U(H.ctl), U(H.ctl))
	local lit = btn:CreateTexture(nil, "BACKGROUND")
	lit:SetAllPoints(btn)
	local hv = L.pageHead.map.hover
	local hc = C.searchHover
	lit:SetColorTexture(hc[1], hc[2], hc[3], hv[2])
	lit:Hide()
	btn.glass = btn:CreateTexture(nil, "ARTWORK")
	ns.Media(btn.glass, GLASS)
	btn.glass:SetSize(U(S.glass), U(S.glass))
	btn.glass:SetPoint("CENTER", btn, "CENTER", 0, 0)
	local c = C.headLabel
	btn.glass:SetVertexColor(c[1], c[2], c[3])
	btn:SetScript("OnEnter", function(self)
		lit:Show()
		local o = C.headHover
		self.glass:SetVertexColor(o[1], o[2], o[3])
		ns.Tip(self, "Search quests", { { key = "By", value = "title or zone" } })
	end)
	btn:SetScript("OnLeave", function(self)
		lit:Hide()
		self.glass:SetVertexColor(c[1], c[2], c[3])
		GameTooltip:Hide()
	end)
	btn:SetScript("OnClick", ns.OpenSearch)
end

-- The well's frame: its vertical fill (C.searchWell, S.well.bottom to .top; flat .top where gradients fail) and
-- its two edges.
local function wellFrame(h)
	local H, S = L.head, L.search
	box = CreateFrame("Frame", nil, h)
	F.searchWell = box
	box:SetHeight(U(H.cap + H.line))
	box:SetFrameLevel(h:GetFrameLevel() + 5)
	box:SetClipsChildren(true)
	box:EnableMouse(true)
	box:Hide()
	box.fill = box:CreateTexture(nil, "BACKGROUND")
	box.fill:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
	box.fill:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, 0)
	box.fill:SetHeight(U(H.cap))
	box.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
	local k = C.searchWell
	local ok = CreateColor and pcall(box.fill.SetGradient, box.fill, "VERTICAL",
		CreateColor(k[1], k[2], k[3], S.well.bottom), CreateColor(k[1], k[2], k[3], S.well.top))
	if not ok then
		box.fill:SetColorTexture(k[1], k[2], k[3], S.well.top)
	end
	box.edges = {}
	for _, side in ipairs({ "LEFT", "RIGHT" }) do
		local e = box:CreateTexture(nil, "BACKGROUND", nil, 1)
		local g = C.headDivider
		e:SetColorTexture(g[1], g[2], g[3], S.edge)
		e:SetPoint("TOP" .. side, box, "TOP" .. side, 0, 0)
		e:SetSize(U(H.divider.w), U(H.cap))
		box.edges[#box.edges + 1] = e
	end
end

-- The lit line over the foot line's gold: one piece per L.search.stops span, chained left to right.
local function wellLine()
	local H, S = L.head, L.search
	box.line = {}
	for i = 1, #S.stops - 1 do
		local piece = box:CreateTexture(nil, "ARTWORK")
		piece:SetHeight(U(H.under.h))
		if i == 1 then
			piece:SetPoint("TOPLEFT", box, "TOPLEFT", 0, -U(H.under.y))
		else
			piece:SetPoint("TOPLEFT", box.line[i - 1], "TOPRIGHT", 0, 0)
		end
		box.line[i] = piece
	end
end

-- The glass, the edit box with its hint and the count, centred on the well's cap (mid: its middle).
local function wellText(mid)
	local H, S = L.head, L.search
	glass = box:CreateTexture(nil, "ARTWORK")
	ns.Media(glass, GLASS)
	glass:SetSize(U(S.glass), U(S.glass))
	glass:SetPoint("CENTER", box, "TOPLEFT", U(H.ctl / 2), -U(mid))
	edit = CreateFrame("EditBox", "CleanQuestLogSearchBox", box)
	F.search = edit
	edit:SetPoint("LEFT", box, "TOPLEFT", U(S.textL), -U(mid))
	edit:SetHeight(U(S.h))
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(40)
	edit:SetFont(ns.FRIZ, U(S.font), "")
	edit:SetTextInsets(0, 0, 0, 0)
	hint = ns.Text(edit, S.font, S.hint, nil, nil, false)
	hint:SetPoint("LEFT", edit, "LEFT", 0, 0)
	hint:SetText("Search quests")
	count = ns.Text(box, S.count.font, C.headSec)
	box.count = count
	count:SetPoint("RIGHT", box, "TOPRIGHT", -U(S.count.r), -U(mid))
end

-- The X that clears and shuts the search, from the well's right.
local function wellClear(mid)
	local S = L.search
	clear = CreateFrame("Button", nil, box)
	clear:SetSize(U(S.clear.w), U(S.clear.w))
	clear:SetPoint("RIGHT", box, "TOPRIGHT", -U(S.clear.r), -U(mid))
	clear.tex = clear:CreateTexture(nil, "ARTWORK")
	clear.tex:SetAllPoints(clear)
	clear.tex:SetTexture(CLEAR)
	clear.tex:SetAlpha(S.clear.rest)
	clear:SetScript("OnEnter", function(self)
		self.tex:SetAlpha(1)
		ns.Tip(self, "Clear search")
	end)
	clear:SetScript("OnLeave", function(self)
		self.tex:SetAlpha(S.clear.rest)
		GameTooltip:Hide()
	end)
	clear:SetScript("OnClick", ns.CloseSearch)
	edit.clearButton = clear
end

-- The band: the header's fill gone dark behind an open search (under the tabs and the well).
local function buildBand(h)
	local H, S = L.head, L.search
	band = h:CreateTexture(nil, "BACKGROUND", nil, 2)
	F.searchBand = band
	band:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0)
	band:SetPoint("TOPRIGHT", h, "TOPRIGHT", 0, 0)
	band:SetHeight(U(H.cap))
	local b = C.searchBand
	band:SetColorTexture(b[1], b[2], b[3], S.band)
	band:Hide()
end

-- The well: as tall as the header, clipping what it holds while it grows; glass and text from its left, count and X
-- from its right.
local function buildWell(h)
	local H = L.head
	wellFrame(h)
	wellLine()
	local mid = H.cap / 2
	wellText(mid)
	wellClear(mid)
	box:SetWidth(U(H.ctl))
	layLine(H.ctl)
	buildBand(h)
end

function ns.BuildSearch(h)
	buildButton(h)
	buildWell(h)
	edit:SetScript("OnTextChanged", function(self)
		local text = self:GetText() or ""
		if ns.SetSearch then
			ns.SetSearch(text)
		end
		if open and text == "" and not self:HasFocus() then
			ns.CloseSearch() -- emptied from outside (a quest opened from elsewhere): back to the glass
		else
			paint()
		end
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
	paint()
end
