-- Clean Quest Log: the buttons other add-ons have put round the game's map, where our title bar is while it is docked (the user's pick "D",
-- 29 Dec 2026, docs/decisions/map.md): behind one red button of ours before the cog, there only when there are any, in a small tray it opens, a row for each add-on.
-- They are the add-ons' own buttons, moved in and nothing else of them touched, so each does and says what it always does; they go back with the
-- map (D.EmptyTray). A button on the map itself stays there. A tip says once where they went.
-- Which frames are others': UI/Map/MapGuests.lua. Sizes: L.mm.guests; the button's place: Core/Layout/Arrange.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local U = ns.U
local D = ns.MapDock

----------------------------------------
-- Whose they are, in words
----------------------------------------
local OTHER = "Other" -- those the game can't name

-- An add-on's name as the game's own list has it, without its colours, pictures and maker ("MapUtils by |cff55d2ffD4KiR |T132115:16|t").
local function nameOf(by)
	local title = by and (C_AddOns.GetAddOnMetadata(by, "Title") or by) or OTHER
	title = title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
	title = title:gsub("%s+by%s.*$", ""):gsub("^%s+", ""):gsub("%s+$", "")
	return title ~= "" and title or by -- (one that is all picture)
end

-- The add-ons' names, each once; and whether one couldn't be told.
local function names(held)
	local out, seen = {}, {}
	for _, h in ipairs(held) do
		if h.name ~= OTHER and not seen[h.name] then
			out[#out + 1] = h.name
		end
		seen[h.name] = true
	end
	return out, seen[OTHER]
end

local function tipText(held)
	local list, unknown = names(held)
	if #list ~= 1 or unknown then
		return "Your map add-ons\226\128\153 buttons are in here"
	end
	return list[1] .. (list[1]:find("s$") and "\226\128\153" or "\226\128\153s") .. " buttons are in here"
end

----------------------------------------
-- The button, its tray and the tip
----------------------------------------
local keep -- on the clock while the tray is open

local function learn()
	if ns.db and not ns.TipMapTraySeen() then
		ns.SaveTipMapTray()
	end
	if F.guestTip then
		F.guestTip:Hide()
	end
end

local function buildTray(b)
	local p = CreateFrame("Frame", nil, F.mmOver)
	F.guestTray = p
	p.names, p.rules = {}, {}
	p:Hide()
	p:EnableMouse(true)
	p.shade = ns.Round(p, "BACKGROUND", -8, "CardShade", 27 / 64)
	ns.ShadeRound(p.shade, function()
		return 0, 0, 0, L.mm.guests.tray.shadeA
	end)
	p.line = ns.PaintSolid(p:CreateTexture(nil, "BACKGROUND", nil, -7), C.edgeFoot)
	p.line:SetAllPoints(p)
	p.ground = ns.PaintSolid(p:CreateTexture(nil, "BACKGROUND", nil, -6), C.hereLit)
	p.ground:SetPoint("TOPLEFT", p, "TOPLEFT", U(L.mm.guests.line.w), -U(L.mm.guests.line.w))
	p.ground:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -U(L.mm.guests.line.w), U(L.mm.guests.line.w))
	-- (open till our button is pressed again or the window shuts: a press elsewhere may be on a menu one of theirs has opened)
	p:SetScript("OnShow", function()
		keep:Go()
		b.Light(true)
		learn()
	end)
	p:SetScript("OnHide", function(self)
		keep:Stop()
		b.Light(false)
		self:Hide() -- gone with the window: shut when that comes back
	end)
end

