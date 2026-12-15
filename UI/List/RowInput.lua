-- Clean Quest Log: a list row under the pointer, and its clicks. The hover has one owner: `hovered`, the row the pointer
-- is on, painted by `look` alike on entering and after every redraw (K.Rehover from ns.DrawRows), so a redraw under a
-- still pointer keeps the hover and moves its tooltip and map glow to the quest now there (the list structure review,
-- 15 Dec 2026). ListRows.lua makes and fills the rows; Swap's press: UI/Frame/SwapPress.lua.
local _, ns = ...
local C = ns.C
local Logic = ns.Logic
local min = math.min
local K = ns.ListKit

-- A quest row's hover: gradient from / to, flat (no gradient), white (no `light`); Swap's press: Layout mm.swapMotion.tint
local HOVER = { 0.19, 0.02, 0.12, 0.07 } -- alpha

----------------------------------------
-- The hover
----------------------------------------
local hovered, hoverKey -- the row under the pointer; what it showed when entered (a redraw may put another quest there)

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
-- alike: with `light`, the quest's hue at one brightness (ns.QuestHoverRGB) fading left to right, T[1] to T[2] (T[3]
-- flat where the client has no gradient); else white at T[4]. Every value is set each time, so nothing earlier stays.
function ns.PaintRowHover(row, q, T)
	local h = row.hover
	if ns.Idea("light") then
		local cr, cg, cb = ns.QuestHoverRGB(q)
		h:SetColorTexture(1, 1, 1, 1)
		local ok = CreateColor and pcall(h.SetGradient, h, "HORIZONTAL", CreateColor(cr, cg, cb, T[1]),
			CreateColor(cr, cg, cb, T[2]))
		if not ok then
			h:SetColorTexture(cr, cg, cb, T[3])
		end
	else
		h:SetColorTexture(1, 1, 1, T[4])
	end
	h:Show()
end

-- The hovered look of a row as it is filled now: Blizzard's bars' own (ListBz.lua); a zone's white wash and name; an
-- unselected quest's tint and brighter title (brightness 1.25). The selected quest and the empty-list line have none.
local function look(row)
	local r = row.data
	if row.kind == "bz" then
		K.BzHover(row, true)
		return
	end
	local light = ns.Idea("light")
	if r.kind == "zone" then
		row.hover:SetColorTexture(1, 1, 1, HOVER[4])
		row.hover:Show()
		if light then
			row.name:SetTextColor(1, 1, 1)
		end
	elseif r.kind == "quest" and r.q.id ~= ns.S.sel then
		if light then
			local cr, cg, cb = ns.QuestTitleRGB(r.q)
			K.TitleRGB(row, min(1, cr * C.lightBright), min(1, cg * C.lightBright), min(1, cb * C.lightBright))
		end
		ns.PaintRowHover(row, r.q, HOVER)
	else
		row.hover:Hide()
	end
end

local release

local function rowEnter(row)
	local r = row.data
	if hovered and hovered ~= row then
		release(hovered) -- one hovered row, whatever order the client's leave and enter come in
	end
	hovered, hoverKey = row, key(r)
	ns.MarkHover(rowQuest(r)) -- its place on the docked map (UI/Frame/MapMarks.lua)
	if not r then
		return
	end
	look(row)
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

-- True while the pointer is on one of the row's own buttons (its focus icon or tick box, RowFocus.lua).
local function onOwnButton(row)
	local p, b = row.poi, row.box
	return p and p:IsVisible() and (p:IsMouseOver() or b:IsMouseOver()) or false
end

-- The row's leave. Onto its own icon or tick box the pointer is still on the row: the hover stays as it is (its map
-- glow and tint unchanged, no refill), and the button's leave lets it go only off the row (RowFocus.lua).
local function rowLeave(row)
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
local function rowClick(row, button)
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

K.RowEnter, K.RowLeave, K.RowClick = rowEnter, rowLeave, rowClick
