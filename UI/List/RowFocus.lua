-- Clean Quest Log: focus from the list, as Blizzard's own log row ("Native", the quest focus round, 15 Dec 2026). Focus
-- is the game's super-track (C_SuperTrack), so the tracker, the map and the list agree. Each quest row has the game's
-- quest icon in its left slot, the same whether tracked or not and lit while it is the focused quest, and a soft tick
-- box at its end (RowArt.lua; ticked while tracked). ListRows.lua makes and fills the rows; this file their two buttons.
local _, ns = ...
local L = ns.Layout
local K = ns.ListKit
local U = ns.U

-- The game's art: the quest icon's (POIButton's template; as Clean Quest Tracker's "game" style draws it).
local ART = {
	disc = "UI-QuestPoi-QuestNumber",
	discLit = "UI-QuestPoi-QuestNumber-SuperTracked",
	dots = "Quest-In-Progress-Icon-yellow",
	dotsLit = "Quest-In-Progress-Icon-Brown", -- dark dots on the lit disc
	turnIn = "UI-QuestIcon-TurnIn-Normal", -- the "?" of a ready quest
	glow = "UI-QuestPoi-OuterGlow",
	hover = "UI-QuestPoi-InnerGlow",
}

----------------------------------------
-- Focus (the game's super-track)
----------------------------------------
local function superTrack()
	local ST = rawget(_G, "C_SuperTrack")
	return type(ST) == "table" and ST or nil
end

-- The quest the game super-tracks, read now: C_SuperTrack's, else the old global form; nil for none or an error. The
-- one read of it (CO4): the list keeps it below; the map's marks read it each tick (UI/Frame/MapMarks.lua).
function ns.SuperTracked()
	local ST = superTrack()
	local get = ST and ST.GetSuperTrackedQuestID or rawget(_G, "GetSuperTrackedQuestID")
	if type(get) ~= "function" then
		return nil
	end
	local ok, id = pcall(get)
	return ok and type(id) == "number" and id > 0 and id or nil
end

-- The focused quest's ID, or nil: read once, then again after each SUPER_TRACKING_CHANGED (every row's fill asks).
local cur, known = nil, false
local function focused()
	if not known then
		cur, known = ns.SuperTracked(), true
	end
	return cur
end
ns.FocusedQuest = focused

-- Focuses the quest, or (nil) stops focusing: the row menu's Focus / Stop focusing, which track nothing (as Blizzard's).
function ns.SetFocus(id)
	local ST = superTrack()
	if not (ST and ST.SetSuperTrackedQuestID) then
		return false
	end
	ST.SetSuperTrackedQuestID(id or 0)
	known = false -- read again: the event may come a frame later
	return true
end

local function sound(on)
	if not ns.SoundFocus() then -- Settings > General > "Clicks and page turns"
		return
	end
	local S = rawget(_G, "SOUNDKIT")
	local id = S and (on and S.IG_MAINMENU_OPTION_CHECKBOX_ON or S.IG_MAINMENU_OPTION_CHECKBOX_OFF)
	if id then
		pcall(PlaySound, id)
	end
end

-- The quest icon's click, as the game's (POIButton.lua OnClick): on the focused quest it stops focusing; else a
-- shift-click on a tracked quest untracks it, and the quest is tracked if it isn't (at the watch
-- limit the game's red line says so and it is focused untracked, as Blizzard's is) and focused.
function ns.FocusClick(id)
	local ST = superTrack()
	if not (id and ST) then
		return
	end
	if focused() == id then
		sound(false)
		if ST.ClearAllSuperTracked then
			ST.ClearAllSuperTracked()
			known = false
		else
			ns.SetFocus(nil)
		end
		return
	end
	sound(true)
	if ns.IsTracked(id) then
		if IsShiftKeyDown() then
			ns.ToggleTrack(id)
			return
		end
	else
		ns.ToggleTrack(id)
	end
	ns.SetFocus(id)
end

-- The tick box's click and the row's shift-click: track or untrack, with the game's checkbox sound.
function ns.TrackClick(id)
	sound(not ns.IsTracked(id))
	return ns.ToggleTrack(id)
end

-- A change of focus anywhere (the tracker, the map, the arrow) lights the list's icon.
ns.On("SUPER_TRACKING_CHANGED", function()
	known = false
	if ns.Snapshot.Shown() then
		ns.RenderList()
	end
end)

----------------------------------------
-- The two buttons on a quest row
----------------------------------------
local function quest(btn)
	local r = btn.row.data
	return r and r.kind == "quest" and r.q or nil
end

local function tip(btn, lines)
	GameTooltip:SetOwner(btn, "ANCHOR_LEFT")
	GameTooltip:ClearLines()
	for _, l in ipairs(lines) do
		GameTooltip:AddLine(l[1], l[2], l[3], l[4])
	end
	GameTooltip:Show()
end

local function untip(btn)
	if GameTooltip:IsOwned(btn) then
		GameTooltip:Hide()
	end
end

