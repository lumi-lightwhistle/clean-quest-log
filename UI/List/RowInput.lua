-- Clean Quest Log: a list row under the pointer, and its clicks. The hover has one owner: `hovered`, the row the pointer
-- is on, painted by `paint` alike on entering and after every redraw (K.Rehover from ns.DrawRows), so a redraw under a
-- still pointer keeps the hover and moves its tooltip to the quest now there (the list structure review, 15 Dec 2026).
-- The light is there at once; a heading's goes softly, a quest's at once; both wait while the wheel moves the list (the user, 23 Dec 2026,
-- docs/decisions/list-hover.md).
-- It lights nothing on the map (the user, 23 Dec 2026, docs/decisions/map-light.md). Swap's press on a row is the list's
-- too (`pressed`): the same paint draws it, a redraw keeps it and the window hiding drops it (UI/Frame/SwapPress.lua
-- says when a press is on, and squeezes). ListRows.lua makes and fills the rows.
local _, ns = ...
local L = ns.Layout
local U = ns.U
local Logic = ns.Logic
local K = ns.ListKit
local max = math.max

----------------------------------------
-- The hover
----------------------------------------
local hovered, hoverKey -- the row under the pointer; what it showed when entered (a redraw may put another quest there)
local pressed, pressKey, lifted, carried -- Swap's pressed row; its quest; slid off it while held; riding out with the list
local onPillPress -- the press began on the row's party pill (its click comes only if let go there, and the body's there)

-- What a row stands for, as a key: its kind and quest or zone.
local function key(r)
	return r and (r.kind .. ":" .. tostring(r.q and r.q.id or r.zone or r.text)) or nil
end

-- A cut title's whole name, in the game's tooltip, in the title's colour; a title that fits gets none.
local function fullName(row)
	local q = row.data and row.data.q
	if not (q and row.cut) then
		return
	end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:ClearLines()
	local r, g, b = ns.QuestTitleRGB(q)
	GameTooltip:AddLine(Logic.RowTitle(q, rawget(_G, "COMPLETE")), r, g, b)
	GameTooltip:Show()
end

----------------------------------------
-- Its light
----------------------------------------
local going, driver = {}, nil -- the rows whose light is on its way out, or waits for the list (row.glow: how much, 0 to 1), and what moves them

-- A row as it is filled now, in as much of the pointer's light as it has (K.LightRow, RowArt.lua: one light for every quest, a
-- heading's its map's own; deeper while Swap's press holds it): a zone's name whiter and its map brighter, a quest's words brighter,
-- the picked quest's own light giving way to it. The empty-list line has none.
local function paint(row)
	local r, v = row.data, row.glow or 0
	local kind = r and r.kind
	v = v * v * (3 - 2 * v) -- soft at both ends
	K.LightMap(row, kind == "zone" and v or 0) -- HereMap.lua
	K.LightSimple(row, kind == "zone" and v or 0) -- Simple.lua
	if kind == "zone" then
		K.ZoneRGB(row, r, v)
	elseif kind == "quest" then
		K.TitleRGB(row, r.q, v)
		row.sel:SetShown(v == 0 and r.q.id == ns.S.sel)
	elseif not r then
		row.memo = nil -- emptied while lit: filled afresh when its quest or heading comes back
	end
	if v > 0 and (kind == "zone" or kind == "quest") then
		K.LightRow(row, row == pressed and not lifted, v)
	else
		row.hover:Hide()
	end
end

-- All of it, or none, at once.
local function set(row, v)
	row.glow, going[row] = v, nil
	paint(row)
end

local function step(self, el)
	local wait, busy = hovered and K.Moving(), false -- ListPane.lua
	for row in pairs(going) do
		local on, v = row == hovered and not wait, row.glow or 0
		if not row:IsVisible() then
			set(row, 0)
		else
			local to = on and 1 or 0
			if not on and row.data and row.data.kind == "zone" then
				to = max(0, v - el / L.rowFade.outT)
			end
			if to ~= v then
				row.glow = to
				paint(row)
			end
			if on and row.waits then
				row.waits = nil
				fullName(row)
			end
			if to == (on and 1 or 0) and (on or row ~= hovered) then
				going[row] = nil
			else
				busy = true
			end
		end
	end
	if not busy then
		self:SetScript("OnUpdate", nil)
	end
end

-- After an error in it (ST1): every row at rest.
local guarded = ns.Guard("list light", step, function()
	for row in pairs(going) do
		pcall(set, row, 0)
	end
	going = {}
end)

-- The row's light as it should be: whole at once while it is `hovered` and the list lies still (coming softly it had no time to on a quick
-- sweep, and the headings seemed to skip), else on its way out. A quest's is gone at once too: faded, the rows left behind trailed after
-- the pointer (the user, 23 Dec 2026).
local function go(row)
	local on = row == hovered
	if (on or row.data and row.data.kind == "quest") and not (on and K.Moving()) then
		set(row, on and 1 or 0)
		return
	end
	going[row] = true
	driver = driver or CreateFrame("Frame")
	driver:SetScript("OnUpdate", guarded)
