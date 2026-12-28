-- Clean Quest Log: the list's row pool: making a row, filling a quest or zone row (the colours: Core/QuestColors.lua;
-- hover and clicks: RowInput.lua). UI/List/ListPane.lua draws them through ns.ListKit.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local max, min = math.max, math.min
local K = ns.ListKit

local ICON_MEDIA = { pvp = "PvPIcon", chain = "ChainLink" }

local U = ns.U

----------------------------------------
-- Rows
----------------------------------------
local function textW(fs)
	return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()) / L.k
end

-- Cuts a name to the longest start (whole letters, trailing spaces dropped) that fits `room` units with "..." after it,
-- and sizes the font string to it, so " (Complete)" sits right after the dots. The client's own cut leaves its "..."
-- up to 11 units short of the width and still measures the whole name.
local function cutName(fs, name, room)
	local ends = {}
	for pos, ch in name:gmatch("()([%z\1-\127\194-\244][\128-\191]*)") do
		ends[#ends + 1] = pos + #ch - 1
	end
	local function try(n)
		fs:SetText((name:sub(1, ends[n] or 0):gsub("%s+$", "")) .. "...")
		return textW(fs)
	end
	local lo, hi = 0, #ends -- the most letters that fit: lo fits (or is none), hi + 1 doesn't
	while lo < hi do
		local mid = math.floor((lo + hi + 1) / 2)
		if try(mid) <= room then
			lo = mid
		else
			hi = mid - 1
		end
	end
	local w = try(lo)
	fs:SetWidth(U(w + 0.1))
end
ns.CutName = cutName -- (the chain header's next step: UI/Page/PageChain.lua)

-- A quest row's words in its colours, brighter by `v` of the pointer's light, 0 (or none) to 1 (at rest a dim one on your zone's
-- card a little, C.hereBright: round 53): the title and its tag, and the level, a little fainter unless its colour is its own
-- (ns.QuestInk).
local function titleRGB(row, q, v)
	local r, g, b, level, k = ns.QuestInk(q)
	k = row.mine and k or 1
	k = k + (C.lightBright - k) * (v or 0)
	local function lit(v)
		return min(1, v * k)
	end
	ns.InkRGB(row.title, lit(r), lit(g), lit(b))
	ns.InkRGB(row.tag, lit(r), lit(g), lit(b))
	ns.InkRGB(row.level, lit(level[1]), lit(level[2]), lit(level[3]), level[4])
end

-- A zone's name: gold for yours (UI/List/ListHere.lua; the setting zoneHigh), white under the pointer (`v` of its light, 0 to 1; true: all).
local function zoneRGB(row, r, v)
	local c = Logic.Between(r.here and ns.Setting("zoneHigh") and C.hereName or C.zone, C.white, v == true and 1 or v or 0)
	ns.Ink(row.name, c)
end

local function makeRow(area)
	local row = CreateFrame("Button", nil, area)
	row:SetHeight(U(L.row.h))
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	K.MakeLights(row) -- RowArt.lua
	local F1, F2 = ns.Type.body, ns.Type.small -- until K.DressRow: a heading in the sort panel keeps them (row.fixed)
	row.name = ns.Text(row, F1, C.zone)
	row.name:SetPoint("LEFT", row, "LEFT", U(L.zone.x), 0)
	row.count = ns.Text(row, F2, C.count)
	row.count:SetPoint("CENTER", row, "RIGHT", -U(L.quest.padR + L.quest.box.w / 2), 0) -- over the quests' tick boxes
	K.MakeHeading(row) -- its arrow
	-- quest row parts: the left slot holds the game's quest icon, the row's end its tick box (UI/List/RowFocus.lua), the
	-- level right after the icon, the title right after that and the chain icon after its words; a complete quest shows by its
	-- title's colour
	local Q = L.quest
	row.chain = row:CreateTexture(nil, "ARTWORK")
	ns.Media(row.chain, ICON_MEDIA.chain)
	ns.PaintGold(row.chain)
	row.chain:SetSize(U(Q.chain), U(Q.chain))
	row.title = ns.Text(row, F1)
	row.level = ns.Text(row, F1)
	K.PlaceLevel(row)
	row.title:SetPoint("LEFT", row.level, "RIGHT", U(Q.level.gap), 0)
	row.tag = ns.Text(row, F1)
	row.tag:SetPoint("LEFT", row.title, "RIGHT", 0, 0)
	row.types = {}
	for n = 1, 3 do
		local t = row:CreateTexture(nil, "ARTWORK")
		t:SetSize(U(Q.icons.size), U(Q.icons.size))
		row.types[n] = t
	end
	row.right = ns.Text(row, Q.right.font, C.right)
	row.right:SetJustifyH("RIGHT")
	row.none = ns.Text(row, F1, C.count)
	row.none:SetPoint("LEFT", row, "LEFT", U(L.zone.padL), 0)
	row:SetScript("OnEnter", K.RowEnter) -- RowInput.lua
	row:SetScript("OnLeave", K.RowLeave)
	row:SetScript("OnClick", K.RowClick)
	row:SetScript("OnMouseDown", K.RowDown)
	row:SetScript("OnMouseUp", K.RowUp)
	row:Hide()
	return row
end

-- What a row is sized by.
local function sizes()
	local Z, Q = L.zone, L.quest
	return table.concat({ Z.font, Z.countFont, Z.simple and 1 or 0, L.row.font, Q.level.x, Q.padL, L.k }, "/")
end

local painted = 0 -- the times the rows' words had their first colours again (ns.PaintAll)
ns.Paint(function()
	painted = painted + 1
end)

-- How the list looks now: those sizes, a pixel of the screen (its lines, and words as wide as the game draws them at the
-- window's scale: at another's width a whole name is cut) and the theme's colours. A row last filled in another look is dressed
-- anew (K.FillRow), so no part of one has to know what else can change it.
function K.NoteLook()
	K.look = sizes() .. "/" .. ns.Pixel() .. "/" .. painted
end

-- A quest row's level, and the title after it: a press sinks them a unit right and down (Blizzard's pushed title; RowInput.lua).
function K.PlaceLevel(row)
	local d = row.sunk and L.mm.swapMotion.sink or 0
	row.level:SetPoint("LEFT", row, "LEFT", U(L.quest.level.x + d), -U(d))
end

-- The row's words in the sizes picked (Core/Layout/ListSize.lua), its icon and level as far in; all it remembers of what it shows is let
-- go here, and nowhere else: the fill after it does every part.
function K.DressRow(row)
	local Z, font = L.zone, L.row.font
	ns.SetFontSize(row.name, Z.font)
	K.PlaceHeading(row, Z.simple or row.simple or false) -- Simple.lua
	for _, key in ipairs({ "title", "level", "tag", "none" }) do
		ns.SetFontSize(row[key], font)
	end
	K.PlaceLevel(row)
	if row.poi then
		row.poi:SetPoint("LEFT", row, "LEFT", U(L.quest.padL), 0)
	end
	if row.hereTag then
		row.hereTag.zone = nil -- measured again (HereArt.lua)
	end
	row.memo, row.h, row.sized, row.look = nil, nil, sizes(), K.look
end

-- A quest row's own parts (chain, tag, quest icon and tick box, type icons, band) are set by K.FillQuest,
-- which always follows for a quest row; they are hidden here whenever a row changes to another kind (not only from a
-- quest: so no part shown out of turn outlasts the change; the list structure review, 15 Dec 2026).
local ZONE_PARTS = { "fold", "foldShade", "name", "count" }

local function showParts(row, kind)
	if row.kind == kind then
		return
	end
	row.kind, row.memo = kind, nil
	local zone, quest = kind == "zone", kind == "quest"
	for _, key in ipairs(ZONE_PARTS) do
		row[key]:SetShown(zone)
	end
	K.ClearHeading(row) -- Simple.lua
	row.title:SetShown(quest)
	row.level:SetShown(quest)
	row.right:SetShown(quest)
	row.none:SetShown(kind == "none")
	if not zone then
		K.FillMap(row, nil) -- a heading's slice of its map (HeadMap.lua)
	end
	if not quest then -- every quest part, whatever the row was: nothing of an earlier kind can stay shown
		row.chain:Hide()
		row.tag:Hide()
		K.FillParty(row, nil)
		K.FillFocus(row, nil)
		for _, t in ipairs(row.types) do
			t:Hide()
		end
		row.sel:Hide()
	end
end

-- The level, the title and its tag, in the quest's colours; returns name, tag.
local function fillTitle(row, q)
	local level, name, tag = Logic.RowTitleParts(q, COMPLETE)
	row.level:SetText(level)
	row.title:SetText(name)
	row.tag:SetText(tag)
	row.tag:SetShown(tag ~= "")
	titleRGB(row, q)
	return name, tag
end

-- The right text (ice when ready, else the right colour); returns its width in units.
local function inkRight(row, ready)
	local c = ready and C.ice or C.right
	ns.Ink(row.right, c)
end

local function fillRight(row, q)
	local rt, ready = Logic.RightText(q)
	row.right:SetText(rt)
	inkRight(row, ready)
	return rt ~= "" and row.right:GetStringWidth() / L.k or 0
end

-- The words' colours alone, as the look has them now: one goes over into the next (UI/Frame/Blend.lua).
function K.InkRow(row)
	local r = row.on and row.data
	if r and r.kind == "quest" then
		titleRGB(row, r.q)
		inkRight(row, select(2, Logic.RightText(r.q)))
	elseif r and r.kind == "zone" then
		K.ZoneRGB(row, r)
	end
end

-- The title's width: whole, or cut with "..." to the `room` (units) the row's right parts leave.
local function fitTitle(row, name, tag, room)
	local tagW = tag ~= "" and row.tag:GetStringWidth() / L.k or 0
	local V, room = L.quest.level, room - tagW
	local avail = room - L.quest.x
	local natural = textW(row.title)
	if natural > avail then -- the level measured only when it matters: one shorter than the widest leaves more
		avail = max(0, room - V.x - textW(row.level) - V.gap)
	end
	row.cut = natural > avail + 0.5 -- cut: the full name shows on hover
	if row.cut then
		cutName(row.title, name, avail)
	else
		row.title:SetWidth(U(natural + 0.1))
	end
end

-- Right to left before the tick box, `box.gap` apart: the party pill (pt, of quest id: RowParty.lua), the right text, the type icons
-- (`icons.gap` apart); the unused icons hidden. Returns where the words' room ends (units from the row's left).
local function placeRight(row, icons, pt, rowW, rightW, id)
	local Q = L.quest
	local G = Q.box.gap
	local x = K.FillParty(row, pt, rowW - Q.padR - Q.box.w - G, id)
	if rightW > 0 then
		row.right:SetPoint("RIGHT", row, "LEFT", U(x), 0)
		x = x - rightW - G
	end
	for n = #icons, 1, -1 do
		local t = row.types[n]
		ns.Media(t, ICON_MEDIA[icons[n]])
		t:ClearAllPoints()
		t:SetPoint("LEFT", row, "LEFT", U(x - Q.icons.size), 0)
		t:Show()
		x = x - Q.icons.size - (n > 1 and Q.icons.gap or G)
	end
	for n = #icons + 1, #row.types do
		row.types[n]:Hide()
	end
	return x
