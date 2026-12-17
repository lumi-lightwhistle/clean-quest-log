-- Clean Quest Log: a list row under the pointer, and its clicks. The hover has one owner: `hovered`, the row the pointer
-- is on, painted by `look` alike on entering and after every redraw (K.Rehover from ns.DrawRows), so a redraw under a
-- still pointer keeps the hover and moves its tooltip and map glow to the quest now there (the list structure review,
-- 15 Dec 2026). Swap's press on a row is the list's too (`pressed`): the same paint draws it, a redraw keeps it and the
-- window hiding drops it (UI/Frame/SwapPress.lua says when a press is on, and squeezes). ListRows.lua makes and fills
-- the rows.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U
local Logic = ns.Logic
local min = math.min
local K = ns.ListKit

-- A quest row's hover and Swap's press: gradient from / to, flat (no gradient); hover's 4th: the zone's white wash
local TINT = L.mm.swapMotion.tint -- { hover, press }

----------------------------------------
-- The hover
----------------------------------------
local hovered, hoverKey -- the row under the pointer; what it showed when entered (a redraw may put another quest there)
local pressed, pressKey, lifted, carried -- Swap's pressed row; its quest; slid off it while held; riding out with the list

-- What a row stands for, as a key: its kind and quest or zone.
local function key(r)
	return r and (r.kind .. ":" .. tostring(r.q and r.q.id or r.zone or r.text)) or nil
end

-- The quest a row stands for (a quest row or one of its goal rows), else nil.
local function rowQuest(r)
	return r and (r.kind == "quest" or r.kind == "goal") and r.q and r.q.id or nil
end

-- A cut title's whole name, in the game's tooltip, in the title's colour; a title that fits gets none.
local function fullName(row, q)
	if not row.cut then
		return
	end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:ClearLines()
	local r, g, b = ns.QuestTitleRGB(q)
	GameTooltip:AddLine(Logic.RowTitle(q, rawget(_G, "COMPLETE")), r, g, b)
	GameTooltip:Show()
end

-- The one painter of a quest row's hover tint (here and Swap's press, UI/Frame/SwapPress.lua), so every row's hover is
-- alike: the quest's hue at one brightness (ns.QuestHoverRGB) fading left to right, T[1] to T[2] (T[3] flat where the
-- client has no gradient). Every value is set each time, so nothing earlier stays.
function ns.PaintRowHover(row, q, T)
	local h = row.hover
	local cr, cg, cb = ns.QuestHoverRGB(q)
	h:SetColorTexture(1, 1, 1, 1)
	if not ns.Gradient(h, "HORIZONTAL", cr, cg, cb, T[1], cr, cg, cb, T[2]) then
		h:SetColorTexture(cr, cg, cb, T[3])
	end
	h:Show()
end

-- The press's depth on a row's tint (row.pressD: 0 the hover's, 1 the press's) eases to its goal over the press's
-- time (L.mm.swapMotion.press, as the squeeze), down and up alike: a deeper tint in one frame read as a jolt (the user,
-- 17 Dec 2026: "like butter"). Only the tint is painted as it eases; a row that hides or loses its tint takes its goal.
local easing, easer = {}, nil -- row -> the depth it eases to; the frame that steps them
local MIX = {}

local function mix(d)
	local H, P = TINT.hover, TINT.press
	for i = 1, 3 do
		MIX[i] = H[i] + (P[i] - H[i]) * d
	end
	return MIX
end

local function ease(_, elapsed)
	local step, any = elapsed / L.mm.swapMotion.press, false
	for row, goal in pairs(easing) do
		local d, r = row.pressD or 0, row.data
		if r and r.kind == "quest" and row.hover:IsShown() and row:IsVisible() then
			d = goal > d and min(goal, d + step) or math.max(goal, d - step)
			ns.PaintRowHover(row, r.q, mix(d))
		else
			d = goal
		end
		row.pressD = d
		if d == goal then
			easing[row] = nil
		else
			any = true
		end
	end
	if not any then
		easer:SetScript("OnUpdate", nil)
	end
