-- Clean Quest Log: what the controller's buttons do now, said in the game's way (round 83, docs/decisions/gamepad.md): a strip of prompts under the window,
-- and a button's own icon by what it presses: search, Back, the chain's two halves, the abandon question. Drawn with the player's own
-- controller's icons, and only while the log has the controller.
local _, ns = ...
local C = ns.C
local L = ns.Layout
local F = ns.F
local P = ns.Pad
local U = ns.U

----------------------------------------
-- The icons
----------------------------------------
-- Those of an Xbox controller, should the game not say.
local ART = { PAD1 = "buttona", PAD2 = "buttonb", PAD3 = "buttonx", PAD4 = "buttony", PADLSHOULDER = "trigger-lb", PADRSHOULDER = "trigger-rb",
	PADDLEFT = "dpadleft", PADDRIGHT = "dpadright", PADBACK = "view", DIRPADHORIZONTAL = "dpadleftright", DIRPADVERTICAL = "dpadupdown" }

local function icon(t, key)
	local ok, name = pcall(InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture, key)
	if not (ok and name and ns.Atlas(t, name)) then
		ns.Atlas(t, "gamepad-xbox1-" .. ART[key] .. "-normal")
	end
end

----------------------------------------
-- The strip
----------------------------------------
local strip
local shown = {} -- { its icons, its slash, its words }, made as they are needed

local function build()
	strip = CreateFrame("Frame", nil, ns.frame)
	P.strip = strip
	strip:SetHeight(U(L.pad.strip.h))
	strip:SetClampedToScreen(true)
	strip:Hide()
	for i, name in ipairs({ "gamepad-footer-slot-bg", "gamepad-footer-slot-frameneutral" }) do
		local t = strip:CreateTexture(nil, "BACKGROUND", nil, i)
		t:SetAllPoints()
		if not ns.Atlas(t, name) and i == 1 then
			ns.PaintSolid(t, C.hereLit)
		end
	end
end

local function prompt(i)
	local p = shown[i]
	if not p then
		local S = L.pad.strip
		p = { words = ns.Text(strip, S.font, C.gold), slash = strip:CreateTexture(nil, "ARTWORK") }
		for n = 1, 2 do
			p[n] = strip:CreateTexture(nil, "ARTWORK")
			p[n]:SetSize(U(S.icon), U(S.icon))
		end
		ns.Atlas(p.slash, "gamepad-symbols-slash")
		p.slash:SetSize(U(S.slash.w), U(S.slash.h))
		shown[i] = p
	end
	return p
end