-- Pointing at a button keeps its row's hover (the row's leave kept it as the pointer came onto the button: RowInput.lua).
local function enter(btn)
	local row = btn.row
	K.RowEnter(row, true)
	local q = quest(btn)
	if not q then
		return
	end
	if btn.isPoi then
		local isF, tr = focused() == q.id, ns.IsTracked(q.id)
		local r, g, b = ns.QuestTitleRGB(q)
		tip(btn, {
			{ ns.Logic.RowTitle(q, rawget(_G, "COMPLETE")), r, g, b },
			{ isF and "Focused" or tr and "Tracked" or "Not tracked", 1, 0.82, 0 },
			{ isF and "Click: Stop focusing" or "Click: Focus" .. (tr and "" or " (and track)"), 0.65, 0.65, 0.65 },
			{ "Shift-click: " .. (tr and "Untrack" or "Track"), 0.65, 0.65, 0.65 },
		})
	else
		tip(btn, { { ns.IsTracked(q.id) and "Untrack" or "Track", 1, 1, 1 } })
	end
end

local function leave(btn)
	local row = btn.row
	untip(btn)
	if not row:IsMouseOver() then -- back on the row's body, the row keeps its hover
		K.RowLeave(row)
	end
end

local function click(btn, button)
	local row, q = btn.row, quest(btn)
	if not q then
		return
	end
	if button == "RightButton" then
		ns.OpenRowMenu(row, row.data)
		return
	end
	if ns.LinkClick(q.id) then -- also on the focused quest's icon, where the game's stops focusing (the user, 23 Dec 2026)
		return
	end
	if btn.isPoi then
		ns.FocusClick(q.id)
	else
		ns.TrackClick(q.id)
	end
	if btn:IsMouseOver() then
		enter(btn) -- the tooltip says what the next click does
	end
end

local function button(row)
	local b = CreateFrame("Button", nil, row)
	b.row = row
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnEnter", enter)
	b:SetScript("OnLeave", leave)
	b:SetScript("OnClick", click)
	return b
end

local function art(parent, layer, sub, name, size)
	local t = parent:CreateTexture(nil, layer, nil, sub)
	t:SetAtlas(name)
	t.atlas = name
	t:SetSize(U(size), U(size))
	return t
end

-- A texture's atlas, set only when it changes.
local function setAtlas(t, name)
	if t.atlas ~= name then
		t:SetAtlas(name)
		t.atlas = name
	end
end

-- The quest icon (disc, glyph, the game's hover light) on a button over the left slot, and the tick box (RowArt.lua) on
-- a button at the row's end; the lit glow is the row's own texture, under its title (it spills a
-- little onto the rows round it). Made on the row's first quest.
local function makeParts(row)
	local Q = L.quest
	local P, B = Q.poi, Q.box
	local p = button(row)
	p.isPoi = true
	p:SetSize(U(Q.ready.w), U(L.row.h))
	p:SetPoint("LEFT", row, "LEFT", U(Q.padL), 0)
	row.poi = p
	row.poiDisc = art(p, "ARTWORK", 0, ART.disc, P.ring * P.art)
	row.poiDisc:SetPoint("CENTER")
	row.poiGlyph = art(p, "ARTWORK", 1, ART.dots, P.ring * P.art)
	row.poiGlyph:SetPoint("CENTER")
	local hover = art(p, "HIGHLIGHT", 0, ART.hover, P.ring * P.art)
	hover:SetPoint("CENTER")
	hover:SetBlendMode("ADD")
	row.poiGlow = art(row, "BACKGROUND", 3, ART.glow, P.ring * P.glow)
	row.poiGlow:SetAlpha(P.glowA)
	row.poiGlow:SetPoint("CENTER", p, "CENTER", 0, 0)
	local b = button(row)
	b:SetSize(U(B.w + 2 * B.hit), U(L.row.h))
	b:SetPoint("RIGHT", row, "RIGHT", -U(Q.padR - B.hit), 0)
	row.box = b
	row.check, row.checkShade = ns.SoftBox(b, B.w)
end

-- A ready quest's icon on `on`, for a settings picture (UI/Options/PageTheme.lua): its disc, and the "?" to go on it.
function ns.ReadyMark(on)
	local size = L.quest.poi.ring * L.quest.poi.art
	return art(on, "ARTWORK", 0, ART.disc, size), art(on, "ARTWORK", 1, ART.turnIn, size)
end

-- Shows the parts for quest `q` (made on the first), or (nil) hides them; `isF`: the quest is the focused one.
function K.FillFocus(row, q, isF)
	if not row.poi then
		if not q then
			return
		end
		makeParts(row)
	end
	row.poi:SetShown(q ~= nil)
	row.box:SetShown(q ~= nil)
	row.poiGlow:SetShown(q and isF and true or false)
	if q then
		row.check:SetShown(q.tracked and true or false)
		row.checkShade:SetShown(q.tracked and true or false)
		setAtlas(row.poiDisc, isF and ART.discLit or ART.disc)
		setAtlas(row.poiGlyph, q.ready and ART.turnIn or isF and ART.dotsLit or ART.dots)
	end
end