end

-- The tint for a quest row whose press goes to `goal` (1 held, 0 not): where it stands, easing there if it isn't.
local function pressTint(row, goal)
	if (row.pressD or 0) ~= goal then
		easing[row] = goal
		easer = easer or CreateFrame("Frame")
		easer:SetScript("OnUpdate", ease)
	else
		easing[row] = nil
	end
	return mix(row.pressD or 0)
end

-- The hovered look of a row as it is filled now: Blizzard's bars' own (ListBz.lua); a zone's white wash and name; an
-- unselected quest's tint (deeper while pressed) and brighter title (brightness 1.25). The selected quest and the
-- empty-list line have none. A band already shown is only repainted: shown again mid-squeeze it would draw as a small
-- square (in game).
local function look(row)
	local r = row.data
	if row.kind == "bz" then
		K.BzHover(row, true)
		return
	end
	if r.kind == "zone" then
		row.hover:SetColorTexture(1, 1, 1, TINT.hover[4])
		row.hover:Show()
		row.name:SetTextColor(1, 1, 1)
	elseif r.kind == "quest" and r.q.id ~= ns.S.sel then
		local cr, cg, cb = ns.QuestTitleRGB(r.q)
		K.TitleRGB(row, min(1, cr * C.lightBright), min(1, cg * C.lightBright), min(1, cb * C.lightBright))
		ns.PaintRowHover(row, r.q, pressTint(row, (row == pressed and not lifted) and 1 or 0))
	else
		row.hover:Hide()
	end
end

-- True while the pointer is on one of the row's own buttons (its focus icon or tick box, RowFocus.lua).
local function onOwnButton(row)
	local p, b = row.poi, row.box
	return p and p:IsVisible() and (p:IsMouseOver() or b:IsMouseOver()) or false
end

----------------------------------------
-- Swap's press: the title a unit in and the tint deeper and squeezed while the left button holds a quest row
----------------------------------------
-- The title 1 unit right and down (Blizzard's pushed title), or back where it was.
local function sinkTitle(row, down)
	local t, d = row.title, L.mm.swapMotion.sink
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
		look(row)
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
	row.pressD, easing[row] = nil, nil -- at once, with the squeeze
	ns.SwapLetGo(row.hover, true)
	sinkTitle(row, false)
	if hovered == row and row.data and row:IsVisible() and row:IsMouseOver() then
		look(row)
	else
		row.hover:Hide()
	end
end

-- The left button down on a quest row while Swap's list shows with its motion on (ns.SwapRowPress).
local function rowDown(row, button)
	local r = row.data
	if button == "LeftButton" and row.kind ~= "bz" and r and r.kind == "quest" and ns.SwapRowPress() then
		ns.SwapPressDone() -- a press still riding out with the last list goes now
		pressed, pressKey, lifted, carried = row, key(r), nil, nil
		pressLook(row, true)
	end
end

-- Let go off the row (or over its own icon or tick box): given back. Over the row, its click follows (rowClick).
local function rowUp(row)
	if pressed == row and not carried and (not row:IsMouseOver() or onOwnButton(row)) then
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

-- `viaButton`: entered from its own icon or tick box (RowFocus.lua), where a held press stays given back.
local function rowEnter(row, viaButton)
	local r = row.data
	if hovered and hovered ~= row then
		release(hovered) -- one hovered row, whatever order the client's leave and enter come in
	end
	hovered, hoverKey = row, key(r)
	ns.MarkHover(rowQuest(r)) -- its place on the docked map (UI/Frame/MapMarks.lua)
	if not r then
		return
	end
	local repress = pressed == row and lifted and viaButton ~= true
	if repress then -- slid back on before letting go: pressed again
		lifted = nil
	end
	look(row)
	if repress then
		sinkTitle(row, true)
		ns.SwapSqueeze(row.hover, L.mm.swapMotion.row)
	end
	if row.kind ~= "bz" and r.kind == "quest" then
		fullName(row, r.q)
	end
end

-- The row as at rest: no tint, no tooltip, no map glow, its title or zone name in its own colour.
function release(row)
	if hovered == row then
		hovered, hoverKey = nil, nil
	end
	ns.MarkHover(nil)
	row.hover:Hide()
	if GameTooltip:IsOwned(row) then
		GameTooltip:Hide()
	end
	if row.kind == "bz" then
		K.BzHover(row, false)
		return
	end
	local r = row.data
	if r and r.kind == "zone" then
		row.name:SetTextColor(C.zone[1], C.zone[2], C.zone[3])
	elseif r and r.kind == "quest" and r.q.id ~= ns.S.sel then
		K.TitleRGB(row, ns.QuestTitleRGB(r.q))
	end
end

-- The row's leave. Onto its own icon or tick box the pointer is still on the row: the hover stays as it is (its map
-- glow and tint unchanged, no refill), and the button's leave lets it go only off the row (RowFocus.lua).
local function rowLeave(row)
	if pressed == row and not lifted and not carried then -- slid off while held: given back
		lifted = true
		sinkTitle(row, false)
		ns.SwapLetGo(row.hover)
	end
	if not onOwnButton(row) then
		release(row)
	end