-- list: { key, or two, and what they do } each; left: at the window's left, under the settings.
local function draw(list, left)
	local S = L.pad.strip
	local x = S.pad
	for i, d in ipairs(list) do
		local p = prompt(i)
		for n = 1, 2 do
			local key = d[n + 1] and d[n]
			p[n]:SetShown(key ~= nil)
			if key then
				if n == 2 then
					p.slash:SetPoint("CENTER", strip, "LEFT", U(x + S.slash.w / 2), 0)
					x = x + S.slash.w
				end
				icon(p[n], key)
				p[n]:SetPoint("LEFT", strip, "LEFT", U(x), 0)
				x = x + S.icon
			end
		end
		p.slash:SetShown(d[3] ~= nil)
		p.words:SetText(d[#d])
		p.words:SetPoint("LEFT", strip, "LEFT", U(x + S.gap), 0)
		p.words:Show()
		x = x + S.gap + p.words:GetStringWidth() / L.k + S.apart
	end
	for i = #list + 1, #shown do
		local p = shown[i]
		for _, t in ipairs({ p[1], p[2], p.slash, p.words }) do
			t:Hide()
		end
	end
	strip:SetWidth(U(x - S.apart + S.pad))
	strip:ClearAllPoints()
	local side = left and "LEFT" or "RIGHT"
	strip:SetPoint("TOP" .. side, ns.frame, "BOTTOM" .. side, U(left and S.x or -S.x), -U(S.y))
	strip:Show()
end

----------------------------------------
-- What to say
----------------------------------------
local BACK, SELECT = { "PAD2", "Back" }, { "PAD1", "Select" }

local function focusWord()
	local id = P.Quest()
	return { "PAD3", id and ns.FocusedQuest() == id and "Unfocus" or "Focus" }
end

local SAYS = {}

function SAYS.list(stop, r)
	if P.Typing() then -- the other buttons type
		return { { "PAD1", "Done" }, { "PAD2", "End search" } }
	end
	local out = { stop and SELECT }
	if r and r.kind == "quest" then
		out[#out + 1] = focusWord()
	end
	if r then
		out[#out + 1] = { "PAD4", "More" }
	end
	if ns.MapDock.Docked() then
		out[#out + 1] = { "PADDLEFT", "Map" }
	end
	out[#out + 1] = { "PADLSHOULDER", "PADRSHOULDER", "Zone" }
	out[#out + 1] = { "PAD2", ns.SearchOpen() and "End search" or "Close" }
	return out
end

function SAYS.page()
	local left = F.drawer:IsVisible() or ns.HasChain()
	local out = { focusWord(), { "PAD4", "Options" } }
	if left or ns.MapDock.Docked() then
		out[#out + 1] = { "PADDLEFT", left and "Chain" or "Map" }
	end
	out[#out + 1] = { "PADLSHOULDER", "PADRSHOULDER", "Quest" }
	out[#out + 1] = BACK
	return out
end

function SAYS.chain(stop)
	return { stop and stop.Click and { "PAD1", "Open" } or { "PAD3", "Focus" }, { "PADDLEFT", "Map" }, { "PADDRIGHT", "Quest" }, BACK }
end

function SAYS.menu()
	return { SELECT, BACK }
end

SAYS.tray = SAYS.menu

function SAYS.sort(stop)
	if ns.SortCarried() then
		return { { "PAD1", "Drop" }, { "DIRPADVERTICAL", "Up or down" }, { "PAD2", "Cancel" } }
	end
	return stop and stop.group and { { "PAD1", "Move" }, { "DIRPADVERTICAL", "Up or down" }, BACK } or { SELECT, BACK }
end

function SAYS.ask()
	return { { "PAD1", "Use this" }, { "DIRPADHORIZONTAL", "Change" }, { "PAD2", "Not now" } }
end

function SAYS.options(stop)
	return { ns.OptionsAcross(stop, 0) and { "DIRPADHORIZONTAL", "Change" } or SELECT, { "PADLSHOULDER", "PADRSHOULDER", "Page" }, { "PAD3", "Undo" },
		{ "PAD2", "Done" } }
end

----------------------------------------
-- A button's icon by what it presses
----------------------------------------
-- { key, in which part it shows, on what, how it hangs on it: its point, that one's, x, y in units }.
local function chainTab(i)
	return function()
		return F.chainTabs and F.chainTabs.tabs[i]
	end
end
local BY = {
	{ "PADBACK", "list", function()
		return F.searchBtn
	end, "LEFT", "RIGHT", 3 },
	{ "PAD2", "page chain", function()
		return F.swapBack
	end, "LEFT", "RIGHT", 4 },
	{ "PADLSHOULDER", "chain", chainTab(1), "LEFT", "LEFT", 1 },
	{ "PADRSHOULDER", "chain", chainTab(2), "RIGHT", "RIGHT", -1 },
	{ "PAD1", "popup", function()
		return F.popup.accept
	end, "LEFT", "LEFT", 2 },
	{ "PAD2", "popup", function()
		return F.popup.cancel
	end, "LEFT", "LEFT", 2 },
}

local function badges(part)
	for _, b in ipairs(BY) do
		local on = part and b[2]:find(part, 1, true) and b[3]() or nil
		if on and not b.t then
			b.f = CreateFrame("Frame", nil, on)
			b.f:SetSize(U(L.pad.strip.icon), U(L.pad.strip.icon))
			b.f:SetPoint(b[4], on, b[5], U(b[6]), 0)
			b.f:SetFrameLevel(on:GetFrameLevel() + 5)
			b.t = b.f:CreateTexture(nil, "OVERLAY")
			b.t:SetAllPoints()
			icon(b.t, b[1])
		end
		if b.f then
			b.f:SetShown(on ~= nil)
		end
	end
end

-- Said anew: the pointer went somewhere, or the controller came or went.
function P.Say()
	local part, stop, r = P.At()
	part = P.Focused() and part or nil
	badges(part)
	local says = part and SAYS[part]
	if says then
		if not strip then
			build()
		end
		draw(says(stop, r), part == "options")
	elseif strip then
		strip:Hide()
	end
end
