-- Clean Quest Log: "Back to <zone>", at the docked map's top once a click on the page turned the map to another zone (the
-- user's pick, 22 Dec 2026, docs/decisions/map-light.md): back to the map they were on (S.home). It goes when used, when
-- the user turns the map themselves (it stays where they turned it) and with the quest page. In the panel's colours, so
-- it follows the looks. In F.mmOver, over the map.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Li = ns.MapLight

local T = L.mm.back

local function flat(c)
	return function()
		return c[1], c[2], c[3], c[4] or 1
	end
end

-- The name of map ui, or nil; the world's as the path over the map has it (UI/Frame/MapPath.lua), not "Azeroth".
local function mapName(ui)
	local ok, info = false, nil
	if C_Map and C_Map.GetMapInfo then
		ok, info = pcall(C_Map.GetMapInfo, ui)
	end
	if not (ok and type(info) == "table") then
		return nil
	end
	return info.mapType == 1 and (rawget(_G, "WORLD") or "World") or info.name -- Enum.UIMapType.World
end

----------------------------------------
-- Making
----------------------------------------
local function hot(b, over)
	local c = over and C.white or C.mapBack.ink
	b.word:SetTextColor(c[1], c[2], c[3])
	b.arrow:SetVertexColor(c[1], c[2], c[3])
	ns.ShadeRound(b.edge, flat(over and C.mapBack.btnHot or C.mapBack.btnLine))
end

local function build()
	local f, K = CreateFrame("Frame", nil, F.mmOver), T.btn
	F.mapBack = f
	f:EnableMouse(false)
	f:Hide()
	f.shade = ns.Round(f, "BACKGROUND", -1, "SoftBoxGlow", 18 / 47)
	ns.ShadeRound(f.shade, flat({ 0, 0, 0, T.shadeA }))
	f.line = ns.Round(f, "BACKGROUND", 0)
	f.fill = ns.Round(f, "BACKGROUND", 1)
	f.lip = f:CreateTexture(nil, "BORDER")
	local b = CreateFrame("Button", nil, f)
	f.btn = b
	b.fill = ns.Round(b, "BACKGROUND", 0)
	b.edge = ns.Round(b, "BORDER", 0, "BadgePillEdge")
	b.word = ns.Text(b, K.font, C.mapBack.ink)
	b.word:SetPoint("LEFT", b, "LEFT", K.pad + K.arrow + K.gap, 0)
	b.arrow = b:CreateTexture(nil, "ARTWORK")
	ns.Media(b.arrow, "Chevron")
	b.arrow:SetRotation(math.pi) -- its art points right
	b.arrow:SetSize(K.arrow, K.arrow)
	b.arrow:SetPoint("LEFT", b, "LEFT", K.pad, 0)
	b:SetScript("OnEnter", function(self)
		hot(self, true)
	end)
	b:SetScript("OnLeave", function(self)
		hot(self, false)
	end)
	b:SetScript("OnHide", function(self) -- its own click: gone under the pointer
		hot(self, false)
	end)
	b:SetScript("OnClick", function()
		ns.GoHome()
	end)
	ns.Paint(function() -- the looks' colours
		local M = C.mapBack
		ns.ShadeRound(f.line, flat(M.line))
		ns.ShadeRound(f.fill, function(at)
			local a, z = M.top, M.foot
			return a[1] + (z[1] - a[1]) * at, a[2] + (z[2] - a[2]) * at, a[3] + (z[3] - a[3]) * at, 1
		end)
		f.lip:SetColorTexture(M.lip[1], M.lip[2], M.lip[3], M.lip[4])
		ns.ShadeRound(b.fill, flat(M.btn))
		hot(b, false)
	end)
	ns.LevelMapOver() -- UI/Frame/Window.lua
end

----------------------------------------
-- Placing
----------------------------------------
local function size(f, name)
	local K, b = T.btn, f.btn
	b.word:SetText(name and "Back to " .. name or "Back")
	local bw = K.pad + K.arrow + K.gap + b.word:GetStringWidth() + K.gap + K.pad
	local w = bw + 2 * T.foot
	f:SetSize(w, T.h)
	local s = T.shade
	ns.PlaceRound(f.shade, f, -s, -s / 2, w + 2 * s, T.h + 2 * s, s * 18 / 11)
	ns.PlaceRound(f.line, f, -T.edge, -T.edge, w + 2 * T.edge, T.h + 2 * T.edge, T.round + T.edge)
	ns.PlaceRound(f.fill, f, 0, 0, w, T.h, T.round)
	ns.Place(f.lip, f, T.round, 0, w - 2 * T.round, T.edge / 2)
	ns.Place(b, f, T.foot, (T.h - K.h) / 2, bw, K.h)
	ns.PlaceRound(b.fill, b, 0, 0, bw, K.h, K.round)
	ns.PlaceRound(b.edge, b, 0, 0, bw, K.h, K.round)
end

-- The user turned the map away from the zone a click took it to (map; it had shown it): it is theirs. A moment of the
-- game's own between two maps doesn't count.
local away = {} -- z (S.mapZ), since
local function watch(z, map, at)
	if map == at then
		away.z, away.since = z, nil
	elseif away.z == z then
		away.since = away.since or GetTime()
		if GetTime() - away.since >= L.mm.light.away then
			away.z = nil
			C_Timer.After(0, function() -- not from inside a draw
				if ns.S.mapZ == z then
					ns.LeavePlace()
				end
			end)
		end
	end
end

local was = {} -- what it was placed from: the map it goes back to, its end

-- The button for the docked map showing `map` (nil: not docked), or none. Its end keeps clear of the game's own button in
-- the map's corner, and of the chain panel when it is open there.
function Li.SyncBack(map)
	local home, ctx = map and ns.S.home, F.mapCtx
	local at = home and ctx and ctx.ui
	if at then
		watch(ns.S.mapZ, map, at)
	end
	if not (at and map == at and home ~= map) then
		if Li.back then
			Li.back = nil
			Li.Show(F.mapBack, false)
		end
		return
	end
	local m, l = L.mmBox.map, Li.ChainBox()
	local right = m.x + (l and l > 0 and l - T.chain or m.w - T.right)
	if Li.back and was.home == home and was.right == right then
		return
	end
	if not F.mapBack then
		build()
	end
	local f = F.mapBack
	if was.home ~= home then
		size(f, mapName(home))
	end
	f:ClearAllPoints()
	f:SetPoint("TOPRIGHT", ns.frame, "TOPLEFT", right, -(m.y + T.top))
	was.home, was.right, Li.back = home, right, true
	Li.Fade(f, 1, L.mm.light.fade)
end