local function build()
	local G = L.mm.guests
	local b = CreateFrame("Button", nil, ns.frame)
	F.guestBtn = b
	b:Hide()
	b.line = ns.PaintSolid(b:CreateTexture(nil, "ARTWORK"), C.edgeFoot)
	b.line:SetSize(U(G.line.w), U(G.line.h))
	b:SetScript("OnEnter", function(self)
		local list, unknown = names(D.Guests().tray)
		if unknown then
			list[#list + 1] = #list > 0 and "other add-ons" or "Other add-ons"
		end
		ns.Tip(self, "Map buttons", { { key = table.concat(list, ", "), dim = true } })
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("OnClick", function()
		F.guestTray:SetShown(not F.guestTray:IsShown())
	end)
	ns.HeadBox.TitleButton(b, "FoldArrow", G.glyph, "FoldArrow")
	buildTray(b)
	ns.ApplyLevels()
	ns.LevelMapOver()
	ns.PlaceMapTray()
end

-- Its places in the title bar (ns.PlaceTitleRow) and under it.
function ns.PlaceMapTray()
	local b, G = F.guestBtn, L.mm.guests
	if b then
		ns.PlaceBox(b, ns.frame, G)
		b.line:SetPoint("CENTER", b, "TOPLEFT", U(G.line.x - G.x), -U(G.h / 2))
		F.guestTray:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -U(G.tray.down))
	end
end

-- Over all that lies over the map (ns.LevelMapOver: base is the topmost of that); the add-ons' own buttons follow it (seat).
function ns.LevelMapTray(base)
	if F.guestTray then
		F.guestTray:SetFrameLevel(base + L.mm.guests.tray.over)
	end
	if F.guestTip then
		ns.SetTreeLevel(F.guestTip, base + 1)
	end
end

-- The tip, till it is put away or the tray opened once.
local function showTip(held)
	if ns.TipMapTraySeen() or F.guestTray:IsShown() then
		return
	end
	local T, tip = L.mm.guests.tip, F.guestTip
	if tip == nil then
		tip = ns.HelpTip(F.mmOver, F.guestBtn, T, learn) or false
		F.guestTip = tip
		if tip then
			tip.text:SetPoint("LEFT", tip, "LEFT", U(T.x), 0)
			tip:SetPoint("TOPRIGHT", tip.arrow, "BOTTOM", U(T.right), U(T.overlap))
			ns.LevelMapOver()
		end
	end
	if tip then
		local text = tipText(held)
		if tip.said ~= text then
			tip.said = text
			tip.text:SetText(text)
			tip:SetSize(tip.text:GetStringWidth() + U(T.x + T.room), tip.text:GetStringHeight() + 2 * U(T.y))
		end
		tip:Show()
	end
end

----------------------------------------
-- In the tray, and back
----------------------------------------
-- True when f hangs, however far down, from a frame of theirs that is away, or from a button in the tray.
local function restsOn(f, g)
	for _ = 1, 8 do
		local _, rel = f:GetPoint(1)
		if type(rel) ~= "table" or not rel.GetPoint then
			return false
		elseif g.away[rel] or F.guestTray and rel:GetParent() == F.guestTray then
			return true
		end
		f = rel
	end
	return false
end

-- What it writes beside itself (Leatrix Maps' "Zone map") has no room in the tray: { its text, how clear it was }.
local function sayings(f)
	local out = {}
	local l, r = D.Box(f)
	for _, t in ipairs({ f:GetRegions() }) do
		if l and t:IsObjectType("FontString") then
			local tl, tr = D.Box(t)
			if tl and (tr <= l or tl >= r) then
				out[#out + 1] = { t, t:GetAlpha() }
			end
		end
	end
	return out
end

local function sayAgain(h)
	for _, t in ipairs(h.says) do
		t[1]:SetAlpha(t[2])
	end
end

-- The buttons shown round the map that aren't in yet, as they stand from left to right.
local function newcomers(w, g)
	local out = {}
	for _, s in ipairs(D.Strangers(w, g)) do
		local f = s.f
		if D.IsButton(f) and f:IsShown() and not ns.Protected(f) and (s.framed or D.Covers(f) or restsOn(f, g)) then
			out[#out + 1] = { f = f, name = nameOf(s.by), left = D.Box(f) or 0, n = #out }
		end
	end
	table.sort(out, function(a, b)
		if a.left ~= b.left then
			return a.left < b.left
		end
		return a.n < b.n
	end)
	return out
end

-- f in the tray with its middle at x, y; when its add-on has placed it anew meanwhile, that is where it goes back to.
local function seat(h, x, y)
	local f, p = h.f, F.guestTray
	local at, rel, to, px, py = f:GetPoint(1)
	local ours = at == "CENTER" and rel == p and to == "TOPLEFT"
	if f:GetNumPoints() ~= 1 or not ours then
		if not (h.fresh or ours) then
			h.was.points = D.Points(f)
		end
		f:ClearAllPoints()
	end
	h.fresh = nil
	if not ours or math.abs(px - x) > 0.01 or math.abs(py - y) > 0.01 then
		f:SetPoint("CENTER", p, "TOPLEFT", x, y)
	end
	local strata, level = p:GetFrameStrata(), p:GetFrameLevel() + 2
	if f:GetFrameStrata() ~= strata then
		f:SetFrameStrata(strata)
	end
	if f:GetFrameLevel() ~= level then
		f:SetFrameLevel(level)
	end
end

-- Those shown, by add-on: { { name =, wide = a slot of its, its buttons }, ... } as they came, the unnamed last; and how high a slot is. Both for
-- the largest in it.
local function groups(held)
	local T, list, by = L.mm.guests.tray, {}, {}
	local slot = T.slot
	for _, h in ipairs(held) do
		if h.f:IsShown() then
			local g = by[h.name]
			if not g then
				g = { name = h.name, wide = T.slot }
				by[h.name] = g
				table.insert(list, by[OTHER] and g ~= by[OTHER] and #list or #list + 1, g)
			end
			g[#g + 1] = h
			g.wide = math.max(g.wide, h.f:GetWidth() / L.k + T.gap)
			slot = math.max(slot, h.f:GetHeight() / L.k + T.gap)
		end
	end
	return list, slot
end

-- How high an add-on's rows are.
local function tall(g, slot)
	return math.ceil(#g / L.mm.guests.tray.row) * slot
end

-- The add-ons' names before their buttons (which start at p.from), a thin line between two, and the tray as big as all of it needs.
local function sign(p, list, slot)
	local T, wide, most = L.mm.guests.tray, 0, 0
	for i, g in ipairs(list) do
		local t = p.names[i]
		if not t then
			t = ns.Text(p, T.text, C.opt.soft)
			p.names[i] = t
			p.rules[i] = ns.PaintSolid(p:CreateTexture(nil, "ARTWORK"), C.edgeFoot)
			p.rules[i]:SetAlpha(T.lineA)
		end
		ns.SetFontSize(t, T.text)
		t:SetWidth(0)
		t:SetText(g.name)
		local w = math.min(t:GetStringWidth() / L.k, T.name)
		t:SetWidth(U(w) + 1)
		wide, most = math.max(wide, w), math.max(most, math.min(#g, T.row) * g.wide)
	end
	p.from = T.side + wide + T.side
	local w, y = p.from + most + T.pad, T.pad
	for i, t in ipairs(p.names) do
		local g = list[i]
		t:SetShown(g ~= nil)
		p.rules[i]:SetShown(g ~= nil and i > 1)
		if g then
			p.rules[i]:SetPoint("TOPLEFT", p, "TOPLEFT", U(T.side), -U(y - T.line))
			p.rules[i]:SetSize(U(w - 2 * T.side), U(T.line))
			t:SetPoint("LEFT", p, "TOPLEFT", U(T.side), -U(y + slot / 2))
			y = y + tall(g, slot) + T.line
		end
	end
	local h = y - T.line + T.pad
	p:SetSize(U(w), U(h))
	ns.PlaceRound(p.shade, nil, -T.shade, -T.shade, w + 2 * T.shade, h + 2 * T.shade, 1.5 * T.shade)
end

-- Each in its slot, an add-on's own beside its name. False when none is shown.
local function lay(held)
	local T, p = L.mm.guests.tray, F.guestTray
	local list, slot = groups(held)
	local key = slot .. "/" .. L.k
	for _, g in ipairs(list) do
		key = key .. "/" .. g.name .. #g .. "x" .. g.wide
	end
	if p.key ~= key then
		p.key = nil
		sign(p, list, slot)
		p.key = key
	end
	local y = T.pad
	for _, g in ipairs(list) do
		for n, h in ipairs(g) do
			local col, row = (n - 1) % T.row, math.floor((n - 1) / T.row)
			seat(h, U(p.from + (col + 0.5) * g.wide), -U(y + (row + 0.5) * slot))
		end
		y = y + tall(g, slot) + T.line
	end
	return #list > 0
end

-- With each look of the dock's watch (D.PutGuests): what came since is taken in, what its add-on took elsewhere is let go.
function D.FillTray(w, g)
	for i = #g.tray, 1, -1 do
		if g.tray[i].f:GetParent() ~= F.guestTray then
			sayAgain(table.remove(g.tray, i))
		end
	end
	local come = newcomers(w, g)
	if #come > 0 and not F.guestBtn then
		build()
	end
	for _, h in ipairs(come) do -- where all of them were, before the first is moved: they may hang on each other
		h.was, h.says, h.fresh = D.Whence(h.f), sayings(h.f), true
	end
	for _, h in ipairs(come) do
		h.f:SetParent(F.guestTray)
		for _, t in ipairs(h.says) do
			t[1]:SetAlpha(0)
		end
		g.tray[#g.tray + 1] = h
		g.strangers = nil -- one less on the map: read again (D.Strangers)
	end
	if F.guestBtn then
		local any = lay(g.tray)
		F.guestBtn:SetShown(any)
		if any then
			showTip(g.tray)
		else
			F.guestTray:Hide()
			if F.guestTip then
				F.guestTip:Hide()
			end
		end
	end
end

-- The map let go: each as its add-on had it.
function D.EmptyTray(g)
	local held = g.tray
	g.tray = {}
	for _, h in ipairs(held) do
		if h.f:GetParent() == F.guestTray then
			ns.Try("map guests", D.BackWhence, h.f, h.was) -- (each by itself)
		end
		sayAgain(h)
	end
	if F.guestBtn then
		F.guestBtn:Hide()
		F.guestTray:Hide()
		if F.guestTip then
			F.guestTip:Hide()
		end
	end
end

-- Open, a click on one may have its add-on place them all anew: in their slots again before the frame is drawn.
keep = ns.Watch("map tray", function()
	local g = D.Guests()
	if g then
		lay(g.tray)
	end
end)