end

-- The wheel moves the list (K.Wheel): the light goes out and waits for the row the list ends on.
function K.WaitLight()
	if hovered then
		go(hovered)
	end
end

-- After a row's refill: in what light it had; if it shows something else now (the wheel brought it round), in none.
function K.KeepLight(row)
	if (row.glow or 0) > 0 then
		if row ~= hovered and key(row.data) ~= row.glowKey then
			set(row, 0)
		else
			paint(row)
		end
	end
end

-- True while the pointer is on the row's party pill (RowParty.lua), whose clicks are the row's.
local function onPill(row)
	local pill = row.pill
	return pill and pill:IsVisible() and pill:IsMouseOver() or false
end

-- True while the pointer is on one of the row's own buttons (its focus icon or tick box, RowFocus.lua) or its pill.
local function onOwnButton(row)
	local p, b = row.poi, row.box
	return onPill(row) or p and p:IsVisible() and (p:IsMouseOver() or b:IsMouseOver()) or false
end

----------------------------------------
-- Swap's press: the title a unit in and the tint deeper and squeezed while the left button holds a quest row
----------------------------------------
-- The level, and the title after it, 1 unit right and down (Blizzard's pushed title), or back where they were.
local function sinkTitle(row, down)
	local t, d = row.level, L.mm.swapMotion.sink
	if down then
		local p, rel, rp, x, y = t:GetPoint(1)
		row.titleAt = row.titleAt or { p, rel, rp, x, y }
		t:SetPoint(p, rel, rp, x + U(d), y - U(d))
	elseif row.titleAt then
		local a = row.titleAt
		row.titleAt = nil
		t:SetPoint(a[1], a[2], a[3], a[4], a[5])
	end
end

-- The press shown or given back: the title, the tint's depth (on the hovered row) and its squeeze.
local function pressLook(row, down)
	sinkTitle(row, down)
	if hovered == row and row.data then
		set(row, 1) -- a press lights it whole at once
	end
	if down then
		ns.SwapSqueeze(row.hover, L.mm.swapMotion.row)
	else
		ns.SwapLetGo(row.hover)
	end
end

-- Lets the press go at once (the window hid; `carriedOnly`: the list it rode out with has gone, from Swap's motion):
-- its squeeze, its title and, off the pointer, its tint. Nothing else holds a press, so none outlasts the list.
function ns.DropRowPress(carriedOnly)
	local row = pressed
	if not row or carriedOnly and not carried then
		return
	end
	pressed, pressKey, lifted, carried = nil, nil, nil, nil
	ns.SwapLetGo(row.hover, true)
	sinkTitle(row, false)
	set(row, hovered == row and row.data and row:IsVisible() and row:IsMouseOver() and 1 or 0)
end

-- The left button down on a quest row while Swap's list shows with its motion on (ns.SwapRowPress).
local function rowDown(row, button)
	local r = row.data
	if button == "LeftButton" and r and r.kind == "quest" and ns.SwapRowPress() then
		ns.SwapPressDone() -- a press still riding out with the last list goes now
		pressed, pressKey, lifted, carried = row, key(r), nil, nil
		onPillPress = onPill(row)
		pressLook(row, true)
	end
end

-- Let go anywhere but where it began (the row's body, or its party pill): given back, as the game sends the click only
-- there. Where it began, the click follows (rowClick).
local function rowUp(row)
	local there
	if onPillPress then
		there = onPill(row)
	else
		there = row:IsMouseOver() and not onOwnButton(row)
	end
	if pressed == row and not carried and not there then
		pressed, pressKey, lifted = nil, nil, nil
		pressLook(row, false)
	end
end

-- After the row's own click: the press rides out with the leaving list (dropped at the motion's end), else given back.
local function afterClick(row)
	if pressed ~= row then
		return
	end
	lifted = nil
	if ns.SwapMoving() == "page" then
		carried = true
	else
		pressed, pressKey = nil, nil
		pressLook(row, false)
	end
end

----------------------------------------
-- Entering and leaving
----------------------------------------
local release
local left, leftAt -- the row the pointer left last, and when

-- The game looks at the pointer once a frame: the headings a quick one jumped over since the last look, lit as if it had been on
-- each. By where the scrolled rows lie (`y`: ListPane.lua); your held card's have none.
local function jumped(row)
	local a, b = left and left.y, row.y
	if not (a and b) or leftAt ~= GetTime() or math.abs(a - b) > U(L.rowFade.leap) or K.Moving() then
		return
	end
	for _, r in ipairs(ns.F.rows) do
		if r.data and r.data.kind == "zone" and (r.y - a) * (r.y - b) < 0 then
			r.glowKey = key(r.data)
			set(r, 1)
			go(r)
		end
	end
end

-- `viaButton`: entered from its own icon or tick box (RowFocus.lua), where a held press stays given back.
local function rowEnter(row, viaButton)
	local r = row.data
	if hovered ~= row then
		jumped(row)
		if hovered then
			release(hovered) -- one hovered row, whatever order the client's leave and enter come in
		end
	end
	hovered, hoverKey, row.glowKey, row.waits = row, key(r), key(r), nil
	if not r then
		return
	end
	local repress = pressed == row and lifted and viaButton ~= true
	if repress then -- slid back on before letting go: pressed again
		lifted = nil
	end
	if repress then
		set(row, 1)
		sinkTitle(row, true)
		ns.SwapSqueeze(row.hover, L.mm.swapMotion.row)
	else
		K.KeepLight(row) -- another quest under a still pointer: in the light the last one had
		go(row)
	end
	if K.Moving() then
		row.waits = true -- its name too, once the list lies still
	else
		fullName(row)
	end
end

-- The row let go: no tooltip, its light on its way out (gone at once if it is hidden or shows something else now).
function release(row)
	if hovered == row then
		hovered, hoverKey = nil, nil
	end
	row.waits = nil
	if GameTooltip:IsOwned(row) then
		GameTooltip:Hide()
	end
	if row:IsVisible() and key(row.data) == row.glowKey then
		go(row)
	else
		set(row, 0)
	end
end

-- Every light out, at once: another copy of the list takes this one's place (ListTwin.lua).
function K.DropLight()
	if hovered then
		release(hovered)
	end
	for row in pairs(going) do
		set(row, 0)
	end
end

-- The row's leave. Onto its own icon or tick box the pointer is still on the row: the hover stays as it is (its tint
-- unchanged, no refill), and the button's leave lets it go only off the row (RowFocus.lua).
local function rowLeave(row)
	if pressed == row and not lifted and not carried then -- slid off while held: given back
		lifted = true
		sinkTitle(row, false)
		ns.SwapLetGo(row.hover)
	end
	if not onOwnButton(row) then
		left, leftAt = row, GetTime()
		release(row)
	end
end

-- After a redraw: the hovered row keeps its look; with another quest (or zone) there now, it is entered afresh (its
-- tooltip follows); gone from under the pointer (hidden, or the wheel moved it), it is let go.
function K.Rehover()
	local p = pressed
	if p and not carried and not (p.data and p:IsVisible() and key(p.data) == pressKey) then
		ns.DropRowPress() -- another quest in the pressed row (the wheel, the log changed), or it has gone
	end
	local row = hovered
	if not row then
		return
	end
	-- (the client's answer leaves out the hit area's: K.FitMouse)
	if not (row.data and row:IsVisible() and row:IsMouseOver(row.past or 0, -(row.under or 0), 0, 0)) then
		release(row)
	elseif key(row.data) ~= hoverKey then
		rowEnter(row)
	else
		paint(row)
	end
end

----------------------------------------
-- Clicks
----------------------------------------
-- A click as the game's quest log takes it: right opens the row menu (UI/List/RowMenu.lua); on a quest, a chat-link
-- click links it into the open chat box, a shift-click only tracks or untracks it (as Forever's Blizzard log: no
-- select, no page; the user, 15 Dec 2026).
local function clickAction(row, button)
	local r = row.data
	if not r or K.Sampled() then -- (the settings' example does nothing)
		return
	end
	if button == "RightButton" then
		ns.OpenRowMenu(row, r)
		return
	end
	if r.kind == "quest" and ns.LinkClick(r.q.id) then
		return
	end
	local modified = rawget(_G, "IsModifiedClick")
	-- the game's quest-watch click (shift unless rebound)
	if r.kind == "quest" and (modified and modified("QUESTWATCHTOGGLE") or not modified and IsShiftKeyDown()) then
		ns.TrackClick(r.q.id)
		return
	end
	if r.kind == "zone" then
		Logic.ToggleZone(ns.S, ns.cdb.closed, r.zone)
		K.clicked = r.zone -- its arrow turns (RowArt.lua)
		ns.RenderList()
		K.clicked = nil
		K.ShowZone(r.zone) -- ListPane.lua
	elseif r.kind == "quest" and not ns.Opt.PicksKind(r.q) then -- (its colours' page: UI/Options/PageNames.lua)
		ns.PickQuest(r.q.id) -- with Swap, its page takes the list's place (UI/Frame/Swap.lua)
	end
end

local function rowClick(row, button)
	clickAction(row, button)
	afterClick(row)
end

K.RowEnter, K.RowLeave, K.RowClick, K.RowDown, K.RowUp = rowEnter, rowLeave, rowClick, rowDown, rowUp