end

-- The chain icon, `link` after the quest's words (the user's pick "72", 23 Dec 2026: docs/decisions/list.md): its name, or its
-- " (Complete)" (tag).
local function placeChain(row, on, tag)
	local after = tag ~= ""
	if on and row.chainTag ~= after then -- placed only when it moves
		row.chainTag = after
		row.chain:SetPoint("LEFT", after and row.tag or row.title, "RIGHT", U(L.quest.link), 0)
	end
	row.chain:SetShown(on)
end

-- A row's memo (C11): each kind of row names its fill's inputs once (QUEST_MEMO, ZONE_MEMO),
-- and both the compare and the keep walk that list, so no input is compared but not kept, or kept but not compared. A
-- model record is never changed once built (a real change builds new ones), so the inputs say everything the fill
-- reads. True when the row already shows these values (in the list's order); else they are kept, in the row's one
-- memo table while its kind stays, and the caller fills the row.
local function memoSame(row, keys, ...)
	local m = row.memo
	if m and m.keys == keys then
		local i, n = 1, #keys
		while i <= n and m[keys[i]] == (select(i, ...)) do
			i = i + 1
		end
		if i > n then
			return true
		end
	else
		m = { keys = keys }
		row.memo = m
	end
	for i = 1, #keys do
		m[keys[i]] = (select(i, ...))
	end
	return false
end
K.MemoSame = memoSame

-- The record, the selection, whether it is of a chain, the width, the focus, the party pill's count and names, and whether it is on
-- your zone's card.
local QUEST_MEMO = { "q", "isSel", "chain", "rowW", "isF", "party", "mine" }

-- One quest row: the quest icon, the level ("[59D]"), the title (cut with "..."; a ready quest's
-- " (Complete)" after it, always whole) and the chain icon after them, then from the right: the tick box, the party pill, the
-- right text and the type icons, 4 apart (placeRight); the picked quest's row softly lit. The list never shows a quest's XP
-- (decisions/list.md, 17 Dec 2026).
local function fillQuest(row, q, rowW, mine)
	local chainOn = q.linked or ns.Questie and ns.Questie.HasChain(q.id) or false
	local isSel = q.id == ns.S.sel
	local isF = ns.FocusedQuest() == q.id
	local pt = ns.Party.ListEntry(q.id)
	mine = mine or K.OpenDrawn(q.zone) -- on an opened zone's drawing (OpenZone.lua) as on your card
	if memoSame(row, QUEST_MEMO, q, isSel, chainOn, rowW, isF, pt and pt.key or false, mine) then
		return
	end
	row.mine = mine
	K.FillFocus(row, q, isF)
	local name, tag = fillTitle(row, q)
	local rightW = fillRight(row, q)
	local icons = Logic.RowIcons(q)
	local room = placeRight(row, icons, pt, rowW, rightW, q.id)
	fitTitle(row, name, tag, chainOn and room - L.quest.chain - L.quest.link or room)
	placeChain(row, chainOn, tag)
	row.sel:SetShown(isSel)
end

local ZONE_MEMO = { "zone", "open", "count", "w", "here" }

-- Your zone's heading (r.here, round 41: UI/List/ListHere.lua) has its name gold; with no quests (r.empty) no count.
local function fillZone(row, r)
	local here = r.here and (ns.Setting("zoneHigh") and "high" or true) or false
	if memoSame(row, ZONE_MEMO, r.zone, r.open, r.count or -1, row.w or 0, here) then -- row.w: its width in units (ns.DrawRows)
		return
	end
	K.FillFold(row, r)
	row.name:SetText(r.zone)
	zoneRGB(row, r)
	row.count:SetText(r.count and tostring(r.count) or "")
end

-- Every row made, your zone's held ones first (they lie over the others): fn(row).
function K.EachRow(fn)
	for _, row in ipairs(ns.F.listHeld and ns.F.listHeld.rows or {}) do
		fn(row)
	end
	for _, row in ipairs(ns.F.rows) do
		fn(row)
	end
end

function ns.InkList()
	K.EachRow(K.InkRow)
end

K.MakeRow, K.ShowParts, K.FillQuest, K.FillZone = makeRow, showParts, fillQuest, fillZone
K.TitleRGB, K.ZoneRGB = titleRGB, zoneRGB
