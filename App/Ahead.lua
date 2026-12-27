-- Clean Quest Log: what the first open needs, done ahead after login (docs/decisions/app.md): the shut window drawn, a part a frame, so no
-- frame is held up by it; then its pictures and your zone's map, which the game reads only for what is in sight: a shut window's come 2 to
-- 6 frames after its words, and it lets go of them as the window shuts. So a frame of ours, clear and a pixel large, has them all the time.
-- Last, what the first hover on an item needs.
local _, ns = ...
local I, Snap = ns.Input, ns.Snapshot

----------------------------------------
-- The pictures
----------------------------------------
local holder, zone -- the frames that have them: the window's, your zone's

local function clear()
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetSize(1, 1)
	f:SetPoint("BOTTOMLEFT")
	f:SetAlpha(0)
	f:EnableMouse(false)
	return f
end

-- Every file f and what is in it was given, each once; not the game's map, there while it is docked.
local function files(f, out)
	for _, r in ipairs({ f:GetRegions() }) do
		local file = r.GetTexture and r:GetTexture()
		if file and file ~= 0 and file ~= "" and not out[file] then
			out[file] = true
			out[#out + 1] = file
		end
	end
	for _, c in ipairs({ f:GetChildren() }) do
		if c ~= ns.MapDock.Map() then
			files(c, out)
		end
	end
	return out
end

local function holdPictures()
	holder = holder or clear()
	I.holder = holder
	for _, file in ipairs(files(ns.frame, {})) do
		local t = holder:CreateTexture()
		t:SetAllPoints(holder)
		t:SetTexture(file)
	end
end

-- The map the log opens with on the list; its files smoothed as the game's map asks for them: else they are others to it, read again.
local function holdZone()
	local map = zone and ns.MapDock.PlayerMap()
	if map and map ~= zone.map then
		zone.map = map
		local got = ns.MapFiles(map) or {}
		for i = 1, math.max(#got, #zone.tiles) do
			local t = zone.tiles[i] or zone:CreateTexture()
			zone.tiles[i] = t
			t:SetAllPoints(zone)
			t:SetTexture(got[i] and got[i].file, nil, nil, "TRILINEAR")
		end
	end
end
ns.On("ZONE_CHANGED_NEW_AREA", holdZone)

----------------------------------------
-- The first tooltip on an item
----------------------------------------
-- Another add-on may get ready only as the game first shows an item, in that frame (ForeverLevelingBiS ranks all gear: 95 ms in the
-- game, and 50 more for each way to hold weapons), and your first hover stood still for it. So the game's tooltip is put on what you wear
-- and on a starter weapon of each kind, one a look, and shut in the same frame: never seen. Not in a fight, nor over a tooltip in use.
local EVERY, TRIES = 0.1, 40
local WORN = { 5, 16, 17 } -- chest, main hand, off hand
local STARTERS = { 36, 2092, 35, 2361 } -- a mace, a dagger, a staff and a two-handed mace: each class can use one of each sort it has

local function tipsAhead()
	local due, tries, run = {}, 0, nil
	for _, slot in ipairs(WORN) do
		due[#due + 1] = GetInventoryItemID("player", slot)
	end
	for _, id in ipairs(STARTERS) do
		due[#due + 1] = id
	end
	run = ns.Every(EVERY, "preloading", function()
		if ns.InCombat() or GameTooltip:IsShown() then
			return
		end
		tries = tries + 1
		local id = table.remove(due, 1)
		if not ns.ItemTipAhead(id) then
			due[#due + 1] = id -- asked for: its turn comes again
		end
		if not due[1] or tries == TRIES then
			run:Cancel()
		end
	end)
end

----------------------------------------
-- One thing a frame
----------------------------------------
local STEPS = {
	function()
		if Snap.dirty or not ns.M then
			Snap.Refresh()
		end
		ns.EnsureSelection()
		Snap.missed = false
	end,
	function()
		return ns.DrawAhead() -- till every part is drawn, or the window shows: it draws itself then
	end,
	holdPictures,
	function()
		zone = clear()
		zone.tiles = {}
		I.zone = zone
		holdZone()
	end,
	tipsAhead,
}

local at
local work = ns.EachFrame("preloading", function()
	if at > 2 or not ns.frame:IsShown() then
		if STEPS[at]() then
			return true
		end
	end
	at = at + 1
	return STEPS[at] ~= nil
end)

function ns.Prewarm()
	if not ns.frame or I.warmed then
		return false
	end
	I.warmed, at = true, 1
	work:Go()
	return true
end

----------------------------------------
-- When: once Questie is ready, or GIVEUP s on; without it at the first look
----------------------------------------
local POLL, GIVEUP = 1, 60

function I.StartWarmUp()
	if I.warmTicker or I.warmed then
		return
	end
	local waited = 0
	I.warmTicker = ns.Every(POLL, "preloading", function()
		waited = waited + POLL
		if I.warmed or ns.Questie.QuestieReady() or rawget(_G, "Questie") == nil or waited >= GIVEUP then
			I.warmTicker:Cancel()
			I.warmTicker = nil
			ns.Prewarm()
		end
	end)
end