end

-- The hovered row, or nil (ns.DrawRows leaves its tint alone: hiding and showing it again would blink it).
function K.Hovered()
	return hovered
end

-- After a redraw: the hovered row keeps its look; with another quest (or zone) there now, it is entered afresh (tooltip
-- and map glow follow); gone from under the pointer (hidden, or the wheel moved it), it is let go.
function K.Rehover()
	local p = pressed
	if p and not carried and not (p.data and p:IsVisible() and key(p.data) == pressKey) then
		ns.DropRowPress() -- another quest in the pressed row (the wheel, the log changed), or it has gone
	end
	local row = hovered
	if not row then
		return
	end
	if not (row.data and row:IsVisible() and row:IsMouseOver()) then
		release(row)
	elseif key(row.data) ~= hoverKey then
		rowEnter(row)
	else
		look(row)
	end
end

----------------------------------------
-- Clicks
----------------------------------------
-- A click as the game's quest log takes it: right opens the row menu (UI/List/RowMenu.lua); on a quest, a chat-link
-- click links it into the open chat box, a shift-click only tracks or untracks it (as Forever's Blizzard log: no
-- select, no page; the user, 15 Dec 2026). A goal row (Blizzard's bars) clicks as its quest's row.
local function clickAction(row, button)
	local r = row.data
	if r and r.kind == "goal" then
		r = r.quest
	end
	if not r then
		return
	end
	if button == "RightButton" then
		ns.OpenRowMenu(row, r)
		return
	end
	local modified = rawget(_G, "IsModifiedClick")
	if r.kind == "quest" and modified and modified("CHATLINK") and ns.ChatBox() then
		ns.LinkQuest(r.q.id)
		return
	end
	-- the game's quest-watch click (shift unless rebound)
	if r.kind == "quest" and (modified and modified("QUESTWATCHTOGGLE") or not modified and IsShiftKeyDown()) then
		ns.TrackClick(r.q.id)
		return
	end
	if r.kind == "zone" then
		Logic.ToggleZone(ns.S, ns.cdb.closed, r.zone)
		ns.RenderList()
	elseif r.kind == "quest" then
		ns.PickQuest(r.q.id) -- with Swap, its page takes the list's place (UI/Frame/Swap.lua)
	end
end

local function rowClick(row, button)
	clickAction(row, button)
	afterClick(row)
end

K.RowEnter, K.RowLeave, K.RowClick, K.RowDown, K.RowUp = rowEnter, rowLeave, rowClick, rowDown, rowUp
