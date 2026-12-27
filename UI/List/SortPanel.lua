-- Clean Quest Log: the panel the sort button opens (round 54, 23 Dec 2026, docs/decisions/list-sort.md, the user's pick "6B"):
-- the game's order or your own, the groups of headings as small headings to drag into it, and the quests in each zone, easiest
-- or hardest first, the ready ones mixed in, at the top or at the bottom. Drawn as the game's own menu (its art, rows and
-- round ticks); it stays open while you pick, the list following each pick, and shuts as a menu does: on a click elsewhere,
-- or as the list goes. What the picks make of the list: Settings/Sorting.lua. Sizes: L.sort.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.ListKit
local U = ns.U
local abs, max, min, floor = math.abs, math.max, math.min, math.floor

----------------------------------------
-- What it holds, top to bottom
----------------------------------------
-- A setting's name and its choices (Settings/Rows.lua), the groups under the one they are for, a line between two.
local ROWS = {}
for i, field in ipairs({ "sortGroups", "sortQuests", "sortReady" }) do
	local p = ns.SETTINGS[field]
	ROWS[#ROWS + 1] = i > 1 and { line = true } or nil
	ROWS[#ROWS + 1] = { title = p.label }
	for _, c in ipairs(p.o) do
		ROWS[#ROWS + 1] = { text = c[2], field = field, value = c[1] }
	end
	ROWS[#ROWS + 1] = field == "sortGroups" and { strips = true } or nil
end

-- Each group's name, and whose picture stands for it: a map (Mount Hyjal's), or a place's by its area (L.headPlace.at:
-- Blackrock Depths, Molten Core, Alterac Valley).
local GROUPS = {
	zone = { name = "Zones", map = 2482 },
	dungeon = { name = "Dungeons", area = 1584, k = 1 },
	raid = { name = "Raids", area = 2717, k = 2 },
	battleground = { name = "Battlegrounds", area = 2597, k = 3 },
}

local function rowH(r)
	return r.strips and L.sort.strips.room or r.line and L.sort.line or L.sort.row
end

----------------------------------------
-- The game's menu: its ground, a title, a divider, a row with a round tick
----------------------------------------
-- Its ground twice: once is a little clear, and the list would show through the words.
function ns.MenuGround(p)
	local G = L.sort.ground
	for i = 1, 2 do
		local t = p:CreateTexture(nil, "BACKGROUND", nil, i - 8)
		if not ns.Atlas(t, "common-dropdown-bg") then
			ns.PaintSolid(t, C.hereLit)
		end
		t:SetPoint("TOPLEFT", p, "TOPLEFT", -U(G.x), U(G.y))
		t:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", U(G.x), -U(G.y))
	end
end

local function tickArt(b, atlas, sub)
	local T = L.sort.tick
	local t = b:CreateTexture(nil, "ARTWORK", nil, sub)
	ns.Atlas(t, atlas)
	t:SetSize(U(T.w), U(T.w))
	t:SetPoint("LEFT", b, "LEFT", U(T.x), 0)
	return t
end

local function choice(p, r)
	local T = L.sort.tick
	local b = CreateFrame("Button", nil, p)
	b.spec = r
	local hot = b:CreateTexture(nil, "HIGHLIGHT")
	hot:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
	hot:SetBlendMode("ADD")
	hot:SetAllPoints()
	tickArt(b, "common-dropdown-tickradial", 0)
	b.tick = tickArt(b, "common-dropdown-icon-radialtick-yellow", 1)
	b.label = ns.Text(b, L.sort.font, C.white)
	b.label:SetPoint("LEFT", b, "LEFT", U(T.x + T.w + T.gap), 0)
	b.label:SetText(r.text)
	b:SetScript("OnClick", function()
		ns.KeepSettings({ [r.field] = r.value })
	end)
	return b
end

----------------------------------------
-- A group to drag: a small heading
----------------------------------------
-- The one pressed: { strip, at = its place in the order, from = where the pointer pressed, grab = that far down it, y = the
-- pointer's, last seen, held = picked up: the pointer has moved }.
local drag

-- Where the group at place i starts, down from the first's place.
local function slotY(i)
	return (i - 1) * L.sort.strips.step
end

local function strip(p, group)
	local S, G = L.sort.strips, GROUPS[group]
	local w = L.sort.w - 2 * L.sort.inset.x
	local s = CreateFrame("Button", nil, p)
	s.group = group
	s:SetSize(U(w), U(S.h))
	-- held: its shadow on the panel, and a ground of its own
	s.under = ns.Solid(s, "BACKGROUND", 0, 0, 0, 1, -7)
	s.under:SetAllPoints()
	s.shade = ns.Round(s, "BACKGROUND", -8, "CardShade", 27 / 64)
	ns.ShadeRound(s.shade, function()
		return 0, 0, 0, S.lift.a
	end)
	-- the heading, its arrow's room off to the left
	local row = K.MakeRow(s)
	s.row = row
	row.heads, row.fixed = "map", true -- in full and as it is made, though the list's own are picked plain or another size
	row:EnableMouse(false)
	row:SetPoint("TOPLEFT", s, "TOPLEFT", -U(S.hang), -U(L.headMap.over))
	local at = L.headPlace.at[G.area]
	s.data = { kind = "zone", zone = G.name, open = false, count = 0, w = w + S.hang, h = L.zone.base,
		place = G.map and { ui = G.map, at = L.headMap.at[G.map] } or { pic = at, k = G.k } }
	K.FillRow(row, s.data, w + S.hang)
	for _, key in ipairs({ "fold", "foldShade", "count" }) do
		row[key]:Hide()
	end
	if row.placeIcon then
		row.placeIcon:SetPoint("CENTER", row, "RIGHT", -U(S.icon), 0)
	end
	s.grip = s:CreateTexture(nil, "OVERLAY")
	ns.Media(s.grip, "GripDots")
	ns.PaintVertex(s.grip, C.grip)
	s.grip:SetSize(U(S.grip.w), U(S.grip.h))
	s.grip:SetPoint("CENTER", s, "LEFT", U(S.grip.x), 0)
	return s
end

-- One as it is now: greyed while the game's order is picked, bright under the pointer, brightest and lifted while held.
local function paintStrip(s)
	local S = L.sort.strips
	local held, off = drag ~= nil and drag.held and drag.strip == s or false, ns.Setting("sortGroups") ~= "mine"
	local hot = held or (s.over and not (drag and drag.held)) or false
	s:SetAlpha(off and not hot and S.off.a or 1)
	K.WashMap(s.row, off and not hot and S.off.grey or 0)
	K.LightMap(s.row, hot)
	K.ZoneRGB(s.row, s.data, hot)
	s.grip:SetAlpha(hot and S.grip.hot or S.grip.a)
	s.under:SetShown(held)
	if held then
		local out = S.lift.shade -- all round it; the art's corners are 1.5 times that
		ns.PlaceRound(s.shade, nil, -out, -out, L.sort.w - 2 * L.sort.inset.x + 2 * out, S.h + 2 * out, 1.5 * out)
	else
		ns.HideRound(s.shade)
	end
end

-- Every group at its place, but the held one, which is at the pointer.
local function placeStrips()
	local p, S = F.sortPanel, L.sort.strips
	for i, group in ipairs(ns.Setting("sortMine")) do
		local s = p.strips[group]
		if not (drag and drag.held and drag.strip == s) then
			s:SetPoint("TOPLEFT", p, "TOPLEFT", U(L.sort.inset.x), -U(p.stripsY + slotY(i)))
		end
		paintStrip(s)
	end
end

----------------------------------------
-- Dragging one
----------------------------------------
-- The pointer, in units down from where the first group starts.
local function pointer()
	local p = F.sortPanel
	local _, y = GetCursorPosition()
	return ((p:GetTop() or 0) - y / p:GetEffectiveScale()) / L.k - p.stripsY
end

local dragging -- on the clock while one is held
local function drop()
	local s = drag and drag.strip
	drag = nil
	dragging:Stop()
	if s then
		ns.SetTreeLevel(s, F.sortPanel:GetFrameLevel() + 1)
		placeStrips()
	end
end

-- Picking one up picks your own order: it is what you are changing.
local function pickUp()
	drag.held = true
	ns.SetTreeLevel(drag.strip, F.sortPanel:GetFrameLevel() + L.sort.strips.over)
	if ns.Setting("sortGroups") == "mine" then
		placeStrips()
	else
		ns.SetSortMine(ns.Setting("sortMine"))
	end
end

-- The pressed one is picked up as the pointer moves (a click alone picks nothing), then follows it between the first place
-- and the last; as it crosses half-way into another, the order is that one, and the list with it.
dragging = ns.EachFrame("sort drag", function()
	local S = L.sort.strips
	if not (drag and IsMouseButtonDown("LeftButton")) then
		drop()
		return false
	end
	local y = pointer()
	if y == drag.y then
		return true
	end
	drag.y = y
	if not drag.held then
		if abs(y - drag.from) < S.slip then
			return true
		end
		pickUp()
	end
	local order = ns.Setting("sortMine")
	local top = max(0, min(slotY(#order), y - drag.grab))
	drag.strip:SetPoint("TOPLEFT", F.sortPanel, "TOPLEFT", U(L.sort.inset.x - S.lift.x), -U(F.sortPanel.stripsY + top - S.lift.y))
	local to = floor(top / S.step + 0.5) + 1
	if to ~= drag.at then
		local from = drag.at
		drag.at = to
		ns.SetSortMine(Logic.MoveGroup(order, from, to)) -- draws the list, and the panel after it
	end
	return true
end, drop)

-- From the press, not the game's OnDragStart: that comes only once the pointer has moved some way, and the group would trail
-- behind it by as much (seen in game, 23 Dec 2026).
local function press(s, button)
	if button ~= "LeftButton" then
		return
	end
	drop()
	local y = pointer()
	for i, group in ipairs(ns.Setting("sortMine")) do
		if group == s.group then
			drag = { strip = s, at = i, from = y, grab = y - slotY(i), y = y }
		end
	end
	dragging:Go()
end

----------------------------------------
-- With a controller (UI/Pad/PadKeys.lua): A picks a group up, Up and Down carry it, A puts it down, B back where it was
----------------------------------------
local before -- the picks as one was picked up

local function place()
	drag.strip:SetPoint("TOPLEFT", F.sortPanel, "TOPLEFT", U(L.sort.inset.x - L.sort.strips.lift.x),
		-U(F.sortPanel.stripsY + slotY(drag.at) - L.sort.strips.lift.y))
end

function ns.SortCarried()
	return drag ~= nil and drag.pad == true
end

function ns.SortPress(stop)
	if ns.SortCarried() then
		drop()
	elseif stop and stop.group then
		drop()
		before = { sortGroups = ns.Setting("sortGroups"), sortMine = ns.Setting("sortMine") }
		for i, group in ipairs(before.sortMine) do
			if group == stop.group then
				drag = { strip = stop, at = i, pad = true }
			end
		end
		pickUp()
		place()
	elseif stop and stop.Click then
		stop:Click("LeftButton")
	end
end

-- One place on with what is carried; false when nothing is.
function ns.SortCarry(way)
	if not ns.SortCarried() then
		return false
	end
	local order, from = ns.Setting("sortMine"), drag.at
	local to = max(1, min(#order, from + way))
	if to ~= from then
		order, drag.at = Logic.MoveGroup(order, from, to), to
		ns.SetSortMine(order)
		place()
	end
	return true
end

function ns.SortBack()
	if ns.SortCarried() then
		ns.KeepSettings(before)
		drop()
	else
		F.sortPanel:Hide()
	end
end

function ns.SortStart()
	local p = F.sortPanel
	return ns.Setting("sortGroups") == "mine" and p.strips[ns.Setting("sortMine")[1]] or p.choices[1]
end

----------------------------------------
-- The panel
----------------------------------------
-- Over the list, on the header's controls (F.listCtl): it goes with them.
local function build()
	local S = L.sort
	local p = CreateFrame("Frame", nil, F.listCtl)
	F.sortPanel = p
	p.raise = S.raise -- over the list's rows and your zone's card (kept by ns.SetTreeLevel)
	p:SetFrameLevel(F.listCtl:GetFrameLevel() + p.raise)
	p:Hide()
	p:EnableMouse(true)
	ns.MenuGround(p)
	p.choices, p.strips = {}, {}
	local w, y = S.w - 2 * S.inset.x, S.inset.top
	for _, r in ipairs(ROWS) do
		local h = rowH(r)
		if r.title then
			local t = ns.Text(p, S.font, C.gold)
			t:SetPoint("LEFT", p, "TOPLEFT", U(S.inset.x), -U(y + h / 2))
			t:SetText(r.title)
		elseif r.line then
			local t = p:CreateTexture(nil, "ARTWORK")
			t:SetTexture("Interface\\Common\\UI-TooltipDivider-Transparent")
			ns.Place(t, p, S.inset.x, y, w, h)
		elseif r.strips then
			p.stripsY = y + S.strips.top
			for group in pairs(GROUPS) do
				local s = strip(p, group)
				p.strips[group] = s
				s:SetScript("OnEnter", function(self)
					self.over = true
					paintStrip(self)
				end)
				s:SetScript("OnLeave", function(self)
					self.over = nil
					paintStrip(self)
				end)
				s:SetScript("OnMouseDown", press)
				s:SetScript("OnMouseUp", drop)
			end
		else
			local b = choice(p, r)
			ns.Place(b, p, S.inset.x, y, w, h)
			p.choices[#p.choices + 1] = b
		end
		y = y + h
	end
	p:SetSize(U(S.w), U(y + S.inset.foot))
	-- a press anywhere but on it or its button (whose own click shuts it) shuts it, as the game's menus
	local watch = ns.Elsewhere("sort", function()
		p:Hide()
	end, p, F.sortButton)
	p:SetScript("OnShow", function()
		watch(true)
	end)
	p:SetScript("OnHide", function(self)
		watch(false)
		drop()
		self:Hide() -- gone with the list: shut when that comes back
	end)
	ns.Paint(K.FillSortPanel)
end

-- Its ticks and groups as the picks are now, its place under the button; nothing while shut.
function K.FillSortPanel()
	local p = F.sortPanel
	if not (p and p:IsShown()) then
		return
	end
	for _, b in ipairs(p.choices) do
		b.tick:SetShown(ns.Setting(b.spec.field) == b.spec.value)
	end
	placeStrips()
	local size = ns.ListHeadFold()
	p:SetPoint("TOPRIGHT", F.sortButton, "BOTTOMRIGHT", U(L.listHead.foldGap + size + L.sort.out), -U(L.sort.down))
end

function K.ToggleSortPanel()
	if not F.sortPanel then
		build()
	end
	F.sortPanel:SetShown(not F.sortPanel:IsShown())
	K.FillSortPanel()
end
