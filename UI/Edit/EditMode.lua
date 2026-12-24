-- Clean Quest Log: Edit mode (round 68, the user's go, 24 Dec 2026, docs/decisions/edit-mode.md): while it is on, a click on any
-- part of the log opens that part's settings beside it. Its switch is in the title bar (EditSwitch.lua), a card over the map
-- says it is on (EditCard.lua). Its layer lies over the log and takes the clicks; the wheel goes through, so the list and the
-- page still scroll, and the header's and the title bar's buttons are left to themselves. Off with the switch, with the log, as
-- a fight starts, and as the settings window opens; the log is then as the player left it.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local px = ns.Px
local E, K = ns.Edit, ns.Opt
local B, S = L.edit.box, L.edit.card
local max, min = math.max, math.min

local layer
local boxes = {} -- by key, and `all`: each built the first time it opens
local shown -- the one that is open
local picked -- the part it was opened from: { key, id }, and `y`, its middle
local view -- the list, the page or the chain

----------------------------------------
-- What is on screen
----------------------------------------
local function drawer()
	return F.drawer and F.drawer:IsVisible() and L.mmChain ~= "tab"
end

local function viewNow()
	if not ns.S.swapOpen then
		return "list"
	end
	return F.drawer and F.drawer:IsVisible() and "steps" or "page"
end

-- What the chain's view needs that isn't there.
local function noChain()
	if not ns.Questie.Loaded() then
		return "Load Questie to use this"
	end
	return not K.HasChain() and "None of your quests are part of a chain" or nil
end

----------------------------------------
-- Placing the card and the open box (units, from the window's top left)
----------------------------------------
-- The map's room beside the drawer, when that lies over the map: from, to.
local function room()
	local m, W = L.mmBox.map, L.wing
	local from, to = m.x, m.x + m.w
	if drawer() then
		if W.x + W.w / 2 < m.x + m.w / 2 then
			from = W.x + W.w + L.mm.chain.edge
		else
			to = W.x - L.mm.chain.edge
		end
	end
	return from, to
end

local function placeCard()
	local w = px(E.LayCard())
	local from, to = room()
	local x = L.mmBox.side == "right" and min(from + px(S.x), to - w) or max(to - px(S.x) - w, from)
	ns.Place(E.card, layer, x, L.mmBox.map.y + px(S.y), w, px(S.h))
	return x, w
end

local function placeBox(cardX, cardW)
	local m, right = L.mmBox.map, L.mmBox.side == "right"
	local from, to = room()
	local w, h, gap = px(B.w), px(shown.h), px(B.beside)
	local top, foot = m.y + px(S.y + S.h + B.under), m.y + m.h - gap
	local x, y = right and cardX or cardX + cardW - w, top
	local at = shown.def and shown.def.at
	if at == "foot" then
		y = foot - h
	elseif shown.def and not at then -- beside the part: at the panel's side of the map, or by the chain over it
		local byPanel = right
		if picked.clip == "chain" and drawer() then
			byPanel = to < m.x + m.w
		end
		x = byPanel and to - gap - w or from + gap
		y = picked.y - px(B.up)
	end
	ns.Place(shown, layer, x, max(top, min(y, foot - h)), w, h)
end

----------------------------------------
-- What takes the clicks
----------------------------------------
local catchers = {}
local over -- the one under the pointer

local function click()
	local tabs = F.chainTabs
	for _, b in ipairs(tabs and tabs:IsVisible() and tabs.tabs or {}) do
		if b:IsMouseOver() then
			b:Click() -- the chain's own two tabs work as usual
			return
		end
	end
	local it = E.Under()
	if it then
		E.Open(it)
	end
end

local function catcher(name)
	local b = CreateFrame("Button", nil, layer)
	b.raise = 1
	b:SetScript("OnEnter", function(self)
		over = self
	end)
	b:SetScript("OnLeave", function(self)
		over = over ~= self and over or nil
	end)
	b:SetScript("OnHide", function(self)
		over = over ~= self and over or nil
	end)
	b:SetScript("OnClick", ns.Guard("edit click", click))
	catchers[name] = b
	return b
end

-- As the window is laid out now. The path's ends with its last step (the map's own buttons stand after it); the title's leaves
-- the book and the switch, and an unlocked window's to its dragging.
local function placeCatchers()
	local m, P, X = L.mmBox.map, L.list, L.sec
	ns.Place(catchers.map, layer, m.x, m.y, m.w, m.h)
	ns.Place(catchers.panel, layer, P.x, P.y, P.w, X.bot - P.y)
	for name, on in pairs({ book = F.bookBack, back = F.swapBack, xp = F.footer }) do
		if on then
			catchers[name]:SetAllPoints(on)
		end
	end
	local t, sw = catchers.title, F.editSwitch
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", ns.frame, "TOPLEFT", ns.U(L.bookBack.x + L.bookBack.w), -ns.U(L.cog.y - 3))
	t:SetPoint("BOTTOMRIGHT", sw, "BOTTOMLEFT", -ns.U(4), -ns.U(3))
end

-- Those whose part comes and goes, each frame.
local function followCatchers()
	catchers.back:SetShown(F.swapBack ~= nil and F.swapBack:IsVisible())
	catchers.xp:SetShown(F.footer ~= nil and F.footer:IsVisible())
	catchers.title:SetShown(not ns.Unlocked())
	local path, last = F.mmPath, nil
	for _, s in ipairs(path and path:IsVisible() and path.steps or {}) do
		last = s.on and s.point or last
	end
	local c = catchers.path
	c:SetShown(last ~= nil)
	if last and (c.last ~= last or c.from ~= path.from) then
		c.last, c.from = last, path.from
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", path, "TOPLEFT", ns.U(path.from), 0)
		c:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", 0, 0)
	end
end

----------------------------------------
-- Opening and shutting a box
----------------------------------------
-- The middle of region r, down from the window's top.
local function middle(r)
	local from, to, top = r:GetTop(), r:GetBottom(), layer:GetTop()
	return from and to and top and (top - (from + to) / 2) / L.k or 0
end

function E.Fit()
	if shown and L.mmBox then
		placeBox(placeCard())
	end
end

local function paintCard()
	E.PaintCard(view, shown ~= nil and shown == boxes.all, noChain())
end

function E.Shut()
	if shown then
		E.ShutWheel()
		K.Rest()
		shown:Hide()
		shown, picked = nil, nil
		GameTooltip_Hide()
		paintCard()
	end
end

local function open(key, build)
	E.Shut()
	if not boxes[key] then
		boxes[key] = build()
		ns.LevelNew(boxes[key])
	end
	shown = boxes[key]
	E.Remember(shown, shown.specs, shown.colours or shown.def and shown.def.colours ~= nil)
end

local function show()
	shown:Show()
	E.Fit()
	K.Refresh()
	paintCard()
end

-- The box of part `it` (one of E.Read's).
function E.Open(it)
	local same = picked and picked.key == it.key
	if not same then
		open(it.key, function()
			return E.BuildBox(layer, E.BOXES[it.key])
		end)
	end
	picked = { key = it.key, id = it.id, clip = it.clip, y = middle(it.a) }
	show()
end

function E.OpenAll()
	if shown and shown == boxes.all then
		E.Shut()
		return
	end
	open("all", function()
		return E.BuildAll(layer)
	end)
	show()
end

function E.Box() -- test hook
	return shown, picked
end

-- The list, the page or the chain to click in. All colours stays open, so what one changes can be looked at in each; a part's
-- own box goes with its part.
function E.Show(v)
	if v ~= viewNow() then
		if shown ~= boxes.all then
			E.Shut()
		end
		K.ShowLog(v)
	end
end

----------------------------------------
-- Each frame while it is on
----------------------------------------
local function tick()
	local now = viewNow()
	if view ~= now then
		view = now
		paintCard()
		ns.PlaceEdit()
	end
	followCatchers()
	local items, n = E.Read()
	local at = over and E.Under() or nil
	local group = E.KindShown()
	if group then
		n = E.ReadMore(group)
	elseif picked then
		group = E.GROUP[picked.key] or picked.key
	end
	E.Mark(items, n, picked, group, at)
end

----------------------------------------
-- The layer
----------------------------------------
local function begin()
	if F.options then
		F.options:Hide()
	end
	layer:SetScale(ns.frame:GetScale())
	view = viewNow()
	if ns.ListHidden() then
		K.ShowLog("list")
	end
	ns.PlaceEdit()
	paintCard()
	ns.PaintEditSwitch()
	layer:SetScript("OnUpdate", ns.Guard("edit mode", tick, ns.EndEdit))
	ns.Stack(true)
end

local function finish()
	layer:SetScript("OnUpdate", nil)
	E.Shut()
	K.Rest()
	K.ShowLog(nil) -- the log as the player left it
	ns.PaintEditSwitch()
	GameTooltip_Hide()
end

-- A toplevel on UIParent, as the settings window is: over the docked map, which draws over the log's own children.
local function create()
	local f = ns.frame
	layer = CreateFrame("Frame", nil, UIParent)
	F.edit = layer
	layer:SetToplevel(true)
	layer:SetFrameStrata(f:GetFrameStrata())
	layer:SetAllPoints(f)
	layer:Hide()
	for _, name in ipairs({ "map", "panel", "path", "title", "xp", "back", "book" }) do
		catcher(name)
	end
	catchers.back.raise, catchers.book.raise = 2, 2 -- over the path's and the title's
	E.BuildMarks(layer)
	E.BuildCard(layer)
	layer:SetScript("OnShow", begin)
	layer:SetScript("OnHide", finish)
	f:HookScript("OnHide", function() -- the log shut: this goes with it, and is off when the log opens again
		ns.EndEdit()
	end)
	ns.SetTreeLevel(layer, f:GetFrameLevel() + 12)
end

-- The card, the open box and what takes the clicks, on the window as it is laid out now (UI/Frame/Mode.lua).
function ns.PlaceEdit()
	if not (layer and layer:IsShown() and L.mmBox) then
		return
	end
	placeCatchers()
	local x, w = placeCard()
	if shown then
		placeBox(x, w)
	end
end

function ns.Editing()
	return layer ~= nil and layer:IsShown()
end

function ns.EndEdit()
	if ns.Editing() then
		layer:Hide()
	end
end

-- The title bar's switch. Never in a fight: the map and Blizzard's own buttons are locked then.
function ns.ToggleEdit()
	if ns.Editing() then
		ns.EndEdit()
	elseif ns.db and ns.frame and ns.frame:IsShown() and not ns.InCombat() then
		if not layer then
			create()
		end
		layer:Show()
	end
end

ns.On("PLAYER_REGEN_DISABLED", function()
	ns.EndEdit()
end)
